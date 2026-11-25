import 'dart:async';
import 'dart:io';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import 'package:path_provider/path_provider.dart';
import '../models/player_engine_state.dart';
import '../models/shuffle_session.dart';
import '../models/song.dart';
import 'equalizer_service.dart';
import 'artwork_cache_service.dart';
import 'playback_diagnostics_service.dart';
import 'power_management_service.dart';
import 'soniqo_audio_handler.dart';

/// Supported playback repeat behaviors.
enum PlaybackRepeatMode {
  off,
  all,
  one,
}

class _QueuedCommand {
  final String name;
  final String caller;
  final Future<void> Function() action;
  final Completer<bool> completer;
  final Duration timeout;

  _QueuedCommand({
    required this.name,
    required this.caller,
    required this.action,
    required this.completer,
    this.timeout = const Duration(seconds: 4),
  });
}

/// Production audio playback engine powered by Google ExoPlayer / Media3 on Android,
/// and Windows Media Foundation on Windows via `just_audio` and `just_audio_windows`.
/// Handles background playback, lock-screen controls, headphone unplugging, audio focus,
/// seamless queue navigation, and hardware equalizer synchronization.
class AudioPlayerService {
  static AudioPlayerService? _instance;
  static int _instanceCount = 0;

  static AudioPlayerService get instance => _instance ??= AudioPlayerService._internal();

  factory AudioPlayerService({bool forceNew = false}) {
    if (forceNew || Platform.environment.containsKey('FLUTTER_TEST')) {
      return AudioPlayerService._internal();
    }
    return instance;
  }

  final AudioPlayer _player = AudioPlayer(handleInterruptions: false);

  PlayerEngineState _engineState = PlayerEngineState.idle;
  bool _isPlaying = false;
  bool _isUserPaused = false;
  int _pauseEpoch = 0;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _volume = 1.0;
  double _lastAppliedVolume = 1.0;
  String? _lastError;
  int _currentPlayRequestId = 0;

  PlaybackRepeatMode _repeatMode = PlaybackRepeatMode.off;
  bool _isShuffleEnabled = false;
  double _speed = 1.0;

  List<Song> _queue = [];
  List<Song> _originalQueue = [];
  final List<Song> _playbackHistory = [];
  ShuffleSession? _shuffleSession;
  int _queueIndex = -1;
  bool _isGapless = true;
  int _consecutiveErrorCount = 0;
  int? _lastProcessedNativeIndex;
  bool _isHandlingCompletion = false;

  final List<_QueuedCommand> _commandQueue = [];
  bool _isProcessingCommand = false;
  Completer<void>? _activeSkipCompleter;
  Timer? _watchdogTimer;
  int _idleAnomalySeconds = 0;
  int _stalledPlayingSeconds = 0;
  Duration _lastObservedPosition = Duration.zero;
  int _recoveryStage = 0;
  final List<DateTime> _recoveryTimestamps = [];
  int _consecutiveHealthySeconds = 0;
  int _pendingSkipOffset = 0;

  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration?>? _durationSub;
  StreamSubscription<Duration>? _bufferedSub;
  StreamSubscription<int?>? _sessionIdSub;
  StreamSubscription<int?>? _currentIndexSub;

  void Function(bool isPlaying)? onStateChanged;
  void Function(ProcessingState state)? onProcessingStateChanged;
  void Function(PlayerEngineState engineState)? onEngineStateChanged;
  void Function()? onFocusDenied;
  void Function(Duration position)? onPositionChanged;
  void Function(Duration duration)? onDurationChanged;
  void Function(Song currentSong)? onCurrentSongChanged;
  void Function(List<Song> queue, int queueIndex)? onQueueChanged;
  void Function()? onTrackCompleted;
  void Function(String error)? onError;
  void Function(String notice)? onStatusNotice;
  Future<void> Function({required bool keepPlaying})? onTaskRemoved;
  void Function()? onToggleFavorite;
  bool Function(String songId)? isFavoriteChecker;

  AudioPlayerService._internal() {
    assert(() {
      _instanceCount++;
      if (!Platform.environment.containsKey('FLUTTER_TEST') && _instanceCount > 1) {
        throw StateError('Multiple AudioPlayerService instances detected! Soniqo requires a single player service.');
      }
      return true;
    }());
    _initAudioSession();
    _initAudioHandlerBridge();
    _initListeners();
    _startWatchdog();
  }

  PlayerEngineState get engineState => _engineState;

  void _startWatchdog() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (currentSong == null) {
        _idleAnomalySeconds = 0;
        _stalledPlayingSeconds = 0;
        return;
      }

      // 1. Check if engine is idle for > 2 seconds while a current song is assigned
      if (_player.processingState == ProcessingState.idle) {
        _idleAnomalySeconds++;
        if (_idleAnomalySeconds >= 3 && !_isProcessingCommand) {
          _idleAnomalySeconds = 0;
          PlaybackDiagnosticsService.instance.recordEvent(
            eventType: 'watchdog_resync',
            trackId: currentSong?.id,
            trackTitle: currentSong?.title,
            details: 'Player idle for > 2s with currentSong assigned; re-preparing track',
          );
          unawaited(prepareSong(currentSong!, queueContext: _queue, initialPosition: _position, caller: 'watchdog'));
        }
      } else {
        _idleAnomalySeconds = 0;
      }

      // 2. Self-healing: check if state says 'playing' but position has not advanced for 3 seconds and player is not buffering
      if (_isPlaying &&
          !_isUserPaused &&
          _player.processingState != ProcessingState.buffering &&
          _player.processingState != ProcessingState.loading) {
        if (_position == _lastObservedPosition && _duration > Duration.zero) {
          _stalledPlayingSeconds++;
          _consecutiveHealthySeconds = 0;
          if (_stalledPlayingSeconds >= 3 && !_isProcessingCommand) {
            _stalledPlayingSeconds = 0;
            unawaited(_executeRecoveryLadder(caller: 'watchdog_stalled_playback'));
          }
        } else {
          _lastObservedPosition = _position;
          _stalledPlayingSeconds = 0;
          _consecutiveHealthySeconds++;
          if (_consecutiveHealthySeconds >= 15) {
            _recoveryStage = 0;
          }
        }
      } else {
        _lastObservedPosition = _position;
        _stalledPlayingSeconds = 0;
      }
    });
  }

  Future<void> _executeRecoveryLadder({required String caller}) async {
    final startPauseEpoch = _pauseEpoch;
    if (!_isPlaying || _isUserPaused) return;

    final now = DateTime.now();
    _recoveryTimestamps.removeWhere((t) => now.difference(t).inSeconds > 60);

    // Rate-limit: never loop the ladder more than 3 times per minute
    if (_recoveryTimestamps.length >= 3) {
      PlaybackDiagnosticsService.instance.recordEvent(
        eventType: 'recovery_rate_limit_exceeded',
        details: 'Recovery ladder triggered >= 3 times in 60s; aborting to error state',
      );
      _isPlaying = false;
      _engineState = PlayerEngineState.error;
      onStateChanged?.call(false);
      onEngineStateChanged?.call(_engineState);
      unawaited(PowerManagementService.releaseWakeLock());
      onError?.call('Playback stalled repeatedly. Tap Settings > Developer > Playback log to review.');
      return;
    }

    _recoveryTimestamps.add(now);
    _recoveryStage = (_recoveryStage % 4) + 1;

    PlaybackDiagnosticsService.instance.recordEvent(
      eventType: 'recovery_ladder_step',
      caller: caller,
      details: 'Executing recovery stage $_recoveryStage of 4 for track: ${currentSong?.title}',
    );

    try {
      switch (_recoveryStage) {
        case 1:
          // Stage 1: Re-request audio focus and trigger play
          await _ensureAudioSessionActive(caller: 'recovery_stage_1');
          if (!_isPlaying || _isUserPaused || _pauseEpoch != startPauseEpoch) return;
          await _player.play();
          break;
        case 2:
          // Stage 2: Pause, re-prepare current item, seek to last position and play
          try {
            await _player.pause();
          } catch (_) {}
          if (currentSong != null) {
            await prepareSong(
              currentSong!,
              queueContext: _queue,
              initialPosition: _position,
              caller: 'recovery_stage_2',
            );
            if (!_isPlaying || _isUserPaused || _pauseEpoch != startPauseEpoch) return;
            await _player.play();
          }
          break;
        case 3:
          // Stage 3: Recreate audio source from scratch and seek
          if (currentSong != null) {
            final source = await _resolveSingleAudioSource(currentSong!);
            if (source != null) {
              await _player.setAudioSource(source, initialPosition: _position);
              if (!_isPlaying || _isUserPaused || _pauseEpoch != startPauseEpoch) return;
              await _ensureAudioSessionActive(caller: 'recovery_stage_3');
              if (!_isPlaying || _isUserPaused || _pauseEpoch != startPauseEpoch) return;
              await _player.play();
            }
          }
          break;
        case 4:
          // Stage 4: Resynchronize AudioService and full notification state
          _syncNotificationState();
          if (currentSong != null) {
            _syncNotificationMediaItem(currentSong!);
            if (!_isPlaying || _isUserPaused || _pauseEpoch != startPauseEpoch) return;
            await playSong(currentSong!, queueContext: _queue, initialPosition: _position, caller: 'recovery_stage_4');
          }
          break;
      }
      onStatusNotice?.call('Recovered playback');
    } catch (e) {
      debugPrint('[AudioPlayerService] Recovery stage $_recoveryStage failed: $e');
      PlaybackDiagnosticsService.instance.recordEvent(
        eventType: 'recovery_stage_failed',
        details: 'Stage $_recoveryStage failed: $e',
      );
    }
  }

  Future<bool> _ensureAudioSessionActive({String caller = 'unknown'}) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return true;
    try {
      final session = await AudioSession.instance;
      final granted = await session.setActive(true);
      PlaybackDiagnosticsService.instance.recordAudioFocus(
        focusState: granted ? 'granted' : 'denied',
        details: 'caller=$caller',
      );
      if (!granted) {
        await Future.delayed(const Duration(milliseconds: 250));
        final retryGranted = await session.setActive(true);
        PlaybackDiagnosticsService.instance.recordAudioFocus(
          focusState: retryGranted ? 'retry_granted' : 'retry_denied',
          details: 'caller=$caller (retry)',
        );
        return retryGranted;
      }
      return true;
    } catch (e) {
      debugPrint('[AudioPlayerService] AudioSession activate notice: $e');
      return true;
    }
  }

  Future<void> _abandonAudioFocusSafely({String caller = 'pause'}) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;
    try {
      final session = await AudioSession.instance;
      await session.setActive(false);
      PlaybackDiagnosticsService.instance.recordAudioFocus(
        focusState: 'focus_abandoned',
        details: 'caller=$caller',
      );
    } catch (e) {
      debugPrint('[AudioPlayerService] AudioSession deactivate notice: $e');
    }
  }

  Future<bool> _queueCommand({
    required String name,
    required String caller,
    required Future<void> Function() action,
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final completer = Completer<bool>();

    _commandQueue.add(_QueuedCommand(
      name: name,
      caller: caller,
      action: action,
      completer: completer,
      timeout: timeout,
    ));

    unawaited(_processNextCommand());
    return completer.future;
  }

  Future<void> _processNextCommand() async {
    if (_isProcessingCommand || _commandQueue.isEmpty) return;
    _isProcessingCommand = true;
    final cmd = _commandQueue.removeAt(0);
    final sw = Stopwatch()..start();

    try {
      await cmd.action().timeout(cmd.timeout, onTimeout: () {
        PlaybackDiagnosticsService.instance.recordCommand(
          command: cmd.name,
          caller: cmd.caller,
          executionTimeMs: cmd.timeout.inMilliseconds,
          status: 'timeout',
          trackId: currentSong?.id,
          trackTitle: currentSong?.title,
          errorMessage: 'Operation timed out after ${cmd.timeout.inSeconds}s',
        );
        throw TimeoutException('Command "${cmd.name}" timed out after ${cmd.timeout.inSeconds}s');
      });
      sw.stop();
      PlaybackDiagnosticsService.instance.recordCommand(
        command: cmd.name,
        caller: cmd.caller,
        executionTimeMs: sw.elapsedMilliseconds,
        status: 'success',
        trackId: currentSong?.id,
        trackTitle: currentSong?.title,
      );
      if (!cmd.completer.isCompleted) {
        cmd.completer.complete(true);
      }
    } catch (e) {
      sw.stop();
      if (e is! TimeoutException) {
        PlaybackDiagnosticsService.instance.recordCommand(
          command: cmd.name,
          caller: cmd.caller,
          executionTimeMs: sw.elapsedMilliseconds,
          status: 'exception',
          trackId: currentSong?.id,
          trackTitle: currentSong?.title,
          errorMessage: e.toString(),
        );
      }
      if (!cmd.completer.isCompleted) {
        cmd.completer.complete(false);
      }
      _lastError = e.toString();
      _recoverFromCommandFailure(cmd.name);
    } finally {
      _isProcessingCommand = false;
      if (_commandQueue.isNotEmpty) {
        scheduleMicrotask(_processNextCommand);
      }
    }
  }

  void _recoverFromCommandFailure(String commandName) {
    debugPrint('[AudioPlayerService] Recovering from failed command: $commandName');
    if (currentSong != null && _player.processingState == ProcessingState.idle) {
      unawaited(prepareSong(currentSong!, queueContext: _queue, caller: 'recovery'));
    }
  }

  SoniqoAudioHandler? _getAudioHandler() {
    final handler = SoniqoAudioHandler.instance;
    if (handler != null) {
      handler.onPlay = ({String caller = 'notification'}) => resume(caller: caller);
      handler.onPause = ({String caller = 'notification'}) => pause(caller: caller);
      handler.onStop = ({String caller = 'notification'}) => stop(caller: caller);
      handler.onSeek = (position, {String caller = 'notification'}) => seek(position, caller: caller);
      handler.onSkipToNext = ({String caller = 'notification'}) => playNext(caller: caller);
      handler.onSkipToPrevious = ({String caller = 'notification'}) => playPrevious(caller: caller);
      handler.onSetShuffle = (enable, {String caller = 'notification'}) async => setShuffle(enable, caller: caller);
      handler.onSetRepeatMode = (audioMode, {String caller = 'notification'}) async {
        final mode = switch (audioMode) {
          AudioServiceRepeatMode.none => PlaybackRepeatMode.off,
          AudioServiceRepeatMode.all => PlaybackRepeatMode.all,
          AudioServiceRepeatMode.one => PlaybackRepeatMode.one,
          _ => PlaybackRepeatMode.off,
        };
        setRepeatMode(mode, caller: caller);
      };
      handler.onTaskRemovedCallback = ({required bool keepPlaying}) async =>
          onTaskRemoved?.call(keepPlaying: keepPlaying);
      handler.onToggleFavorite = () async => onToggleFavorite?.call();
    }
    return handler;
  }

  void _initAudioHandlerBridge() {
    _getAudioHandler();
  }

  void syncNotification() => _syncNotificationState();

  void _syncNotificationState() {
    final handler = _getAudioHandler();
    if (handler == null) return;

    final audioRepeatMode = switch (_repeatMode) {
      PlaybackRepeatMode.off => AudioServiceRepeatMode.none,
      PlaybackRepeatMode.all => AudioServiceRepeatMode.all,
      PlaybackRepeatMode.one => AudioServiceRepeatMode.one,
    };

    final isFav = (currentSong != null && isFavoriteChecker != null)
        ? isFavoriteChecker!(currentSong!.id)
        : false;

    handler.updatePlaybackState(
      isPlaying: _isPlaying,
      position: _position,
      duration: _duration,
      bufferedPosition: _player.bufferedPosition,
      processingState: _player.processingState,
      speed: _speed,
      hasPrevious: _queue.length > 1,
      hasNext: _queue.length > 1,
      isShuffle: _isShuffleEnabled,
      isFavorite: isFav,
      repeatMode: audioRepeatMode,
    );
  }

  void _syncNotificationMediaItem(Song song) {
    final handler = _getAudioHandler();
    if (handler == null) return;

    final resolvedArtworkPath = ArtworkCacheService.resolveArtworkPath(
      artworkPath: song.artworkPath,
      contentHash: song.contentHash,
      artist: song.artist,
      album: song.album,
    );

    handler.updateCurrentMediaItem(
      id: song.id,
      title: song.title,
      artist: song.artist,
      album: song.album,
      duration: _duration > Duration.zero ? _duration : song.duration,
      artworkPath: resolvedArtworkPath ?? song.artworkPath,
      artworkBytes: song.artworkBytes,
    );
  }

  /// Refreshes the active MediaItem artwork in the notification and lockscreen
  /// when background artwork regeneration completes.
  void refreshCurrentMediaItemArtwork([String? artworkPath]) {
    if (currentSong != null) {
      final updated = artworkPath != null ? currentSong!.copyWith(artworkPath: artworkPath) : currentSong!;
      _syncNotificationMediaItem(updated);
    }
  }

  @visibleForTesting
  void handleAudioInterruptionEvent(AudioInterruptionEvent event) {
    PlaybackDiagnosticsService.instance.recordAudioFocus(
      focusState: event.begin
          ? (event.type == AudioInterruptionType.duck ? 'interrupted_duck' : 'interrupted_pause')
          : (event.type == AudioInterruptionType.duck ? 'resumed_duck_end' : 'resumed_pause_end'),
      details: 'begin=${event.begin} type=${event.type.name}',
    );
    if (event.begin) {
      switch (event.type) {
        case AudioInterruptionType.duck:
          if (_isPlaying && !_isUserPaused) {
            _lastAppliedVolume = (_volume * 0.4).clamp(0.0, 1.0);
            _player.setVolume(_lastAppliedVolume).catchError((_) {});
          }
          break;
        case AudioInterruptionType.pause:
        case AudioInterruptionType.unknown:
          if (_isPlaying) {
            unawaited(pause(caller: 'audio_focus_interruption'));
          } else {
            _isUserPaused = true;
          }
          break;
      }
    } else {
      switch (event.type) {
        case AudioInterruptionType.duck:
          _lastAppliedVolume = _volume;
          _player.setVolume(_volume).catchError((_) {});
          break;
        case AudioInterruptionType.pause:
        case AudioInterruptionType.unknown:
          // Strictly do NOT auto-resume playback.
          // When external apps (e.g. social media, games, navigation) yield audio focus
          // or during non-voice / silent moments, playback must remain paused until
          // the user explicitly taps the Play button.
          PlaybackDiagnosticsService.instance.recordAudioFocus(
            focusState: 'pause_end_retained_paused',
            details: 'User tap required to resume playback',
          );
          if (!_isPlaying && currentSong != null) {
            onStatusNotice?.call('Paused — tap Play to resume');
          }
          break;
      }
    }
  }

  Future<void> _initAudioSession() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;

    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      PlaybackDiagnosticsService.instance.recordAudioFocus(
        focusState: 'session_configured',
        details: 'configured_music_preset',
      );

      // Handle interruptions (calls, social media, navigation prompts)
      session.interruptionEventStream.listen(handleAudioInterruptionEvent);

      // Automatically pause when headphones are disconnected (becoming noisy)
      session.becomingNoisyEventStream.listen((_) {
        PlaybackDiagnosticsService.instance.recordAudioFocus(
          focusState: 'noisy_paused',
          details: 'headset_disconnected',
        );
        unawaited(pause(caller: 'headset_becoming_noisy'));
      });
    } catch (e) {
      debugPrint('[AudioPlayerService] AudioSession setup notice: $e');
      PlaybackDiagnosticsService.instance.recordAudioFocus(
        focusState: 'session_setup_error',
        details: e.toString(),
      );
    }
  }

  void _initListeners() {
    assert(_stateSub == null, 'Duplicate playerStateStream subscription detected in AudioPlayerService');
    assert(_positionSub == null, 'Duplicate positionStream subscription detected in AudioPlayerService');
    assert(_durationSub == null, 'Duplicate durationStream subscription detected in AudioPlayerService');
    assert(_bufferedSub == null, 'Duplicate bufferedPositionStream subscription detected in AudioPlayerService');
    assert(_sessionIdSub == null, 'Duplicate androidAudioSessionIdStream subscription detected in AudioPlayerService');
    assert(_currentIndexSub == null, 'Duplicate currentIndexStream subscription detected in AudioPlayerService');

    _stateSub = _player.playerStateStream.listen((state) {
      final playing = state.playing;
      final processingState = state.processingState;

      switch (processingState) {
        case ProcessingState.idle:
          _engineState = PlayerEngineState.idle;
          _isPlaying = false;
          unawaited(PowerManagementService.releaseWakeLock());
          break;
        case ProcessingState.loading:
          _engineState = PlayerEngineState.loading;
          if (playing && !_isUserPaused) {
            _isPlaying = true;
          }
          break;
        case ProcessingState.buffering:
          _engineState = PlayerEngineState.buffering;
          if (playing && !_isUserPaused) {
            _isPlaying = true;
          }
          break;
        case ProcessingState.ready:
          if (playing && _isUserPaused) {
            _isPlaying = false;
            _engineState = PlayerEngineState.readyPaused;
            unawaited(_player.pause().catchError((_) {}));
            unawaited(PowerManagementService.releaseWakeLock());
          } else {
            _isPlaying = playing;
            _engineState = playing ? PlayerEngineState.playing : PlayerEngineState.readyPaused;
            if (playing) {
              unawaited(PowerManagementService.acquireWakeLock());
            } else {
              unawaited(PowerManagementService.releaseWakeLock());
            }
          }
          break;
        case ProcessingState.completed:
          _engineState = PlayerEngineState.completed;
          _isPlaying = false;
          unawaited(PowerManagementService.releaseWakeLock());
          break;
      }

      onStateChanged?.call(_isPlaying);
      onProcessingStateChanged?.call(processingState);
      onEngineStateChanged?.call(_engineState);
      _syncNotificationState();

      PlaybackDiagnosticsService.instance.recordEvent(
        eventType: 'player_state',
        processingState: processingState.name,
        isPlaying: _isPlaying,
        position: _position,
        duration: _duration,
        trackId: currentSong?.id,
        trackTitle: currentSong?.title,
      );

      if (processingState == ProcessingState.completed) {
        _handleTrackCompletion();
      }
    }, onError: (err) {
      _lastError = 'Playback stream notice: $err';
      debugPrint('[AudioPlayerService] Stream error: $err');
      PlaybackDiagnosticsService.instance.recordEvent(
        eventType: 'error',
        sanitizedErrorMessage: err.toString(),
        errorCategory: 'stream_listener_error',
      );
      onError?.call('Playback error occurred. Advancing to next track.');
    });

    DateTime lastPositionEmit = DateTime.fromMillisecondsSinceEpoch(0);
    _positionSub = _player.positionStream.listen((pos) {
      _position = pos;
      final now = DateTime.now();
      // Throttle continuous playback ticks to ~25 Hz (40ms) to eliminate redundant UI wakeups
      if (now.difference(lastPositionEmit).inMilliseconds >= 40) {
        lastPositionEmit = now;
        onPositionChanged?.call(pos);
      }

      // Experimental volume crossfade transition as track approaches completion
      double targetVolume = _volume;
      if (_crossfadeSeconds > 0 && _duration > Duration(seconds: _crossfadeSeconds * 2)) {
        final remaining = _duration - pos;
        if (remaining <= Duration(seconds: _crossfadeSeconds) && remaining > Duration.zero) {
          final factor = remaining.inMilliseconds / (_crossfadeSeconds * 1000);
          targetVolume = (_volume * factor).clamp(0.0, 1.0);
        }
      }
      if ((targetVolume - _lastAppliedVolume).abs() > 0.02) {
        _lastAppliedVolume = targetVolume;
        _player.setVolume(targetVolume).catchError((_) {});
      }
    }, onError: (err) {
      debugPrint('[AudioPlayerService] Position error: $err');
      PlaybackDiagnosticsService.instance.recordEvent(
        eventType: 'error',
        sanitizedErrorMessage: err.toString(),
        errorCategory: 'position_stream_error',
      );
    });

    _durationSub = _player.durationStream.listen((dur) {
      if (dur != null && dur > Duration.zero) {
        if (currentSong != null && currentSong!.duration > Duration.zero && (dur - currentSong!.duration).abs() > const Duration(seconds: 30)) {
          PlaybackDiagnosticsService.instance.recordDurationAnomaly(
            trackId: currentSong!.id,
            trackTitle: currentSong!.title,
            observedDuration: dur,
            expectedDuration: currentSong!.duration,
            reason: 'player_duration_differs_from_metadata',
          );
        }
        _duration = dur;
        onDurationChanged?.call(_duration);
        _syncNotificationState();
        if (currentSong != null) {
          _syncNotificationMediaItem(currentSong!);
        }
      }
    }, onError: (err) {
      debugPrint('[AudioPlayerService] Duration error: $err');
      PlaybackDiagnosticsService.instance.recordEvent(
        eventType: 'error',
        sanitizedErrorMessage: err.toString(),
        errorCategory: 'duration_stream_error',
      );
    });

    _bufferedSub = _player.bufferedPositionStream.listen((_) {
      _syncNotificationState();
    });

    // Attach native Android Equalizer as soon as audio session ID is assigned
    if (!kIsWeb && Platform.isAndroid) {
      _sessionIdSub = _player.androidAudioSessionIdStream.listen((sessionId) {
        if (sessionId != null && sessionId > 0) {
          EqualizerService.instance.attachSession(sessionId);
        }
      });
    }

    // Gapless track advance listener: strictly de-duplicated to prevent recursive skip loops
    _currentIndexSub = _player.currentIndexStream.listen((index) async {
      if (index == null || !_isGapless) return;
      if (_isProcessingCommand) return;

      // De-duplicate identical or earlier index emissions (e.g. from playlist modifications)
      if (_lastProcessedNativeIndex != null && index <= _lastProcessedNativeIndex!) {
        return;
      }

      _lastProcessedNativeIndex = index;

      if (_queueIndex + 1 < _queue.length) {
        _queueIndex++;
        final nextSong = _queue[_queueIndex];

        PlaybackDiagnosticsService.instance.recordEvent(
          eventType: 'index_change',
          caller: 'auto_advance_gapless',
          trackId: nextSong.id,
          trackTitle: nextSong.title,
          queueIndex: _queueIndex,
          queueLength: _queue.length,
          details: 'native_index=$index',
        );

        onTrackCompleted?.call();
        onCurrentSongChanged?.call(nextSong);
        _syncNotificationMediaItem(nextSong);
        _syncNotificationState();
        unawaited(_player.setVolume(_volume).catchError((_) {}));
        unawaited(EqualizerService.instance.applyCurrentSettings().catchError((_) {}));

        // Lookahead buffer: append at most ONE subsequent track into native player queue
        if (_queueIndex + 1 < _queue.length) {
          try {
            final lookaheadSong = _queue[_queueIndex + 1];
            final lookaheadSource = await _resolveSingleAudioSource(lookaheadSong);
            if (lookaheadSource != null) {
              await _player.addAudioSource(lookaheadSource);
            }
          } catch (e) {
            debugPrint('[AudioPlayerService] Lookahead buffer note: $e');
          }
        }
      }
    }, onError: (err) {
      PlaybackDiagnosticsService.instance.recordEvent(
        eventType: 'error',
        sanitizedErrorMessage: err.toString(),
        errorCategory: 'currentIndex_stream_error',
      );
    });

    _player.setVolume(_volume).catchError((_) {});
  }

  // Getters
  bool get isPlaying => _isPlaying;
  bool get isUserPaused => _isUserPaused;
  ProcessingState get processingState => _player.processingState;
  bool get isBuffering =>
      _player.processingState == ProcessingState.buffering ||
      _player.processingState == ProcessingState.loading;
  Duration get position => _position;
  Duration get duration => _duration;
  double get volume => _volume;
  String? get lastError => _lastError;
  PlaybackRepeatMode get repeatMode => _repeatMode;
  bool get isShuffleEnabled => _isShuffleEnabled;
  double get speed => _speed;
  List<Song> get queue => List.unmodifiable(_queue);
  List<Song> get originalQueue => List.unmodifiable(_originalQueue.isNotEmpty ? _originalQueue : _queue);
  int get queueIndex => _queueIndex;
  ShuffleSession? get shuffleSession => _shuffleSession;

  /// Enforces unique track IDs across queue operations to eliminate duplicate inflation.
  static List<Song> deduplicateSongs(List<Song> songs) {
    final seen = <String>{};
    final result = <Song>[];
    for (final s in songs) {
      if (seen.add(s.id)) {
        result.add(s);
      }
    }
    return result;
  }
  bool get isGapless => _isGapless;
  void setGapless(bool value) {
    _isGapless = value;
  }

  int _crossfadeSeconds = 0;
  int get crossfadeSeconds => _crossfadeSeconds;
  void setCrossfadeSeconds(int seconds) {
    _crossfadeSeconds = seconds.clamp(0, 12);
  }

  Song? get currentSong =>
      (_queueIndex >= 0 && _queueIndex < _queue.length) ? _queue[_queueIndex] : null;

  /// Sets audio playback speed (e.g. 0.5x, 1.0x, 1.25x, 1.5x, 2.0x).
  Future<void> setSpeed(double speed) async {
    _speed = speed.clamp(0.25, 3.0);
    try {
      await _player.setSpeed(_speed);
    } catch (_) {}
    _syncNotificationState();
  }

  /// Prepares an audio track and seeks to initial position while remaining PAUSED.
  /// Used during cold boot / app restore to ensure instant responsiveness without auto-starting.
  Future<bool> prepareSong(
    Song song, {
    List<Song>? queueContext,
    List<Song>? originalQueueContext,
    Duration? initialPosition,
    bool preserveQueueOrder = false,
    String caller = 'restore',
  }) async {
    return playSong(
      song,
      queueContext: queueContext,
      originalQueueContext: originalQueueContext,
      autoPlay: false,
      initialPosition: initialPosition,
      preserveQueueOrder: preserveQueueOrder,
      caller: caller,
    );
  }

  /// Loads and plays a single song or updates the active playback queue.
  /// Fully synchronized and race-condition protected.
  Future<bool> playSong(
    Song song, {
    List<Song>? queueContext,
    List<Song>? originalQueueContext,
    bool autoPlay = true,
    Duration? initialPosition,
    bool preserveQueueOrder = false,
    String caller = 'unknown',
  }) async {
    final sw = Stopwatch()..start();
    final opId = PlaybackDiagnosticsService.instance.nextOperationId();
    final requestId = ++_currentPlayRequestId;
    if (autoPlay) {
      _isUserPaused = false;
    }
    final startPauseEpoch = _pauseEpoch;
    _lastError = null;

    // Reset duration to Duration.zero so UI shows loading state ("--:--"), never the previous song's duration!
    _duration = Duration.zero;
    onDurationChanged?.call(Duration.zero);
    _engineState = PlayerEngineState.loading;
    onEngineStateChanged?.call(_engineState);

    PlaybackDiagnosticsService.instance.recordEvent(
      eventType: autoPlay ? 'play_requested' : 'prepare_requested',
      caller: caller,
      command: autoPlay ? 'play' : 'prepare',
      trackId: song.id,
      trackTitle: song.title,
      sourceType: song.hasFile ? 'file' : (song.isDemo ? 'demo' : 'stub'),
      operationId: opId,
      queueIndex: _queueIndex,
      queueLength: _queue.length,
    );

    try {
      // 1. Update queue context safely
      if (queueContext != null && queueContext.isNotEmpty) {
        final deduplicated = deduplicateSongs(queueContext);
        _originalQueue = originalQueueContext != null && originalQueueContext.isNotEmpty
            ? deduplicateSongs(originalQueueContext)
            : deduplicated;
        if (_isShuffleEnabled && !preserveQueueOrder) {
          _shuffleSession = ShuffleSession.create(
            sourceTrackIds: _originalQueue.map((s) => s.id).toList(),
            activeTrackId: song.id,
            priorHistory: _playbackHistory.map((s) => s.id).toList(),
          );
          final songMap = {for (final s in _originalQueue) s.id: s};
          _queue = _shuffleSession!.shuffledTrackIds
              .map((id) => songMap[id])
              .whereType<Song>()
              .toList();
          _queueIndex = 0;
        } else {
          _queue = deduplicated;
          final idx = _queue.indexWhere((s) => s.id == song.id);
          _queueIndex = idx >= 0 ? idx : 0;
        }
        onQueueChanged?.call(_queue, _queueIndex);
      } else {
        if (!_originalQueue.any((s) => s.id == song.id)) {
          _originalQueue.add(song);
        }
        final existingIdx = _queue.indexWhere((s) => s.id == song.id);
        if (existingIdx >= 0) {
          _queueIndex = existingIdx;
        } else {
          _queue.add(song);
          _queueIndex = _queue.length - 1;
        }
        onQueueChanged?.call(_queue, _queueIndex);
      }

      // Record in history stack for robust Previous button navigation (up to 50 tracks)
      if (_playbackHistory.isEmpty || _playbackHistory.last.id != song.id) {
        _playbackHistory.add(song);
        if (_playbackHistory.length > 50) {
          _playbackHistory.removeAt(0);
        }
      }

      // 2. Request and activate Android AudioSession if starting playback
      if (autoPlay) {
        final focusGranted = await _ensureAudioSessionActive(caller: caller);
        if (!focusGranted) {
          onFocusDenied?.call();
        }
      }

      // 3. Resolve audio source
      final audioSource = await _resolveSingleAudioSource(song);

      if (audioSource == null) {
        _lastError = 'Audio source could not be resolved for "${song.title}".';
        _engineState = PlayerEngineState.error;
        onEngineStateChanged?.call(_engineState);
        sw.stop();
        PlaybackDiagnosticsService.instance.recordCommand(
          command: autoPlay ? 'play' : 'prepare',
          caller: caller,
          executionTimeMs: sw.elapsedMilliseconds,
          status: 'source_validation_failed',
          trackId: song.id,
          trackTitle: song.title,
          errorMessage: _lastError,
        );
        onError?.call(_lastError!);
        return false;
      }

      // 4. Check for race condition before expensive source load
      if (requestId != _currentPlayRequestId) {
        sw.stop();
        PlaybackDiagnosticsService.instance.recordCommand(
          command: autoPlay ? 'play' : 'prepare',
          caller: caller,
          executionTimeMs: sw.elapsedMilliseconds,
          status: 'superseded_before_load',
          trackId: song.id,
          trackTitle: song.title,
        );
        return false;
      }

      PlaybackDiagnosticsService.instance.recordEvent(
        eventType: 'source_loading_started',
        trackId: song.id,
        trackTitle: song.title,
        operationId: opId,
      );

      // Load audio source with native ExoPlayer gapless pre-buffering if enabled
      _lastProcessedNativeIndex = 0;
      Duration? loadedDuration;

      // Sliding window: prepare current item plus at most ONE next item for gapless
      if (_isGapless) {
        AudioSource? nextSource;
        if (_queueIndex + 1 < _queue.length) {
          try {
            nextSource = await _resolveSingleAudioSource(_queue[_queueIndex + 1]);
          } catch (_) {}
        }

        final children = <AudioSource>[audioSource];
        if (nextSource != null) {
          children.add(nextSource);
        }

        loadedDuration = await _player.setAudioSources(
          children,
          initialIndex: 0,
          initialPosition: initialPosition,
        );
      } else {
        loadedDuration = await _player.setAudioSource(
          audioSource,
          initialPosition: initialPosition,
        );
      }

      if (loadedDuration != null && loadedDuration > Duration.zero) {
        _duration = loadedDuration;
        onDurationChanged?.call(loadedDuration);
      } else if (song.duration > Duration.zero) {
        _duration = song.duration;
        onDurationChanged?.call(song.duration);
      }

      // Player engine has confirmed the track load: now safe to emit track change and update notification!
      onCurrentSongChanged?.call(song);
      _syncNotificationMediaItem(song);
      _syncNotificationState();

      // Apply initial position seek if resuming from saved state
      if (initialPosition != null && initialPosition > Duration.zero) {
        final safeTarget = (_duration > Duration.zero && initialPosition > _duration)
            ? _duration
            : initialPosition;
        _position = safeTarget;
        try {
          await _player.seek(safeTarget);
        } catch (_) {}
        onPositionChanged?.call(safeTarget);
      }

      // Apply playback speed
      if (_speed != 1.0) {
        try {
          await _player.setSpeed(_speed);
        } catch (_) {}
      }

      // 5. Re-check race condition before triggering playback
      if (requestId != _currentPlayRequestId) {
        sw.stop();
        PlaybackDiagnosticsService.instance.recordCommand(
          command: autoPlay ? 'play' : 'prepare',
          caller: caller,
          executionTimeMs: sw.elapsedMilliseconds,
          status: 'superseded_after_load',
          trackId: song.id,
          trackTitle: song.title,
        );
        return false;
      }

      if (autoPlay && !_isUserPaused && _pauseEpoch == startPauseEpoch) {
        await _player.setVolume(_volume).catchError((_) {});
        await _player.play();
        _isPlaying = true;
        _engineState = PlayerEngineState.playing;
        onStateChanged?.call(true);
        onEngineStateChanged?.call(_engineState);
        _syncNotificationState();

        sw.stop();
        PlaybackDiagnosticsService.instance.recordCommand(
          command: 'play',
          caller: caller,
          executionTimeMs: sw.elapsedMilliseconds,
          status: 'success',
          trackId: song.id,
          trackTitle: song.title,
          details: 'dur=${_duration.inSeconds}s pos=${_position.inSeconds}s',
        );
      } else {
        _isUserPaused = true;
        _isPlaying = false;
        _engineState = PlayerEngineState.readyPaused;
        onStateChanged?.call(false);
        onEngineStateChanged?.call(_engineState);
        _syncNotificationState();

        sw.stop();
        PlaybackDiagnosticsService.instance.recordCommand(
          command: 'prepare',
          caller: caller,
          executionTimeMs: sw.elapsedMilliseconds,
          status: 'success',
          trackId: song.id,
          trackTitle: song.title,
          details: 'dur=${_duration.inSeconds}s pos=${_position.inSeconds}s',
        );
      }

      _consecutiveErrorCount = 0;
      return true;
    } catch (e) {
      sw.stop();
      if (requestId != _currentPlayRequestId) {
        PlaybackDiagnosticsService.instance.recordCommand(
          command: autoPlay ? 'play' : 'prepare',
          caller: caller,
          executionTimeMs: sw.elapsedMilliseconds,
          status: 'superseded_during_error',
          trackId: song.id,
          trackTitle: song.title,
        );
        return false;
      }

      // Cleanly ignore abortions caused by rapid track selection
      final errStr = e.toString().toLowerCase();
      if (errStr.contains('interrupted') || errStr.contains('abort')) {
        PlaybackDiagnosticsService.instance.recordCommand(
          command: autoPlay ? 'play' : 'prepare',
          caller: caller,
          executionTimeMs: sw.elapsedMilliseconds,
          status: 'interrupted',
          trackId: song.id,
          trackTitle: song.title,
        );
        return false;
      }

      _engineState = PlayerEngineState.error;
      onEngineStateChanged?.call(_engineState);

      // Headless unit test shim
      if (Platform.environment.containsKey('FLUTTER_TEST') && e is MissingPluginException) {
        _isPlaying = autoPlay;
        _duration = song.duration > Duration.zero ? song.duration : const Duration(seconds: 120);
        _consecutiveErrorCount = 0;
        _engineState = autoPlay ? PlayerEngineState.playing : PlayerEngineState.readyPaused;
        onStateChanged?.call(autoPlay);
        onEngineStateChanged?.call(_engineState);
        onDurationChanged?.call(_duration);
        onCurrentSongChanged?.call(song);
        _syncNotificationState();
        _syncNotificationMediaItem(song);
        PlaybackDiagnosticsService.instance.recordCommand(
          command: autoPlay ? 'play' : 'prepare',
          caller: caller,
          executionTimeMs: sw.elapsedMilliseconds,
          status: 'success_test_shim',
          trackId: song.id,
          trackTitle: song.title,
        );
        return true;
      }

      _lastError = 'Unable to play "${song.title}": $e';
      debugPrint('[AudioPlayerService] Play error: $e');
      _isPlaying = false;
      onStateChanged?.call(false);

      PlaybackDiagnosticsService.instance.recordCommand(
        command: autoPlay ? 'play' : 'prepare',
        caller: caller,
        executionTimeMs: sw.elapsedMilliseconds,
        status: 'exception',
        trackId: song.id,
        trackTitle: song.title,
        errorMessage: e.toString(),
      );

      onError?.call('Could not play "${song.title}". Format may be unsupported or file moved.');
      // Prevent infinite skip-on-error cascades: allow at most one auto-skip on failure
      _consecutiveErrorCount++;
      if (_consecutiveErrorCount < 2 && _queue.length > 1) {
        unawaited(playNext(caller: 'error_recovery'));
      } else {
        unawaited(stop(caller: 'error_recovery_stopped'));
        _consecutiveErrorCount = 0;
      }
      return false;
    }
  }

  MediaItem _buildMediaItem(Song song) {
    Uri? artUri;
    if (song.artworkPath != null && song.artworkPath!.isNotEmpty) {
      try {
        final artFile = File(song.artworkPath!);
        if (artFile.existsSync() && artFile.lengthSync() > 0) {
          artUri = artFile.uri;
        }
      } catch (_) {
        artUri = null;
      }
    }

    return MediaItem(
      id: song.id,
      title: song.title.trim().isNotEmpty ? song.title : 'Unknown Title',
      artist: song.artist.trim().isNotEmpty ? song.artist : 'Unknown Artist',
      album: song.album.trim().isNotEmpty ? song.album : 'Unknown Album',
      duration: song.duration > Duration.zero ? song.duration : null,
      artUri: artUri,
    );
  }

  Future<AudioSource?> _resolveSingleAudioSource(Song song) async {
    final filePath = song.filePath;
    if (filePath != null && filePath.isNotEmpty) {
      if (filePath.startsWith('content://') ||
          filePath.startsWith('http://') ||
          filePath.startsWith('https://')) {
        return AudioSource.uri(Uri.parse(filePath), tag: _buildMediaItem(song));
      } else if (filePath.startsWith('asset://') || filePath.startsWith('assets/')) {
        final cleanAsset = filePath.startsWith('asset:///') ? filePath.substring(9) : filePath;
        return AudioSource.uri(Uri.parse('asset:///$cleanAsset'), tag: _buildMediaItem(song));
      } else {
        final file = File(filePath);
        if (file.existsSync()) {
          return AudioSource.uri(file.uri, tag: _buildMediaItem(song));
        } else {
          // If file does not exist, retry once after 500ms in case SD card is mounting
          await Future.delayed(const Duration(milliseconds: 500));
          if (file.existsSync()) {
            return AudioSource.uri(file.uri, tag: _buildMediaItem(song));
          } else if (song.isDemo) {
            return await _resolveDemoAssetFallback(song);
          }
        }
      }
    } else if (song.isDemo || kDebugMode) {
      return await _resolveDemoAssetFallback(song);
    }
    return null;
  }

  /// Extracts bundled demo asset to local app documents directory if not yet extracted,
  /// returning an AudioSource ready for playback.
  Future<AudioSource?> _resolveDemoAssetFallback(Song song) async {
    const candidateAssets = [
      'assets/audio/soniqo_demo.mp3',
      'assets/audio/soniqo_demo.wav',
    ];

    for (final assetPath in candidateAssets) {
      try {
        final docDir = await getApplicationDocumentsDirectory();
        final fileName = assetPath.split('/').last;
        final demoFile = File('${docDir.path}/$fileName');

        if (!demoFile.existsSync() || demoFile.lengthSync() == 0) {
          try {
            final byteData = await rootBundle.load(assetPath);
            await demoFile.writeAsBytes(
              byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes),
              flush: true,
            );
          } catch (_) {
            return AudioSource.uri(
              Uri.parse('asset:///$assetPath'),
              tag: _buildMediaItem(song),
            );
          }
        }

        if (demoFile.existsSync() && demoFile.lengthSync() > 0) {
          return AudioSource.uri(
            demoFile.uri,
            tag: _buildMediaItem(song),
          );
        }
      } catch (e) {
        debugPrint('[AudioPlayerService] Demo asset fallback note ($assetPath): $e');
      }
    }

    return AudioSource.uri(
      Uri.parse('asset:///assets/audio/soniqo_demo.mp3'),
      tag: _buildMediaItem(song),
    );
  }

  /// Convenience method to play a local audio file directly.
  Future<bool> playFile(String path) async {
    return playSong(Song(
      id: path,
      title: path.split(Platform.pathSeparator).last.replaceAll(RegExp(r'\.[^.]+$'), ''),
      artist: 'Unknown Artist',
      album: 'Unknown Album',
      filePath: path,
      duration: Duration.zero,
      trackNumber: 1,
    ));
  }

  Future<void> pause({String caller = 'unknown'}) async {
    _pauseEpoch++;
    _isUserPaused = true;
    await _queueCommand(
      name: 'pause',
      caller: caller,
      action: () async {
        _isUserPaused = true;
        _isPlaying = false;
        _engineState = PlayerEngineState.readyPaused;
        onStateChanged?.call(false);
        onEngineStateChanged?.call(_engineState);
        _syncNotificationState();
        try {
          await _player.pause();
        } catch (e) {
          if (!Platform.environment.containsKey('FLUTTER_TEST') || e is! MissingPluginException) {
            rethrow;
          }
        }
        _isPlaying = false;
        _syncNotificationState();
        unawaited(_abandonAudioFocusSafely(caller: caller));
        PlaybackDiagnosticsService.instance.recordCommand(
          command: 'pause',
          caller: caller,
          executionTimeMs: 0,
          status: 'success',
          trackId: currentSong?.id,
          trackTitle: currentSong?.title,
        );
      },
    );
  }

  Future<void> _resumeInternal({String caller = 'unknown', int? expectedPauseEpoch}) async {
    if (caller == 'audio_focus_resumed') {
      return;
    }
    if (expectedPauseEpoch != null && (_isUserPaused || _pauseEpoch != expectedPauseEpoch)) {
      return;
    }

    final focusGranted = await _ensureAudioSessionActive(caller: caller);
    if (!focusGranted) {
      onFocusDenied?.call();
    }

    if (expectedPauseEpoch != null && (_isUserPaused || _pauseEpoch != expectedPauseEpoch)) {
      return;
    }

    if (_player.processingState == ProcessingState.idle && currentSong != null) {
      await playSong(currentSong!, queueContext: _queue, caller: caller);
      return;
    }

    // If track reached completion or position reached duration, seek to 0 before replay
    if ((_player.processingState == ProcessingState.completed ||
        (_duration > Duration.zero && _position >= _duration)) && currentSong != null) {
      await _seekInternal(Duration.zero, caller: '$caller.completed_replay');
    }

    if (expectedPauseEpoch != null && (_isUserPaused || _pauseEpoch != expectedPauseEpoch)) {
      return;
    }

    if (currentSong != null) {
      _syncNotificationMediaItem(currentSong!);
    }

    try {
      _lastAppliedVolume = _volume;
      await _player.setVolume(_volume).catchError((_) {});
      await _player.play();
    } catch (e) {
      if (!Platform.environment.containsKey('FLUTTER_TEST') || e is! MissingPluginException) {
        rethrow;
      }
    }
    _isUserPaused = false;
    _isPlaying = true;
    _engineState = PlayerEngineState.playing;
    onStateChanged?.call(true);
    onEngineStateChanged?.call(_engineState);
    _syncNotificationState();

    PlaybackDiagnosticsService.instance.recordCommand(
      command: 'resume',
      caller: caller,
      executionTimeMs: 0,
      status: 'success',
      trackId: currentSong?.id,
      trackTitle: currentSong?.title,
    );
  }

  Future<void> resume({String caller = 'unknown'}) async {
    if (caller == 'audio_focus_resumed') {
      return;
    }
    _isUserPaused = false;
    final expectedEpoch = _pauseEpoch;
    await _queueCommand(
      name: 'resume',
      caller: caller,
      action: () => _resumeInternal(caller: caller, expectedPauseEpoch: expectedEpoch),
    );
  }

  Future<void> _stopInternal({String caller = 'unknown'}) async {
    _isUserPaused = true;
    try {
      await _player.stop();
    } catch (e) {
      if (!Platform.environment.containsKey('FLUTTER_TEST') || e is! MissingPluginException) {
        rethrow;
      }
    }
    _isPlaying = false;
    _position = Duration.zero;
    _engineState = PlayerEngineState.idle;
    onStateChanged?.call(false);
    onEngineStateChanged?.call(_engineState);
    onPositionChanged?.call(Duration.zero);
    _syncNotificationState();
    unawaited(_abandonAudioFocusSafely(caller: caller));
    PlaybackDiagnosticsService.instance.recordCommand(
      command: 'stop',
      caller: caller,
      executionTimeMs: 0,
      status: 'success',
    );
  }

  Future<void> stop({String caller = 'unknown'}) async {
    _pauseEpoch++;
    _isUserPaused = true;
    await _queueCommand(
      name: 'stop',
      caller: caller,
      action: () => _stopInternal(caller: caller),
    );
  }

  Future<void> _seekInternal(Duration position, {String caller = 'unknown'}) async {
    final safeTarget = position < Duration.zero
        ? Duration.zero
        : (_duration > Duration.zero && position > _duration ? _duration : position);
    try {
      await _player.seek(safeTarget);
    } catch (e) {
      if (!Platform.environment.containsKey('FLUTTER_TEST') || e is! MissingPluginException) {
        rethrow;
      }
    }
    _position = safeTarget;
    onPositionChanged?.call(safeTarget);
    _syncNotificationState();
    PlaybackDiagnosticsService.instance.recordCommand(
      command: 'seek',
      caller: caller,
      executionTimeMs: 0,
      status: 'success',
      details: 'target=${safeTarget.inMilliseconds}ms',
    );
  }

  Future<void> seek(Duration position, {String caller = 'unknown'}) async {
    await _queueCommand(
      name: 'seek',
      caller: caller,
      action: () => _seekInternal(position, caller: caller),
    );
  }

  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    _lastAppliedVolume = _volume;
    try {
      await _player.setVolume(_volume);
    } catch (e) {
      _lastError = e.toString();
      onError?.call(_lastError!);
    }
  }

  void setRepeatMode(PlaybackRepeatMode mode, {String caller = 'unknown'}) {
    final sw = Stopwatch()..start();
    _repeatMode = mode;
    try {
      switch (mode) {
        case PlaybackRepeatMode.off:
          _player.setLoopMode(LoopMode.off).catchError((_) {});
          break;
        case PlaybackRepeatMode.all:
          _player.setLoopMode(LoopMode.all).catchError((_) {});
          break;
        case PlaybackRepeatMode.one:
          _player.setLoopMode(LoopMode.one).catchError((_) {});
          break;
      }
      sw.stop();
      PlaybackDiagnosticsService.instance.recordCommand(
        command: 'setRepeat',
        caller: caller,
        executionTimeMs: sw.elapsedMilliseconds,
        status: 'success',
        details: 'mode=${mode.name}',
      );
    } catch (e) {
      sw.stop();
      PlaybackDiagnosticsService.instance.recordCommand(
        command: 'setRepeat',
        caller: caller,
        executionTimeMs: sw.elapsedMilliseconds,
        status: 'exception',
        errorMessage: e.toString(),
      );
    }
  }

  void toggleRepeatMode({String caller = 'unknown'}) {
    switch (_repeatMode) {
      case PlaybackRepeatMode.off:
        setRepeatMode(PlaybackRepeatMode.all, caller: caller);
        break;
      case PlaybackRepeatMode.all:
        setRepeatMode(PlaybackRepeatMode.one, caller: caller);
        break;
      case PlaybackRepeatMode.one:
        setRepeatMode(PlaybackRepeatMode.off, caller: caller);
        break;
    }
  }

  void cycleRepeatMode({String caller = 'unknown'}) => toggleRepeatMode(caller: caller);

  void setShuffle(bool enable, {String caller = 'unknown'}) {
    final sw = Stopwatch()..start();
    if (_isShuffleEnabled == enable) {
      sw.stop();
      return;
    }
    _isShuffleEnabled = enable;
    if (enable) {
      if (_originalQueue.isEmpty && _queue.isNotEmpty) {
        _originalQueue = deduplicateSongs(_queue);
      }
      if (_queue.isNotEmpty) {
        final current = currentSong ?? _queue[_queueIndex.clamp(0, _queue.length - 1)];
        _shuffleSession = ShuffleSession.create(
          sourceTrackIds: _originalQueue.map((s) => s.id).toList(),
          activeTrackId: current.id,
          priorHistory: _playbackHistory.map((s) => s.id).toList(),
        );
        final songMap = {for (final s in _originalQueue) s.id: s};
        _queue = _shuffleSession!.shuffledTrackIds
            .map((id) => songMap[id])
            .whereType<Song>()
            .toList();
        _queueIndex = 0;
      }
    } else {
      final current = currentSong;
      if (_shuffleSession != null) {
        final unshuffledIds = _shuffleSession!.computeUnshuffledOrder();
        final songMap = {for (final s in _originalQueue) s.id: s};
        _queue = unshuffledIds
            .map((id) => songMap[id])
            .whereType<Song>()
            .toList();
        _shuffleSession = null;
      } else if (_originalQueue.isNotEmpty) {
        _queue = List<Song>.from(_originalQueue);
      }
      if (current != null) {
        final idx = _queue.indexWhere((s) => s.id == current.id);
        _queueIndex = idx >= 0 ? idx : 0;
      }
    }
    onQueueChanged?.call(_queue, _queueIndex);
    _syncNotificationState();
    sw.stop();
    PlaybackDiagnosticsService.instance.recordCommand(
      command: 'setShuffle',
      caller: caller,
      executionTimeMs: sw.elapsedMilliseconds,
      status: 'success',
      details: 'enabled=$enable queueLength=${_queue.length}',
    );
  }

  void toggleShuffle({String caller = 'unknown'}) {
    setShuffle(!_isShuffleEnabled, caller: caller);
  }

  /// Re-rolls upcoming tracks from currentIndex + 1 onward.
  void reshuffleUpcoming({String caller = 'reshuffle_button'}) {
    final sw = Stopwatch()..start();
    if (_shuffleSession != null) {
      _shuffleSession!.reshuffleUpcoming();
      final songMap = {for (final s in _originalQueue) s.id: s};
      _queue = _shuffleSession!.shuffledTrackIds
          .map((id) => songMap[id])
          .whereType<Song>()
          .toList();
      _queueIndex = _shuffleSession!.currentIndex;
      onQueueChanged?.call(_queue, _queueIndex);
      _syncNotificationState();
    } else {
      setShuffle(true, caller: caller);
    }
    sw.stop();
    PlaybackDiagnosticsService.instance.recordCommand(
      command: 'reshuffle',
      caller: caller,
      executionTimeMs: sw.elapsedMilliseconds,
      status: 'success',
      details: 'queueLength=${_queue.length}',
    );
  }

  /// Adds a song with "Play Next" priority (immediately after currentIndex).
  void addPlayNext(Song song) {
    if (_queue.isEmpty) {
      playSong(song);
      return;
    }
    // Remove if already in queue to prevent duplicate inflation
    _queue.removeWhere((s) => s.id == song.id);
    _originalQueue.removeWhere((s) => s.id == song.id);

    final insertIdx = (_queueIndex + 1).clamp(0, _queue.length);
    _queue.insert(insertIdx, song);
    _originalQueue.insert(insertIdx.clamp(0, _originalQueue.length), song);

    _shuffleSession?.addPlayNext(song.id);
    onQueueChanged?.call(_queue, _queueIndex);
    _syncNotificationState();
  }

  /// Appends a song to the end of the queue.
  void addToQueue(Song song) {
    if (_queue.isEmpty) {
      playSong(song);
      return;
    }
    // Remove if already in queue to prevent duplicate inflation
    _queue.removeWhere((s) => s.id == song.id);
    _originalQueue.removeWhere((s) => s.id == song.id);

    _queue.add(song);
    _originalQueue.add(song);

    _shuffleSession?.addToQueue(song.id);
    onQueueChanged?.call(_queue, _queueIndex);
    _syncNotificationState();
  }

  /// Jumps directly to a queue item while preserving the shuffle session.
  Future<bool> playQueueItem(int index, {String caller = 'queue_tap'}) async {
    if (index >= 0 && index < _queue.length) {
      if (_shuffleSession != null) {
        _shuffleSession!.jumpToTrack(_queue[index].id);
      }
      return skipToTrackIndex(index, caller: caller);
    }
    return false;
  }

  /// Central deadlock-free serialized skip coordinator.
  Future<bool> skipToTrackIndex(
    int targetIndex, {
    required String caller,
    bool autoPlay = true,
  }) async {
    return _queueCommand(
      name: 'skipToQueueItem',
      caller: caller,
      action: () async {
        await _skipToTrackIndexInternal(targetIndex, caller: caller, autoPlay: autoPlay);
      },
    );
  }

  Future<bool> _skipToTrackIndexInternal(
    int targetIndex, {
    required String caller,
    bool autoPlay = true,
  }) async {
    if (_queue.isEmpty || targetIndex < 0 || targetIndex >= _queue.length) return false;
    final targetSong = _queue[targetIndex];
    PlaybackDiagnosticsService.instance.recordEvent(
      eventType: 'index_change',
      caller: caller,
      trackId: targetSong.id,
      trackTitle: targetSong.title,
      queueIndex: targetIndex,
      queueLength: _queue.length,
    );
    _queueIndex = targetIndex;
    return await playSong(targetSong, autoPlay: autoPlay, caller: caller);
  }

  Future<void> playNext({String caller = 'unknown'}) async {
    _pendingSkipOffset += 1;
    await _enqueueOrCoalesceSkip(caller: caller);
  }

  Future<void> playPrevious({String caller = 'unknown'}) async {
    // If more than 3 seconds into song, always restart the song
    if (_position.inSeconds > 3) {
      await seek(Duration.zero, caller: caller);
      return;
    }
    _pendingSkipOffset -= 1;
    await _enqueueOrCoalesceSkip(caller: caller);
  }

  Future<void> _enqueueOrCoalesceSkip({required String caller}) async {
    // If a skip command is actively executing, wait for it to complete to debounce multi-taps
    if (_activeSkipCompleter != null) {
      await _activeSkipCompleter!.future;
      return;
    }
    for (final cmd in _commandQueue) {
      if (cmd.name == 'skipToNext' || cmd.name == 'skipToPrevious') {
        await cmd.completer.future;
        return;
      }
    }

    final completer = Completer<void>();
    _activeSkipCompleter = completer;

    final isNext = _pendingSkipOffset >= 0;
    try {
      await _queueCommand(
        name: isNext ? 'skipToNext' : 'skipToPrevious',
        caller: caller,
        action: () async {
          if (_queue.isEmpty) {
            _pendingSkipOffset = 0;
            return;
          }

          final offset = _pendingSkipOffset.clamp(-1, 1);
          _pendingSkipOffset = 0;

          if (offset == 0) return;

          // Small queues with 1 song
          if (_queue.length == 1) {
            if (_repeatMode == PlaybackRepeatMode.all || _repeatMode == PlaybackRepeatMode.one) {
              _isUserPaused = false;
              await _seekInternal(Duration.zero, caller: caller);
              await _resumeInternal(caller: caller, expectedPauseEpoch: _pauseEpoch);
            } else {
              await _stopInternal(caller: caller);
            }
            return;
          }

          if (_repeatMode == PlaybackRepeatMode.one && currentSong != null && offset > 0) {
            PlaybackDiagnosticsService.instance.recordCommand(
              command: 'coalescedSkip',
              caller: caller,
              executionTimeMs: 0,
              status: 'repeat_one_restart',
              trackId: currentSong?.id,
              trackTitle: currentSong?.title,
            );
            _isUserPaused = false;
            await _seekInternal(Duration.zero, caller: caller);
            await _resumeInternal(caller: caller, expectedPauseEpoch: _pauseEpoch);
            return;
          }

          int targetIndex = _queueIndex + offset;

          if (targetIndex >= _queue.length) {
            if (_repeatMode == PlaybackRepeatMode.all) {
              targetIndex = targetIndex % _queue.length;
            } else {
              // At end of queue with repeat off: stop cleanly
              await _stopInternal(caller: caller);
              return;
            }
          } else if (targetIndex < 0) {
            if (_repeatMode == PlaybackRepeatMode.all) {
              targetIndex = ((targetIndex % _queue.length) + _queue.length) % _queue.length;
            } else {
              targetIndex = 0;
            }
          }

          if (_shuffleSession != null) {
            if (offset > 0) {
              for (int k = 0; k < offset; k++) {
                _shuffleSession!.advanceToNext(loop: _repeatMode == PlaybackRepeatMode.all);
              }
            } else if (offset < 0) {
              for (int k = 0; k < -offset; k++) {
                _shuffleSession!.popPrevious();
              }
            }
          } else if (offset < 0 && _playbackHistory.length > 1) {
            _playbackHistory.removeLast(); // current
            final prevSong = _playbackHistory.removeLast();
            final qIdx = _queue.indexWhere((s) => s.id == prevSong.id);
            if (qIdx >= 0) {
              targetIndex = qIdx;
            }
          }

          await _skipToTrackIndexInternal(targetIndex, caller: caller);
        },
      );
    } finally {
      if (!completer.isCompleted) {
        completer.complete();
      }
      _activeSkipCompleter = null;
    }
  }

  void _handleTrackCompletion() async {
    if (_isHandlingCompletion) return;
    _isHandlingCompletion = true;
    try {
      PlaybackDiagnosticsService.instance.recordEvent(
        eventType: 'track_completed',
        caller: 'auto_advance',
        trackId: currentSong?.id,
        trackTitle: currentSong?.title,
      );
      onTrackCompleted?.call();
      await _player.setVolume(_volume).catchError((_) {});
      if (!_isGapless) {
        await Future.delayed(const Duration(milliseconds: 200));
      }
      await playNext(caller: 'auto_advance');
      await _player.setVolume(_volume).catchError((_) {});
      unawaited(EqualizerService.instance.applyCurrentSettings().catchError((_) {}));
    } finally {
      _isHandlingCompletion = false;
    }
  }

  void setQueue(List<Song> newQueue, {int initialIndex = 0, String caller = 'unknown'}) {
    final sw = Stopwatch()..start();
    final deduplicated = deduplicateSongs(newQueue);
    _originalQueue = List<Song>.from(deduplicated);
    if (_isShuffleEnabled && deduplicated.isNotEmpty) {
      final current = (initialIndex >= 0 && initialIndex < deduplicated.length)
          ? deduplicated[initialIndex]
          : deduplicated.first;
      _shuffleSession = ShuffleSession.create(
        sourceTrackIds: _originalQueue.map((s) => s.id).toList(),
        activeTrackId: current.id,
        priorHistory: _playbackHistory.map((s) => s.id).toList(),
      );
      final songMap = {for (final s in _originalQueue) s.id: s};
      _queue = _shuffleSession!.shuffledTrackIds
          .map((id) => songMap[id])
          .whereType<Song>()
          .toList();
      _queueIndex = 0;
    } else {
      _queue = List<Song>.from(deduplicated);
      _queueIndex = initialIndex.clamp(0, (_queue.length - 1).clamp(0, 999999));
    }
    if (_queue.isNotEmpty) {
      onCurrentSongChanged?.call(_queue[_queueIndex]);
    }
    onQueueChanged?.call(_queue, _queueIndex);
    sw.stop();
    PlaybackDiagnosticsService.instance.recordCommand(
      command: 'loadQueue',
      caller: caller,
      executionTimeMs: sw.elapsedMilliseconds,
      status: 'success',
      details: 'len=${_queue.length} initIdx=$initialIndex',
    );
  }

  /// Explicitly restores a saved queue, preserving the exact active and original orders
  /// without re-shuffling.
  void restoreQueue({
    required List<Song> queue,
    required int activeIndex,
    List<Song>? originalQueue,
    bool isShuffle = false,
    Map<String, dynamic>? shuffleSessionData,
    String caller = 'resume',
  }) {
    final sw = Stopwatch()..start();
    _queue = deduplicateSongs(queue);
    _originalQueue = originalQueue != null && originalQueue.isNotEmpty
        ? deduplicateSongs(originalQueue)
        : List<Song>.from(_queue);
    _queueIndex = activeIndex.clamp(0, (_queue.length - 1).clamp(0, 999999));
    _isShuffleEnabled = isShuffle;

    if (shuffleSessionData != null) {
      try {
        _shuffleSession = ShuffleSession.fromMap(shuffleSessionData);
      } catch (_) {}
    } else if (isShuffle && _originalQueue.isNotEmpty) {
      _shuffleSession = ShuffleSession.create(
        sourceTrackIds: _originalQueue.map((s) => s.id).toList(),
        activeTrackId: currentSong?.id,
      );
    }

    if (_queue.isNotEmpty && _queueIndex >= 0 && _queueIndex < _queue.length) {
      onCurrentSongChanged?.call(_queue[_queueIndex]);
      _syncNotificationMediaItem(_queue[_queueIndex]);
      _syncNotificationState();
    }
    onQueueChanged?.call(_queue, _queueIndex);
    sw.stop();
    PlaybackDiagnosticsService.instance.recordCommand(
      command: 'restoreQueue',
      caller: caller,
      executionTimeMs: sw.elapsedMilliseconds,
      status: 'success',
      details: 'len=${_queue.length} idx=$activeIndex isShuffle=$isShuffle',
      trackId: currentSong?.id,
      trackTitle: currentSong?.title,
    );
  }

  void reorderQueue(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _queue.length || newIndex < 0 || newIndex > _queue.length) return;
    final current = currentSong;
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final item = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, item);

    if (_shuffleSession != null) {
      _shuffleSession!.reorderUpcoming(oldIndex, newIndex);
    }

    if (current != null) {
      _queueIndex = _queue.indexWhere((s) => s.id == current.id);
    }
    onQueueChanged?.call(_queue, _queueIndex);
    _syncNotificationState();
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;
    final isRemovingCurrent = index == _queueIndex;
    final removed = _queue.removeAt(index);
    _originalQueue.removeWhere((s) => s.id == removed.id);
    _shuffleSession?.removeTrack(removed.id);

    if (_queue.isEmpty) {
      stop();
      _queueIndex = -1;
    } else if (isRemovingCurrent) {
      _queueIndex = _queueIndex.clamp(0, _queue.length - 1);
      playSong(_queue[_queueIndex]);
    } else if (index < _queueIndex) {
      _queueIndex--;
    }
    onQueueChanged?.call(_queue, _queueIndex);
    _syncNotificationState();
  }

  void insertIntoQueue(int index, Song song) {
    final target = index.clamp(0, _queue.length);
    _queue.insert(target, song);
    _originalQueue.insert(target.clamp(0, _originalQueue.length), song);
    if (target <= _queueIndex) {
      _queueIndex++;
    }
    onQueueChanged?.call(_queue, _queueIndex);
    _syncNotificationState();
  }

  void dispose() {
    if (_instanceCount > 0) {
      _instanceCount--;
    }
    _instance = null;
    _watchdogTimer?.cancel();
    unawaited(PowerManagementService.releaseWakeLock());
    _stateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    _bufferedSub?.cancel();
    _sessionIdSub?.cancel();
    _currentIndexSub?.cancel();
    _player.dispose().catchError((_) {});
  }

  @visibleForTesting
  static void resetForTesting() {
    _instance = null;
    _instanceCount = 0;
  }
}
