import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:ui' show FrameTiming;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../models/editable_audio_tags.dart';
import '../models/player_engine_state.dart';
import '../models/playlist.dart';
import '../models/smart_playlist.dart';
import '../models/song.dart';
import '../services/api_client.dart';
import '../services/audio_metadata_editor_service.dart';
import '../services/audio_player_service.dart';
import '../services/artwork_cache_service.dart';
import '../services/artwork_regeneration_service.dart';
import '../services/equalizer_service.dart';
import '../services/local_database_service.dart';
import '../services/music_import_service.dart';
import '../services/permission_service.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import '../services/playback_diagnostics_service.dart';
import '../services/process_lifecycle_service.dart';
import '../services/soniqo_audio_handler.dart';
import '../services/widget_service.dart';

/// Adaptive graphics and visual effects quality setting.
enum EffectsQuality {
  auto,
  high,
  lite,
}

/// Available sorting modes for library views.
enum SongSortOption {
  title,
  artist,
  album,
  dateAdded,
  duration,
  mostPlayed,
}

/// Standard case-insensitive alphabetical comparator.
/// Sorts Latin characters A–Z first, and groups numerals, symbols, and non-Latin
/// scripts (Malayalam, Tamil, Hindi, etc.) under the trailing '#' group.
int compareAlphabetical(String a, String b) {
  final aTrim = a.trim();
  final bTrim = b.trim();
  if (aTrim.isEmpty && bTrim.isEmpty) return 0;
  if (aTrim.isEmpty) return 1;
  if (bTrim.isEmpty) return -1;

  final aFirst = aTrim[0].toUpperCase();
  final bFirst = bTrim[0].toUpperCase();

  final aIsAlpha = aFirst.codeUnitAt(0) >= 65 && aFirst.codeUnitAt(0) <= 90;
  final bIsAlpha = bFirst.codeUnitAt(0) >= 65 && bFirst.codeUnitAt(0) <= 90;

  if (aIsAlpha && !bIsAlpha) return -1;
  if (!aIsAlpha && bIsAlpha) return 1;

  final cmp = aTrim.toLowerCase().compareTo(bTrim.toLowerCase());
  return cmp != 0 ? cmp : aTrim.compareTo(bTrim);
}

/// Central state controller managing the audio playback engine,
/// local music import, smart library catalog, language & genre organization,
/// queue, preferences, and local SQLite offline persistence.
class MusicPlayerController extends ChangeNotifier with WidgetsBindingObserver {
  final AudioPlayerService _audioService;
  final ApiClient _apiClient;
  final LocalDatabaseService _localDb;
  final Set<String> _existingNormalizedPaths = {};
  final Set<String> _existingContentHashes = {};
  final Set<String> _excludedNormalizedPaths = {};

  ThemeMode _themeMode = ThemeMode.dark;
  int _navIndex = 0;
  String _searchQuery = '';

  // Active virtual filters
  String? _selectedLanguageFilter;
  String? _selectedGenreFilter;
  String? _selectedAlbumFilter;
  String? _selectedArtistFilter;
  SmartPlaylist? _activeSmartPlaylist;
  SongSortOption _sortOption = SongSortOption.dateAdded;

  final List<Song> _songs = [];
  final List<Song> _recentlyPlayed = [];
  final Set<String> _favoriteIds = {};
  final List<Playlist> _playlists = [];

  List<Song> _queue = [];
  int _queueIndex = 0;
  Song? _currentSong;

  bool _isPlaying = false;
  Duration _currentPosition = Duration.zero;
  Duration _currentDuration = Duration.zero;
  double _volume = 0.8;
  bool _isQueueVisible = false;
  String? _playbackErrorMessage;
  String? _statusNotice;
  String _playbackSourceDescription = 'Playing from Library';
  String get playbackSourceDescription => _playbackSourceDescription;

  // Persistent settings & performance states
  bool _autoResume = true;
  bool get autoResume => _autoResume;

  bool _reduceEffects = false;
  bool get reduceEffects => _reduceEffects;

  EffectsQuality _effectsQuality = EffectsQuality.auto;
  EffectsQuality get effectsQuality => _effectsQuality;
  bool _isAutoDowngradedToLite = false;
  bool get isEffectiveLiteQuality =>
      _effectsQuality == EffectsQuality.lite ||
      (_effectsQuality == EffectsQuality.auto && (_isAutoDowngradedToLite || _reduceEffects));

  final List<FrameTiming> _rollingTimings = [];
  DateTime? _lastJankCheck;
  bool _hasPromptedAdaptiveQuality = false;
  String? _adaptiveQualityNotice;
  String? get adaptiveQualityNotice => _adaptiveQualityNotice;
  void clearAdaptiveQualityNotice() {
    _adaptiveQualityNotice = null;
    notifyListeners();
  }

  Future<void> setEffectsQuality(EffectsQuality quality) async {
    _effectsQuality = quality;
    if (quality == EffectsQuality.high) {
      _isAutoDowngradedToLite = false;
    } else if (quality == EffectsQuality.lite) {
      _isAutoDowngradedToLite = true;
    }
    await _localDb.setSetting('effects_quality', quality.name);
    notifyListeners();
  }

  bool _showPerformanceOverlay = false;
  bool get showPerformanceOverlay => _showPerformanceOverlay;
  final ValueNotifier<bool> performanceOverlayNotifier = ValueNotifier<bool>(false);
  void setShowPerformanceOverlay(bool value) {
    _showPerformanceOverlay = value;
    performanceOverlayNotifier.value = value;
    _localDb.setSetting('dev_performance_overlay', value.toString());
    notifyListeners();
  }

  // Fine-grained position notifier for 60fps sliders without whole-screen rebuilds
  final ValueNotifier<Duration> positionNotifier = ValueNotifier<Duration>(Duration.zero);

  String _onRecentsCleared = 'pauseAndRemember';
  String get onRecentsCleared => _onRecentsCleared;
  Future<void> setOnRecentsCleared(String value) async {
    _onRecentsCleared = value;
    await _localDb.setSetting('on_recents_cleared', value);
    notifyListeners();
  }

  Timer? _listeningTrackerTimer;
  Timer? _heartbeatTimer;
  StreamSubscription? _playbackStateSubscription;
  int _unflushedListeningMs = 0;
  int _lastSavedPositionSec = 0;

  void setPlaybackSourceDescription(String description) {
    _playbackSourceDescription = description;
    notifyListeners();
  }

  // Sleep Timer State
  Timer? _sleepTimer;
  DateTime? _sleepTimerEndTime;
  bool _sleepTimerEndOfTrack = false;

  bool get isSleepTimerActive => (_sleepTimerEndTime != null && _sleepTimerEndTime!.isAfter(DateTime.now())) || _sleepTimerEndOfTrack;
  bool get isSleepTimerEndOfTrack => _sleepTimerEndOfTrack;
  Duration? get sleepTimerRemaining => _sleepTimerEndTime?.difference(DateTime.now());

  void setSleepTimer(Duration duration) {
    cancelSleepTimer();
    _sleepTimerEndTime = DateTime.now().add(duration);
    _sleepTimer = Timer(duration, () {
      pause();
      cancelSleepTimer();
    });
    notifyListeners();
  }

  void setSleepTimerEndOfTrack() {
    cancelSleepTimer();
    _sleepTimerEndOfTrack = true;
    notifyListeners();
  }

  void cancelSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepTimerEndTime = null;
    _sleepTimerEndOfTrack = false;
    notifyListeners();
  }

  // Import State
  ImportProgress? _importProgress;
  CancellationToken? _currentImportCancelToken;
  bool _isImporting = false;

  // Backend synchronization state
  bool _isBackendConnected = false;
  bool _isSyncing = false;
  String? _backendStatusNotice;

  MusicPlayerController({
    AudioPlayerService? audioService,
    ApiClient? apiClient,
    LocalDatabaseService? localDb,
    List<Song>? initialSongs,
  })  : _audioService = audioService ?? AudioPlayerService(),
        _apiClient = apiClient ?? ApiClient(),
        _localDb = localDb ?? LocalDatabaseService.instance {
    if (initialSongs != null && initialSongs.isNotEmpty) {
      _songs.addAll(initialSongs);
      _invalidateCatalogCache();
      _currentSong = _songs.first;
      _queue = List<Song>.from(_songs);
      _audioService.setQueue(_queue, initialIndex: 0);
    }
    ArtworkRegenerationService.instance.onSongArtworkUpdated = updateSongArtwork;
    WidgetsBinding.instance.addObserver(this);
    ProcessLifecycleService.instance.addListener(_onLifecycleChanged);
    _startListeningTracker();
    _initAudioListeners();
    _initPermissions();
    _initAdaptiveQualityMonitor();

    // In production, defer heavy database parsing and queue restoration to after the first frame
    // so the initial interactive UI renders immediately within the 1.5s cold start budget.
    // In Flutter test environment, initialize immediately so unit tests do not hang waiting for a frame.
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      _initLocalDatabase();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initLocalDatabase();
      });
    }
  }

  void _onLifecycleChanged() {
    if (ProcessLifecycleService.instance.isSafeMode) {
      ArtworkRegenerationService.instance.setPaused(true);
    }
    notifyListeners();
  }

  @visibleForTesting
  void loadTestFixtureSongs(List<Song> songs) {
    _songs.clear();
    final deduplicated = AudioPlayerService.deduplicateSongs(songs);
    _songs.addAll(deduplicated);
    _invalidateCatalogCache();
    _queue = List<Song>.from(deduplicated);
    _currentSong = _songs.isNotEmpty ? _songs.first : null;
    _queueIndex = 0;
    if (_queue.isNotEmpty) {
      _audioService.setQueue(_queue, initialIndex: 0);
    }
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      ArtworkRegenerationService.instance.setPaused(true);
      _flushListeningTime();
      savePlaybackStateImmediate();
    } else if (state == AppLifecycleState.resumed) {
      ArtworkRegenerationService.instance.setPaused(false);
    }
  }

  void setAutoResume(bool value) {
    _autoResume = value;
    _localDb.setSetting('auto_resume', value.toString()).catchError((_) {});
    if (!value) {
      _localDb.clearPlaybackState().catchError((_) {});
    } else {
      savePlaybackStateImmediate();
    }
    notifyListeners();
  }

  void setReduceEffects(bool value) {
    _reduceEffects = value;
    _localDb.setSetting('reduce_effects', value.toString()).catchError((_) {});
    notifyListeners();
  }

  void setReduceMotion(bool value) => setReduceEffects(value);

  bool _gaplessPlayback = true;
  bool get gaplessPlayback => _gaplessPlayback;

  void setGaplessPlayback(bool value) {
    _gaplessPlayback = value;
    _audioService.setGapless(value);
    _localDb.setSetting('gapless_playback', value.toString()).catchError((_) {});
    notifyListeners();
  }

  int _crossfadeSeconds = 0;
  int get crossfadeSeconds => _crossfadeSeconds;

  void setCrossfadeSeconds(int seconds) {
    _crossfadeSeconds = seconds.clamp(0, 12);
    _audioService.setCrossfadeSeconds(_crossfadeSeconds);
    _localDb.setSetting('crossfade_seconds', _crossfadeSeconds.toString()).catchError((_) {});
    notifyListeners();
  }

  bool get reduceMotion => _reduceEffects;

  Future<String?> getSetting(String key) => _localDb.getSetting(key);
  Future<void> setSetting(String key, String value) => _localDb.setSetting(key, value);

  void _startListeningTracker() {
    _listeningTrackerTimer?.cancel();
    _listeningTrackerTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isPlaying) {
        _unflushedListeningMs += 1000;
        if (_unflushedListeningMs >= 10000) {
          _flushListeningTime();
        }
      }
    });
  }

  void _flushListeningTime() {
    if (_unflushedListeningMs > 0) {
      final delta = _unflushedListeningMs;
      _unflushedListeningMs = 0;
      _localDb.addListeningTimeMs(delta).catchError((_) {});
    }
  }

  Future<void> savePlaybackStateImmediate() async {
    if (!_autoResume) return;
    if (_currentSong == null && _queue.isEmpty) return;

    final origQueue = _audioService.originalQueue;
    final originalIds = origQueue.isNotEmpty
        ? origQueue.map((s) => s.id).toList()
        : _queue.map((s) => s.id).toList();

    final state = SavedPlaybackState(
      queueTrackIds: _queue.map((s) => s.id).toList(),
      originalQueueTrackIds: originalIds,
      queueIndex: _queueIndex,
      currentTrackId: _currentSong?.id,
      positionMs: _currentPosition.inMilliseconds,
      durationMs: _currentDuration.inMilliseconds,
      isShuffleEnabled: _audioService.isShuffleEnabled,
      repeatMode: _audioService.repeatMode.name,
      playbackSpeed: _audioService.speed,
      sourceDescription: _playbackSourceDescription,
      sourceType: 'library',
      timestamp: DateTime.now(),
      shuffleSessionData: _audioService.shuffleSession?.toMap(),
    );

    try {
      await _localDb.savePlaybackState(state);
    } catch (e) {
      debugPrint('[Controller] savePlaybackState notice: $e');
    }
  }

  Future<void> _restorePlaybackState() async {
    try {
      final autoResumeStr = await _localDb.getSetting('auto_resume');
      _autoResume = autoResumeStr != 'false';

      final reduceEffectsStr = await _localDb.getSetting('reduce_effects');
      _reduceEffects = reduceEffectsStr == 'true';

      final gaplessStr = await _localDb.getSetting('gapless_playback');
      _gaplessPlayback = gaplessStr != 'false';
      _audioService.setGapless(_gaplessPlayback);

      final crossfadeStr = await _localDb.getSetting('crossfade_seconds');
      if (crossfadeStr != null) {
        _crossfadeSeconds = int.tryParse(crossfadeStr)?.clamp(0, 12) ?? 0;
        _audioService.setCrossfadeSeconds(_crossfadeSeconds);
      }

      final onRecentsStr = await _localDb.getSetting('on_recents_cleared');
      if (onRecentsStr != null && onRecentsStr.isNotEmpty) {
        _onRecentsCleared = onRecentsStr;
      }

      final effectsQualityStr = await _localDb.getSetting('effects_quality');
      if (effectsQualityStr != null) {
        _effectsQuality = EffectsQuality.values.cast<EffectsQuality?>().firstWhere(
              (e) => e?.name == effectsQualityStr,
              orElse: () => EffectsQuality.auto,
            ) ??
            EffectsQuality.auto;
      }

      final perfOverlayStr = await _localDb.getSetting('dev_performance_overlay');
      _showPerformanceOverlay = perfOverlayStr == 'true';
      performanceOverlayNotifier.value = _showPerformanceOverlay;

      if (!_autoResume) return;

      // Do not overwrite if playback has already been actively engaged or if background service is actively playing
      if (_isPlaying || _audioService.isPlaying) {
        _isPlaying = _audioService.isPlaying;
        _currentSong = _audioService.currentSong;
        _queue = List<Song>.from(_audioService.queue);
        _queueIndex = _audioService.queueIndex;
        _currentPosition = _audioService.position;
        _currentDuration = _audioService.duration;
        notifyListeners();
        return;
      }

      final saved = await _localDb.loadPlaybackState();
      if (saved == null || saved.queueTrackIds.isEmpty) return;

      final songMap = {for (final s in _songs) s.id: s};
      final restoredQueue = <Song>[];

      for (final id in saved.queueTrackIds) {
        final s = songMap[id];
        if (s != null) {
          // If song has a file path and is not demo, verify file still exists.
          // SD card resilience: if the file is on external storage (/storage/ or /sdcard/),
          // do not discard it on startup in case the SD card is temporarily unmounted or slow.
          if (s.filePath != null && s.filePath!.isNotEmpty && !s.isDemo) {
            try {
              final isExternal = s.filePath!.contains('/storage/') || s.filePath!.contains('/sdcard');
              if (!isExternal && !File(s.filePath!).existsSync()) {
                continue; // Skip permanently deleted internal file safely
              }
            } catch (_) {}
          }
          restoredQueue.add(s);
        }
      }

      if (restoredQueue.isEmpty) return;

      final restoredOriginalQueue = <Song>[];
      for (final id in saved.originalQueueTrackIds) {
        final s = songMap[id];
        if (s != null) {
          if (s.filePath != null && s.filePath!.isNotEmpty && !s.isDemo) {
            try {
              final isExternal = s.filePath!.contains('/storage/') || s.filePath!.contains('/sdcard');
              if (!isExternal && !File(s.filePath!).existsSync()) continue;
            } catch (_) {}
          }
          restoredOriginalQueue.add(s);
        }
      }

      int targetIdx = 0;
      Song? targetSong;

      if (saved.currentTrackId != null) {
        final found = restoredQueue.indexWhere((s) => s.id == saved.currentTrackId);
        if (found >= 0) {
          targetIdx = found;
          targetSong = restoredQueue[found];
        } else {
          // Track deleted or moved from storage; fallback to next valid track in queue
          final origIdx = saved.queueTrackIds.indexOf(saved.currentTrackId!);
          if (origIdx >= 0) {
            for (int i = origIdx + 1; i < saved.queueTrackIds.length; i++) {
              final nextS = restoredQueue.cast<Song?>().firstWhere(
                (s) => s?.id == saved.queueTrackIds[i],
                orElse: () => null,
              );
              if (nextS != null) {
                targetSong = nextS;
                targetIdx = restoredQueue.indexOf(nextS);
                break;
              }
            }
            if (targetSong == null) {
              for (int i = origIdx - 1; i >= 0; i--) {
                final prevS = restoredQueue.cast<Song?>().firstWhere(
                  (s) => s?.id == saved.queueTrackIds[i],
                  orElse: () => null,
                );
                if (prevS != null) {
                  targetSong = prevS;
                  targetIdx = restoredQueue.indexOf(prevS);
                  break;
                }
              }
            }
          }
        }
      }

      if (targetSong == null) {
        targetIdx = saved.queueIndex.clamp(0, restoredQueue.length - 1);
        targetSong = restoredQueue[targetIdx];
      }

      // Restore repeat mode
      final repeatMode = switch (saved.repeatMode) {
        'one' => PlaybackRepeatMode.one,
        'all' => PlaybackRepeatMode.all,
        _ => PlaybackRepeatMode.off,
      };
      _audioService.setRepeatMode(repeatMode);

      // Restore shuffle mode
      if (saved.isShuffleEnabled) {
        _audioService.setShuffle(true);
      }

      // Restore playback speed
      if (saved.playbackSpeed != 1.0) {
        await _audioService.setSpeed(saved.playbackSpeed);
      }

      // Clamp saved position safely
      final savedPos = Duration(milliseconds: saved.positionMs);
      final trackDur = targetSong.duration > Duration.zero
          ? targetSong.duration
          : Duration(milliseconds: saved.durationMs);

      final safePos = (trackDur > Duration.zero && savedPos > trackDur)
          ? trackDur
          : (savedPos < Duration.zero ? Duration.zero : savedPos);

      // Final re-check: if playback started while async query was running, do not clobber
      if (_isPlaying || _audioService.isPlaying) return;

      _queue = restoredQueue;
      _queueIndex = targetIdx;
      _currentSong = targetSong;
      _currentPosition = safePos;
      _currentDuration = trackDur;
      _playbackSourceDescription = saved.sourceDescription;
      _isPlaying = false;

      final origQueueFinal = restoredOriginalQueue.isNotEmpty
          ? restoredOriginalQueue
          : restoredQueue;

      _audioService.restoreQueue(
        queue: restoredQueue,
        activeIndex: targetIdx,
        originalQueue: origQueueFinal,
        isShuffle: saved.isShuffleEnabled,
        shuffleSessionData: saved.shuffleSessionData,
      );

      // Prepare audio engine in paused state and pre-seek to saved position
      await _audioService.prepareSong(
        targetSong,
        queueContext: restoredQueue,
        originalQueueContext: origQueueFinal,
        initialPosition: safePos,
        preserveQueueOrder: true,
      );
    } catch (e) {
      debugPrint('[Controller] _restorePlaybackState notice: $e');
    }
  }

  Future<void> _initPermissions() async {
    try {
      await PermissionService.requestNotificationPermission();
    } catch (_) {}
  }

  Future<void> _initLocalDatabase() async {
    try {
      final savedSongs = await _localDb.getAllSongs();
      if (savedSongs.isNotEmpty) {
        _songs.clear();
        _songs.addAll(savedSongs);
        _invalidateCatalogCache();
        final favIds = await _localDb.getFavoriteSongIds();
        _favoriteIds.clear();
        _favoriteIds.addAll(favIds);
        for (final s in savedSongs) {
          if (s.filePath != null && s.filePath!.isNotEmpty) {
            _existingNormalizedPaths.add(MusicImportService.normalizePath(s.filePath!));
          }
          if (s.contentHash != null && s.contentHash!.isNotEmpty) {
            _existingContentHashes.add(s.contentHash!);
          }
          if (s.artworkPath != null && s.artworkPath!.isNotEmpty) {
            ArtworkCacheService.registerAlbumArtwork(s.artist, s.album, s.artworkPath!);
          }
        }
      }

      final savedPlaylists = await _localDb.getAllPlaylists();
      _playlists.clear();
      // Silently discard any empty (Custom) playlists that may have persisted (fix P8)
      _playlists.addAll(savedPlaylists.where((p) => !(p.songs.isEmpty && p.name.contains('(Custom)'))));

      final excluded = await _localDb.getExcludedNormalizedPaths();
      _excludedNormalizedPaths.clear();
      _excludedNormalizedPaths.addAll(excluded);

      // Restore persistent queue, track, and position on cold start
      await _restorePlaybackState();

      // Verify persistent artwork and lazily regenerate missing covers
      // Only proceed with background extraction if not in safe mode
      if (!ProcessLifecycleService.instance.isSafeMode) {
        unawaited(ArtworkRegenerationService.instance.startColdStartVerification(
          allSongs: List<Song>.from(_songs),
          currentSong: _currentSong,
          queue: List<Song>.from(_queue),
          continueListening: List<Song>.from(_recentlyPlayed),
        ));
      }

      notifyListeners();
    } catch (e) {
      debugPrint('[Controller] Local DB init note: $e');
    }
  }

  // Safe Start Mode management
  bool get isSafeMode => ProcessLifecycleService.instance.isSafeMode;
  String? get safeModeReason => ProcessLifecycleService.instance.safeModeReason;

  void dismissSafeMode() {
    ProcessLifecycleService.instance.dismissSafeMode();
    notifyListeners();
  }

  Future<void> resetQueueAndState() async {
    await _audioService.stop(caller: 'safe_mode_reset');
    _queue.clear();
    _currentSong = null;
    _queueIndex = -1;
    await _localDb.clearPlaybackState();
    dismissSafeMode();
    notifyListeners();
  }

  Future<void> resetDatabaseCorrupted() async {
    await _audioService.stop(caller: 'safe_mode_db_reset');
    _songs.clear();
    _invalidateCatalogCache();
    _queue.clear();
    _currentSong = null;
    _queueIndex = -1;
    await _localDb.clearSongs();
    await _localDb.clearPlaybackState();
    await ArtworkCacheService.clearThumbnails();
    dismissSafeMode();
    notifyListeners();
  }

  void _initAudioListeners() {
    _audioService.isFavoriteChecker = (songId) => isFavorite(songId);
    _audioService.onToggleFavorite = () {
      if (_currentSong != null) {
        toggleFavorite(_currentSong!.id);
      }
    };

    _audioService.onStateChanged = (state) {
      _isPlaying = state;
      WidgetService.instance.syncWidget(song: _currentSong, isPlaying: state);
      if (!state) {
        _flushListeningTime();
        unawaited(savePlaybackStateImmediate());
      }
      notifyListeners();
    };

    _audioService.onProcessingStateChanged = (state) {
      notifyListeners();
    };

    _audioService.onEngineStateChanged = (engineState) {
      notifyListeners();
    };

    _audioService.onFocusDenied = () {
      _statusNotice = 'Audio focus requested by another app';
      notifyListeners();
    };

    _audioService.onPositionChanged = (pos) {
      _currentPosition = pos;
      positionNotifier.value = pos;
      if ((pos.inSeconds - _lastSavedPositionSec).abs() >= 5) {
        _lastSavedPositionSec = pos.inSeconds;
        unawaited(savePlaybackStateImmediate());
      }
    };

    _audioService.onDurationChanged = (dur) {
      if (dur > Duration.zero) {
        _currentDuration = dur;
        if (_currentSong != null && _currentSong!.duration == Duration.zero) {
          _currentSong = _currentSong!.copyWith(duration: dur);
        }
        notifyListeners();
      }
    };

    _audioService.onCurrentSongChanged = (song) {
      _currentSong = song;
      WidgetService.instance.syncWidget(song: song, isPlaying: _isPlaying);
      final qIdx = _queue.indexWhere((s) => s.id == song.id);
      if (qIdx >= 0) {
        _queueIndex = qIdx;
      } else if (_audioService.queue.isNotEmpty) {
        _queue = List<Song>.from(_audioService.queue);
        _queueIndex = _audioService.queueIndex;
      }
      unawaited(savePlaybackStateImmediate());
      notifyListeners();
    };

    _audioService.onQueueChanged = (newQueue, newIndex) {
      _queue = List<Song>.from(newQueue);
      _queueIndex = newIndex;
      unawaited(savePlaybackStateImmediate());
      notifyListeners();
    };

    _audioService.onTrackCompleted = () {
      _handleSongCompletion();
    };

    _audioService.onError = (err) {
      _playbackErrorMessage = err;
      _isPlaying = false;
      notifyListeners();
    };

    _audioService.onStatusNotice = (notice) {
      _statusNotice = notice;
      notifyListeners();
    };

    // Live subscription to SoniqoAudioHandler playbackState ensuring 0ms divergence
    _playbackStateSubscription?.cancel();
    if (SoniqoAudioHandler.instance != null) {
      _playbackStateSubscription = SoniqoAudioHandler.instance!.playbackState.stream.listen((ps) {
        if (_isPlaying != ps.playing) {
          _isPlaying = ps.playing;
          WidgetService.instance.syncWidget(song: _currentSong, isPlaying: ps.playing);
          notifyListeners();
        }
      });
    }

    // Watchdog between UI, AudioService, and SoniqoAudioHandler ensuring <1.5s state synchronization
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final handler = SoniqoAudioHandler.instance;
      if (_playbackStateSubscription == null && handler != null) {
        _playbackStateSubscription = handler.playbackState.stream.listen((ps) {
          if (_isPlaying != ps.playing) {
            _isPlaying = ps.playing;
            WidgetService.instance.syncWidget(song: _currentSong, isPlaying: ps.playing);
            notifyListeners();
          }
        });
      }

      final handlerPlaying = handler?.playbackState.value.playing ?? _audioService.isPlaying;
      bool changed = false;

      // Resync UI if differing from audio handler for > 1.5 s
      if (_isPlaying != handlerPlaying) {
        _isPlaying = handlerPlaying;
        changed = true;
      }

      if (_audioService.isPlaying != handlerPlaying) {
        _audioService.syncNotification();
      }

      if (_audioService.currentSong != null && _currentSong?.id != _audioService.currentSong?.id) {
        _currentSong = _audioService.currentSong;
        _queueIndex = _audioService.queueIndex;
        _queue = List<Song>.from(_audioService.queue);
        changed = true;
      }

      if (changed) {
        WidgetService.instance.syncWidget(song: _currentSong, isPlaying: _isPlaying);
        notifyListeners();
      }
    });

    _audioService.onTaskRemoved = ({required bool keepPlaying}) async {
      _flushListeningTime();
      await savePlaybackStateImmediate();
      if (!keepPlaying) {
        await pause();
      }
    };
  }

  void _handleSongCompletion() {
    if (_currentSong != null) {
      // Increment play count locally
      final updatedPlayCount = _currentSong!.playCount + 1;
      final updated = _currentSong!.copyWith(playCount: updatedPlayCount);
      _updateSongInMemory(updated);

      _localDb.recordPlay(updated.id, durationMs: updated.duration.inMilliseconds).catchError((_) {});
      if (updated.dbId != null) {
        _apiClient.recordHistory(updated.dbId!).catchError((_) => false);
        _apiClient.updateSongMetadata(updated.dbId!, {'play_count': updatedPlayCount}).catchError((_) => null);
      }
    }
    if (_sleepTimerEndOfTrack) {
      _sleepTimerEndOfTrack = false;
      pause();
      notifyListeners();
      return;
    }
    // Track advancement is handled exclusively by AudioPlayerService.playNext(caller: 'auto_advance')
    // to prevent duplicate skip cascades across UI, service, and media handlers.
  }

  // =========================================================================
  // GETTERS
  // =========================================================================

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  int get navIndex => _navIndex;
  String get searchQuery => _searchQuery;

  String? get selectedLanguageFilter => _selectedLanguageFilter;
  String? get selectedGenreFilter => _selectedGenreFilter;
  String? get selectedAlbumFilter => _selectedAlbumFilter;
  String? get selectedArtistFilter => _selectedArtistFilter;
  SmartPlaylist? get activeSmartPlaylist => _activeSmartPlaylist;
  SongSortOption get sortOption => _sortOption;

  ImportProgress? get importProgress => _importProgress;
  bool get isImporting => _isImporting;

  List<Song> get allSongs => List.unmodifiable(_songs);
  List<Song> get importedSongs => _songs.where((s) => !s.isDemo).toList();
  List<Song> get demoSongs => _songs.where((s) => s.isDemo).toList();
  List<Song> get recentlyPlayed => List.unmodifiable(_recentlyPlayed);
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  List<Playlist> get playlists => List.unmodifiable(_playlists);
  List<Song> get playbackQueue => List.unmodifiable(_queue);
  List<Song> get queue => playbackQueue;
  int get queueIndex => _queueIndex;
  int get currentIndex => _queueIndex;
  Song? get currentSong => _currentSong;
  bool get isPlaying => _isPlaying;
  PlayerEngineState get engineState => _audioService.engineState;
  bool get isBuffering => _audioService.isBuffering || _audioService.engineState.isLoading;
  ProcessingState get processingState => _audioService.processingState;

  Map<String, dynamic> getDiagnosticSnapshot() {
    return PlaybackDiagnosticsService.instance.getSnapshot(
      isInitialized: true,
      selectedTrackId: _currentSong?.id,
      selectedTrackTitle: _currentSong?.title,
      processingState: _audioService.processingState.name,
      isPlaying: _isPlaying,
      isBuffering: _audioService.isBuffering,
      position: _currentPosition,
      duration: _currentDuration,
      queueSize: _queue.length,
      queueIndex: _queueIndex,
      lastError: _playbackErrorMessage,
    );
  }
  Duration get currentPosition => _currentPosition;
  Duration get currentDuration => _currentDuration > Duration.zero
      ? _currentDuration
      : (_currentSong?.duration ?? Duration.zero);
  double get volume => _volume;
  bool get isQueueVisible => _isQueueVisible;
  String? get playbackErrorMessage => _playbackErrorMessage;
  String? get statusNotice => _statusNotice;

  bool get isBackendConnected => _isBackendConnected;
  bool get isSyncing => _isSyncing;
  String? get backendStatusNotice => _backendStatusNotice;

  EqualizerService get equalizerService => EqualizerService.instance;
  AudioPlayerService get audioService => _audioService;
  LocalDatabaseService get localDatabase => _localDb;
  PlaybackRepeatMode get repeatMode => _audioService.repeatMode;
  bool get isShuffleEnabled => _audioService.isShuffleEnabled;

  void cycleRepeatMode() {
    _audioService.cycleRepeatMode();
    notifyListeners();
  }

  void toggleShuffle() {
    _audioService.toggleShuffle();
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    savePlaybackStateImmediate();
    notifyListeners();
  }

  void setShuffle(bool enable) {
    _audioService.setShuffle(enable);
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    savePlaybackStateImmediate();
    notifyListeners();
  }

  List<Song> get favoriteSongs {
    return _songs.where((s) => _favoriteIds.contains(s.id)).toList();
  }

  int get totalFavoritesCount => favoriteSongs.length;
  int get totalUserPlaylistsCount => _playlists.length;
  int get totalFolderPlaylistsCount => folderPlaylists.length;
  int get totalPlaylistsCount => _playlists.length + folderPlaylists.length;
  int get totalArtistsCount => artistMap.length;
  int get totalAlbumsCount => albumMap.length;

  Map<String, List<Song>>? _cachedAlbumMap;
  Map<String, List<Song>>? _cachedArtistMap;
  Map<String, List<Song>>? _cachedFolderMap;
  List<Playlist>? _cachedFolderPlaylists;

  void _invalidateCatalogCache() {
    _cachedAlbumMap = null;
    _cachedArtistMap = null;
    _cachedFolderMap = null;
    _cachedFolderPlaylists = null;
    _cachedFilteredSongs = null;
  }

  /// Pinned system playlist for Liked Songs / Favourites.
  Playlist get likedSongsPlaylist => Playlist(
    id: 'system_liked_songs',
    name: 'Liked Songs',
    description: 'Favorite tracks (${favoriteSongs.length})',
    songs: favoriteSongs,
    isPinned: true,
    isSystem: true,
  );

  /// Auto-generated playlists derived dynamically from storage folders containing audio.
  /// Folders and track contents are naturally sorted in alphabetical (A–Z) order.
  List<Playlist> get folderPlaylists {
    if (_cachedFolderPlaylists != null) {
      return _cachedFolderPlaylists!;
    }
    final list = <Playlist>[];
    folderMap.forEach((folderPath, songs) {
      if (songs.isNotEmpty) {
        final folderName = folderPath.split(RegExp(r'[\\/]')).lastWhere(
          (s) => s.isNotEmpty,
          orElse: () => folderPath,
        );
        list.add(
          Playlist(
            id: 'folder_${folderPath.hashCode}',
            name: folderName,
            description: folderPath,
            songs: List<Song>.from(songs),
            isFolder: true,
          ),
        );
      }
    });
    list.sort((a, b) => compareAlphabetical(a.name, b.name));
    _cachedFolderPlaylists = List.unmodifiable(list);
    return _cachedFolderPlaylists!;
  }

  /// Converts an auto-generated folder playlist into an editable user playlist.
  void duplicateFolderAsPlaylist(Playlist folderPlaylist) {
    if (folderPlaylist.songs.isEmpty) return; // Never auto-create empty custom playlists (fix P8)
    final customName = '${folderPlaylist.name} (Custom)';
    createPlaylist(customName);
    final created = _playlists.lastWhere((p) => p.name == customName, orElse: () => Playlist(id: '', name: ''));
    if (created.id.isNotEmpty) {
      for (final s in folderPlaylist.songs) {
        addSongToPlaylist(created.id, s);
      }
    }
  }

  Map<String, List<Song>> get folderMap {
    if (_cachedFolderMap != null) {
      return _cachedFolderMap!;
    }
    final map = SplayTreeMap<String, List<Song>>((a, b) {
      final aName = a.split(RegExp(r'[\\/]')).lastWhere((s) => s.isNotEmpty, orElse: () => a);
      final bName = b.split(RegExp(r'[\\/]')).lastWhere((s) => s.isNotEmpty, orElse: () => b);
      return compareAlphabetical(aName, bName);
    });
    for (final song in _songs) {
      final fp = song.filePath;
      if (fp != null && fp.isNotEmpty && !fp.startsWith('http') && !fp.startsWith('asset:')) {
        try {
          final dir = File(fp).parent.path;
          map.putIfAbsent(dir, () => []).add(song);
        } catch (_) {
          map.putIfAbsent('General Audio', () => []).add(song);
        }
      } else {
        map.putIfAbsent('Internal Audio', () => []).add(song);
      }
    }
    for (final songs in map.values) {
      songs.sort((a, b) {
        if (a.trackNumber != b.trackNumber) {
          return a.trackNumber.compareTo(b.trackNumber);
        }
        return compareAlphabetical(a.title, b.title);
      });
    }
    _cachedFolderMap = map;
    return _cachedFolderMap!;
  }

  /// Title describing the currently selected collection in the main view.
  String get activeFilterTitle {
    if (_activeSmartPlaylist != null) {
      return _activeSmartPlaylist!.name;
    }
    if (_selectedLanguageFilter != null) {
      return '$_selectedLanguageFilter Songs';
    }
    if (_selectedGenreFilter != null) {
      return '$_selectedGenreFilter Collection';
    }
    if (_selectedArtistFilter != null) {
      return 'Artist: $_selectedArtistFilter';
    }
    if (_selectedAlbumFilter != null) {
      return 'Album: $_selectedAlbumFilter';
    }
    if (_searchQuery.trim().isNotEmpty) {
      return 'Search: "$_searchQuery"';
    }
    return 'All Songs';
  }

  List<Song>? _cachedFilteredSongs;

  /// Filtered, smart-evaluated, searched, and sorted songs for the library view.
  /// Memoized to avoid O(N log N) re-sorting 1,172 songs on every UI frame.
  List<Song> get filteredSongs {
    if (_cachedFilteredSongs != null) {
      return _cachedFilteredSongs!;
    }
    var result = List<Song>.from(_songs);

    // 1. Smart playlist evaluation
    if (_activeSmartPlaylist != null) {
      result = _activeSmartPlaylist!.filter(result);
    }

    // 2. Language filter
    if (_selectedLanguageFilter != null) {
      final target = _selectedLanguageFilter!.toLowerCase().trim();
      if (target == 'unknown' || target == 'unknown / other') {
        result = result.where((s) {
          final l = s.language?.toLowerCase().trim() ?? '';
          return l.isEmpty || l == 'unknown' || l == 'unknown / other' || !MusicLanguages.isKnown(s.language);
        }).toList();
      } else {
        result = result.where((s) {
          final l = s.language?.toLowerCase().trim() ?? '';
          final sec = s.secondaryLanguages?.toLowerCase().trim() ?? '';
          return l == target || sec.contains(target);
        }).toList();
      }
    }

    // 3. Genre filter
    if (_selectedGenreFilter != null) {
      final target = _selectedGenreFilter!.toLowerCase().trim();
      result = result.where((s) => s.genres.any((g) => g.toLowerCase().contains(target))).toList();
    }

    // 5. Album & Artist filters
    if (_selectedAlbumFilter != null) {
      result = result.where((s) => s.album == _selectedAlbumFilter).toList();
    }
    if (_selectedArtistFilter != null) {
      result = result.where((s) => s.artist == _selectedArtistFilter).toList();
    }

    // 6. Search query
    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.trim().toLowerCase();
      result = result.where((s) {
        return s.title.toLowerCase().contains(q) ||
            s.artist.toLowerCase().contains(q) ||
            s.album.toLowerCase().contains(q) ||
            (s.language?.toLowerCase().contains(q) ?? false) ||
            s.moods.any((m) => m.toLowerCase().contains(q)) ||
            s.genres.any((g) => g.toLowerCase().contains(q)) ||
            s.fileFormat.toLowerCase().contains(q);
      }).toList();
    }

    // 7. Sorting
    switch (_sortOption) {
      case SongSortOption.title:
        result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case SongSortOption.artist:
        result.sort((a, b) => a.artist.toLowerCase().compareTo(b.artist.toLowerCase()));
        break;
      case SongSortOption.album:
        result.sort((a, b) => a.album.toLowerCase().compareTo(b.album.toLowerCase()));
        break;
      case SongSortOption.duration:
        result.sort((a, b) => b.duration.compareTo(a.duration));
        break;
      case SongSortOption.mostPlayed:
        result.sort((a, b) => b.playCount.compareTo(a.playCount));
        break;
      case SongSortOption.dateAdded:
        result.sort((a, b) => (b.addedAt ?? DateTime(2000)).compareTo(a.addedAt ?? DateTime(2000)));
        break;
    }

    _cachedFilteredSongs = List.unmodifiable(result);
    return _cachedFilteredSongs!;
  }

  // =========================================================================
  // DYNAMIC COUNTS FOR SIDEBAR & CARDS (Backed by actual library state)
  // =========================================================================

  int countForLanguage(String language) {
    final target = language.toLowerCase().trim();
    if (target == 'unknown' || target == 'unknown / other') {
      return _songs.where((s) {
        final l = s.language?.toLowerCase().trim() ?? '';
        return l.isEmpty || l == 'unknown' || l == 'unknown / other' || !MusicLanguages.isKnown(s.language);
      }).length;
    }
    return _songs.where((s) {
      final l = s.language?.toLowerCase().trim() ?? '';
      final sec = s.secondaryLanguages?.toLowerCase().trim() ?? '';
      return l == target || sec.contains(target);
    }).length;
  }

  int countForMood(String mood) {
    final target = mood.toLowerCase().trim();
    if (target == 'unclassified') {
      return _songs.where((s) => s.moods.isEmpty).length;
    }
    return _songs.where((s) => s.moods.any((m) => m.toLowerCase().contains(target))).length;
  }

  int countForGenre(String genre) {
    final target = genre.toLowerCase().trim();
    return _songs.where((s) => s.genres.any((g) => g.toLowerCase().contains(target))).length;
  }

  int countForArtist(String artist) {
    return _songs.where((s) => s.artist == artist).length;
  }

  int countForAlbum(String album) {
    return _songs.where((s) => s.album == album).length;
  }

  int countForSmartPlaylist(SmartPlaylist sp) {
    return sp.filter(_songs).length;
  }

  int get totalSongsCount => _songs.length;
  int get missingFilesCount => _songs.where((s) => !s.isAvailable).length;

  Map<String, List<Song>> get albumMap {
    if (_cachedAlbumMap != null) {
      return _cachedAlbumMap!;
    }
    final map = SplayTreeMap<String, List<Song>>(compareAlphabetical);
    for (final song in _songs) {
      map.putIfAbsent(song.album, () => []).add(song);
    }
    for (final songs in map.values) {
      songs.sort((a, b) {
        if (a.trackNumber != b.trackNumber) {
          return a.trackNumber.compareTo(b.trackNumber);
        }
        return compareAlphabetical(a.title, b.title);
      });
    }
    _cachedAlbumMap = map;
    return _cachedAlbumMap!;
  }

  Map<String, List<Song>> get artistMap {
    if (_cachedArtistMap != null) {
      return _cachedArtistMap!;
    }
    final map = SplayTreeMap<String, List<Song>>(compareAlphabetical);
    for (final song in _songs) {
      for (final artist in song.individualArtists) {
        map.putIfAbsent(artist, () => []).add(song);
      }
    }
    for (final songs in map.values) {
      songs.sort((a, b) {
        if (a.trackNumber != b.trackNumber) {
          return a.trackNumber.compareTo(b.trackNumber);
        }
        return compareAlphabetical(a.title, b.title);
      });
    }
    _cachedArtistMap = map;
    return _cachedArtistMap!;
  }

  Set<String> get allGenres {
    final set = <String>{};
    for (final song in _songs) {
      set.addAll(song.genres);
    }
    return set;
  }

  // =========================================================================
  // VIRTUAL FILTER SELECTION & NAVIGATION
  // =========================================================================

  void selectLanguageFilter(String? language) {
    _selectedLanguageFilter = language;
    _selectedGenreFilter = null;
    _selectedAlbumFilter = null;
    _selectedArtistFilter = null;
    _activeSmartPlaylist = null;
    _navIndex = 1;
    notifyListeners();
  }

  void selectGenreFilter(String? genre) {
    _selectedGenreFilter = genre;
    _selectedLanguageFilter = null;
    _selectedAlbumFilter = null;
    _selectedArtistFilter = null;
    _activeSmartPlaylist = null;
    _navIndex = 1;
    notifyListeners();
  }

  void selectSmartPlaylist(SmartPlaylist? playlist) {
    _activeSmartPlaylist = playlist;
    _selectedLanguageFilter = null;
    _selectedGenreFilter = null;
    _selectedAlbumFilter = null;
    _selectedArtistFilter = null;
    _navIndex = 1;
    notifyListeners();
  }

  void setSortOption(SongSortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  void clearAllFilters() {
    _selectedLanguageFilter = null;
    _selectedGenreFilter = null;
    _selectedAlbumFilter = null;
    _selectedArtistFilter = null;
    _activeSmartPlaylist = null;
    _searchQuery = '';
    notifyListeners();
  }

  // =========================================================================
  // LOCAL MUSIC IMPORT & RESCANNING
  // =========================================================================

  /// Selects a folder and imports audio tracks with optional recursion and live progress.
  Future<ImportResult> importFolder({required bool recursive}) async {
    if (_isImporting) {
      return const ImportResult(
        importedSongs: [],
        errorMessage: 'An import operation is already in progress.',
      );
    }

    _isImporting = true;
    _currentImportCancelToken = CancellationToken();
    notifyListeners();

    try {
      await PermissionService.requestStorageAndAudioPermissions();

      final allExcludedOrExisting = {..._existingNormalizedPaths, ..._excludedNormalizedPaths};
      final result = await MusicImportService.pickAndImportFolder(
        recursive: recursive,
        existingNormalizedPaths: allExcludedOrExisting,
        existingContentHashes: _existingContentHashes,
        cancelToken: _currentImportCancelToken,
        onProgress: (prog) {
          _importProgress = prog;
          notifyListeners();
        },
      );

      _isImporting = false;
      _currentImportCancelToken = null;

      if (result.hasImported) {
        final existingIds = _songs.map((s) => s.id).toSet();
        final newUnique = result.importedSongs.where((s) => !existingIds.contains(s.id)).toList();
        _songs.insertAll(0, newUnique);
        _invalidateCatalogCache();
        if (_currentSong != null && !_currentSong!.isDemo) {
          _queue = AudioPlayerService.deduplicateSongs(_songs);
          _audioService.setQueue(_queue, initialIndex: _queueIndex);
        }
        _statusNotice = 'Imported ${newUnique.length} track(s) from ${result.scannedLocation ?? 'folder'}.';

        // Register folder location for future rescans
        if (result.scannedLocation != null) {
          unawaited(_apiClient.registerImportedLocation(
            result.scannedLocation!,
            isRecursive: recursive,
            songCount: result.importedSongs.length,
          ).catchError((_) => false));
        }

        // Asynchronously synchronize imported tracks with MySQL in bulk
        unawaited(_persistImportedSongs(result.importedSongs));
      } else if (result.wasCancelled) {
        _statusNotice = 'Import cancelled. ${result.importedSongs.length} track(s) kept.';
      } else if (result.duplicateCount > 0) {
        _statusNotice = '${result.duplicateCount} duplicate file(s) skipped.';
      } else if (result.errorMessage != null) {
        _playbackErrorMessage = result.errorMessage;
      }

      notifyListeners();
      return result;
    } finally {
      _isImporting = false;
      _currentImportCancelToken = null;
      notifyListeners();
    }
  }

  /// Selects individual audio files to import into library.
  Future<ImportResult> importAudioFiles() async {
    if (_isImporting) {
      return const ImportResult(
        importedSongs: [],
        errorMessage: 'An import operation is already in progress.',
      );
    }

    _isImporting = true;
    _currentImportCancelToken = CancellationToken();
    notifyListeners();

    try {
      await PermissionService.requestStorageAndAudioPermissions();

      final allExcludedOrExisting = {..._existingNormalizedPaths, ..._excludedNormalizedPaths};
      final result = await MusicImportService.pickAndImportAudioFiles(
        existingNormalizedPaths: allExcludedOrExisting,
        existingContentHashes: _existingContentHashes,
        cancelToken: _currentImportCancelToken,
        onProgress: (prog) {
          _importProgress = prog;
          notifyListeners();
        },
      );

      _isImporting = false;
      _currentImportCancelToken = null;

      if (result.hasImported) {
        final existingIds = _songs.map((s) => s.id).toSet();
        final newUnique = result.importedSongs.where((s) => !existingIds.contains(s.id)).toList();
        _songs.insertAll(0, newUnique);
        _invalidateCatalogCache();
        if (_currentSong != null && !_currentSong!.isDemo) {
          _queue = AudioPlayerService.deduplicateSongs(_songs);
          _audioService.setQueue(_queue, initialIndex: _queueIndex);
        }
        _statusNotice = 'Imported ${newUnique.length} audio file(s).';
        unawaited(_persistImportedSongs(result.importedSongs));
      } else if (result.wasCancelled) {
        _statusNotice = 'Import cancelled. ${result.importedSongs.length} track(s) kept.';
      } else if (result.duplicateCount > 0 && result.importedSongs.isEmpty) {
        _statusNotice = '${result.duplicateCount} duplicate file(s) already in library.';
      } else if (result.errorMessage != null) {
        _playbackErrorMessage = result.errorMessage;
      } else if (result.importedSongs.isEmpty) {
        _statusNotice = 'No audio files found in selected files.';
      }

      notifyListeners();
      return result;
    } finally {
      _isImporting = false;
      _currentImportCancelToken = null;
      notifyListeners();
    }
  }

  /// Scans default device music locations (/storage/emulated/0/Music, Download, SD cards).
  Future<ImportResult> scanCommonMusicFolders({bool recursive = true}) async {
    if (_isImporting) {
      return const ImportResult(
        importedSongs: [],
        errorMessage: 'An import operation is already in progress.',
      );
    }

    _isImporting = true;
    _currentImportCancelToken = CancellationToken();
    notifyListeners();

    try {
      await PermissionService.requestStorageAndAudioPermissions();

      final allExcludedOrExisting = {..._existingNormalizedPaths, ..._excludedNormalizedPaths};
      final result = await MusicImportService.scanCommonMusicFolders(
        recursive: recursive,
        existingNormalizedPaths: allExcludedOrExisting,
        existingContentHashes: _existingContentHashes,
        cancelToken: _currentImportCancelToken,
        onProgress: (prog) {
          _importProgress = prog;
          notifyListeners();
        },
      );

      _isImporting = false;
      _currentImportCancelToken = null;

      if (result.hasImported) {
        final existingIds = _songs.map((s) => s.id).toSet();
        final newUnique = result.importedSongs.where((s) => !existingIds.contains(s.id)).toList();
        _songs.insertAll(0, newUnique);
        _invalidateCatalogCache();
        if (_currentSong != null && !_currentSong!.isDemo) {
          _queue = AudioPlayerService.deduplicateSongs(_songs);
          _audioService.setQueue(_queue, initialIndex: _queueIndex);
        }
        _statusNotice = 'Imported ${newUnique.length} track(s) from device music folders.';
        unawaited(_persistImportedSongs(result.importedSongs));
      } else if (result.wasCancelled) {
        _statusNotice = 'Import cancelled. ${result.importedSongs.length} track(s) kept.';
      } else if (result.duplicateCount > 0 && result.importedSongs.isEmpty) {
        _statusNotice = '${result.duplicateCount} duplicate file(s) already in library.';
      } else if (result.errorMessage != null) {
        _playbackErrorMessage = result.errorMessage;
      } else if (result.importedSongs.isEmpty) {
        _statusNotice = 'No audio files found in standard music folders.';
      }

      notifyListeners();
      return result;
    } finally {
      _isImporting = false;
      _currentImportCancelToken = null;
      notifyListeners();
    }
  }

  /// Checks whether audio or storage access is granted.
  Future<bool> checkStoragePermissions() async {
    return await PermissionService.hasAudioPermission();
  }

  /// Explicitly requests Android audio & storage runtime permissions.
  Future<bool> requestStoragePermissions() async {
    final granted = await PermissionService.requestStorageAndAudioPermissions();
    notifyListeners();
    return granted;
  }

  /// Opens the Android system application settings page.
  Future<void> openAppSettings() async {
    await PermissionService.openAppSettingsPage();
  }

  /// Rescans all registered folder locations for newly added audio tracks safely.
  Future<void> rescanLibrary() async {
    if (_isImporting) return;

    _isImporting = true;
    _currentImportCancelToken = CancellationToken();
    _statusNotice = 'Rescanning library locations...';
    notifyListeners();

    try {
      final locations = await _apiClient.fetchImportedLocations();
      int totalNew = 0;

      for (final loc in locations) {
        if (_currentImportCancelToken?.isCancelled ?? false) break;
        final path = loc['folder_path']?.toString();
        final isRec = loc['is_recursive'] == true;
        if (path != null && Directory(path).existsSync()) {
          final res = await MusicImportService.scanFolder(
            folderPath: path,
            recursive: isRec,
            existingNormalizedPaths: {..._existingNormalizedPaths, ..._excludedNormalizedPaths},
            existingContentHashes: _existingContentHashes,
            cancelToken: _currentImportCancelToken,
          );
          if (res.hasImported) {
            totalNew += res.importedSongs.length;
            _songs.insertAll(0, res.importedSongs);
            _invalidateCatalogCache();
            unawaited(_persistImportedSongs(res.importedSongs));
          }
        }
      }

      if (_currentImportCancelToken?.isCancelled ?? false) {
        _statusNotice = 'Rescan cancelled.';
      } else if (totalNew > 0) {
        _queue = List<Song>.from(_songs);
        _statusNotice = 'Rescan complete: found $totalNew new track(s).';
      } else {
        _statusNotice = 'Rescan complete: library is up to date.';
      }
    } catch (_) {
      _statusNotice = 'Rescan complete.';
    } finally {
      _isImporting = false;
      _currentImportCancelToken = null;
      notifyListeners();
    }
  }

  /// Cancels ongoing import scan safely preserving already parsed tracks.
  void cancelImport() {
    _currentImportCancelToken?.cancel();
    notifyListeners();
  }

  /// Sends imported song metadata asynchronously to FastAPI using atomic batch requests
  /// without blocking playback, hammering the backend, or thrashing UI rebuilds.
  Future<void> _persistImportedSongs(List<Song> newSongs) async {
    final validSongs = newSongs.where((s) => !s.isDemo).toList();
    if (validSongs.isEmpty) return;

    // Always persist immediately to local SQLite database (100% offline)
    try {
      await _localDb.insertSongsBatch(validSongs);
    } catch (e) {
      debugPrint('[Controller] Local DB batch insert note: $e');
    }

    final stopwatch = Stopwatch()..start();
    debugPrint('[SONIQO Diagnostic] [${DateTime.now().toIso8601String()}] Bulk persist started for ${validSongs.length} songs');

    // Fast check: probe remote API liveness with a quick 250ms timeout.
    // If offline (standard on device without local server), skip remote sync immediately.
    // All tracks are already securely stored in local SQLite above.
    bool isBackendAvailable = false;
    try {
      isBackendAvailable = await _apiClient.checkHealth().timeout(const Duration(milliseconds: 250));
    } catch (_) {
      isBackendAvailable = false;
    }

    if (!isBackendAvailable) {
      debugPrint('[SONIQO Diagnostic] Remote backend offline; skipped remote sync (${validSongs.length} tracks persisted in local SQLite in ${stopwatch.elapsedMilliseconds}ms)');
      return;
    }

    const int batchSize = 100;
    bool hasUpdates = false;

    for (int i = 0; i < validSongs.length; i += batchSize) {
      final end = (i + batchSize < validSongs.length) ? i + batchSize : validSongs.length;
      final batch = validSongs.sublist(i, end);

      try {
        final savedBatch = await _apiClient.bulkCreateSongs(batch);
        if (savedBatch.isNotEmpty) {
          final Map<String, int> dbIdMap = {
            for (final s in savedBatch)
              if (s.filePath != null && s.dbId != null)
                MusicImportService.normalizePath(s.filePath!): s.dbId!
          };

          for (int idx = 0; idx < _songs.length; idx++) {
            final fp = _songs[idx].filePath;
            if (fp != null) {
              final norm = MusicImportService.normalizePath(fp);
              final newDbId = dbIdMap[norm];
              if (newDbId != null && _songs[idx].dbId != newDbId) {
                _songs[idx] = _songs[idx].copyWith(dbId: newDbId);
                hasUpdates = true;
              }
            }
          }

          if (_currentSong?.filePath != null) {
            final norm = MusicImportService.normalizePath(_currentSong!.filePath!);
            final newDbId = dbIdMap[norm];
            if (newDbId != null && _currentSong!.dbId != newDbId) {
              _currentSong = _currentSong!.copyWith(dbId: newDbId);
              hasUpdates = true;
            }
          }
        }
      } catch (e) {
        // Backend offline or timeout: stop attempting subsequent batches
        debugPrint('[SONIQO Diagnostic] Bulk persist batch offline/fallback: $e');
        break;
      }
    }

    debugPrint('[SONIQO Diagnostic] [${DateTime.now().toIso8601String()}] [${stopwatch.elapsedMilliseconds}ms] Bulk persist completed');

    if (hasUpdates) {
      notifyListeners();
    }
  }

  // =========================================================================
  // METADATA & TAG EDITING (Dynamic category updates)
  // =========================================================================

  /// Updates song metadata (language, moods, genres, title, artist) in memory
  /// and persists changes to the backend. Updates dynamic categories immediately.
  Future<void> updateSongMetadata(
    String songId, {
    String? title,
    String? artist,
    String? album,
    String? language,
    bool? languageVerified,
    String? secondaryLanguages,
    List<String>? moods,
    List<String>? genres,
  }) async {
    final idx = _songs.indexWhere((s) => s.id == songId);
    if (idx < 0) return;

    final oldSong = _songs[idx];
    final updated = oldSong.copyWith(
      title: title,
      artist: artist,
      album: album,
      language: language,
      languageVerified: languageVerified ?? true,
      secondaryLanguages: secondaryLanguages,
      moods: moods,
      genres: genres,
    );

    _updateSongInMemory(updated);
    notifyListeners();

    unawaited(_localDb.updateSong(updated).catchError((_) {}));

    if (updated.dbId != null) {
      final payload = <String, dynamic>{};
      if (title != null) payload['title'] = title;
      if (artist != null) payload['artist_name'] = artist;
      if (album != null) payload['album_title'] = album;
      if (language != null) payload['language'] = language;
      if (languageVerified != null) payload['language_verified'] = languageVerified;
      if (secondaryLanguages != null) payload['secondary_languages'] = secondaryLanguages;
      if (moods != null) payload['moods'] = moods;
      if (genres != null) payload['genres'] = genres;

      await _apiClient.updateSongMetadata(updated.dbId!, payload).catchError((_) => null);
    }
  }

  /// Bulk assigns language to multiple selected songs in-memory and persists to MySQL.
  /// User manual changes are marked as verified by default and survive rescans.
  Future<int> bulkUpdateLanguage(
    List<String> songIds,
    String language, {
    bool verified = true,
    String? secondaryLanguages,
  }) async {
    if (songIds.isEmpty) return 0;
    final norm = MusicLanguages.normalize(language);
    final targetIds = songIds.toSet();
    final affectedDbIds = <int>[];

    for (int i = 0; i < _songs.length; i++) {
      if (targetIds.contains(_songs[i].id)) {
        final updated = _songs[i].copyWith(
          language: norm,
          languageVerified: verified,
          secondaryLanguages: secondaryLanguages ?? _songs[i].secondaryLanguages,
        );
        _songs[i] = updated;
        if (updated.dbId != null) {
          affectedDbIds.add(updated.dbId!);
        }
      }
    }

    for (int i = 0; i < _queue.length; i++) {
      if (targetIds.contains(_queue[i].id)) {
        _queue[i] = _queue[i].copyWith(
          language: norm,
          languageVerified: verified,
          secondaryLanguages: secondaryLanguages ?? _queue[i].secondaryLanguages,
        );
      }
    }

    if (_currentSong != null && targetIds.contains(_currentSong!.id)) {
      _currentSong = _currentSong!.copyWith(
        language: norm,
        languageVerified: verified,
        secondaryLanguages: secondaryLanguages ?? _currentSong!.secondaryLanguages,
      );
    }

    _statusNotice = 'Updated language to $norm for ${targetIds.length} track(s).';
    notifyListeners();

    unawaited(_localDb.bulkUpdateLanguage(
      targetIds.toList(),
      norm,
      verified: verified,
      secondaryLanguages: secondaryLanguages,
    ).catchError((_) {}));

    if (affectedDbIds.isNotEmpty) {
      await _apiClient.bulkUpdateSongs(
        dbIds: affectedDbIds,
        language: norm,
        languageVerified: verified,
        secondaryLanguages: secondaryLanguages,
      ).catchError((_) => false);
    }

    return targetIds.length;
  }

  void _updateSongInMemory(Song updated) {
    final sIdx = _songs.indexWhere((s) => s.id == updated.id);
    if (sIdx >= 0) _songs[sIdx] = updated;

    final qIdx = _queue.indexWhere((s) => s.id == updated.id);
    if (qIdx >= 0) _queue[qIdx] = updated;

    final rIdx = _recentlyPlayed.indexWhere((s) => s.id == updated.id);
    if (rIdx >= 0) _recentlyPlayed[rIdx] = updated;

    if (_currentSong?.id == updated.id) {
      _currentSong = updated;
    }
  }

  // =========================================================================
  // BACKEND SYNCHRONIZATION & PERSISTENCE
  // =========================================================================

  /// Probes the backend on startup and restores saved library metadata.
  Future<void> initBackendSync() async {
    _isSyncing = true;
    notifyListeners();

    try {
      final isHealthy = await _apiClient.checkDbHealth();
      if (isHealthy) {
        _isBackendConnected = true;
        _backendStatusNotice = 'Connected to MySQL Database.';
        await _restoreLibraryFromBackend();
      } else {
        _isBackendConnected = false;
        _backendStatusNotice = 'Backend offline: operating in local playback mode.';
      }
    } catch (_) {
      _isBackendConnected = false;
      _backendStatusNotice = 'Backend unavailable: operating in local playback mode.';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> syncWithBackend() => initBackendSync();

  Future<void> _restoreLibraryFromBackend() async {
    try {
      final savedSongs = await _apiClient.fetchSongs(page: 1, limit: 5000);
      for (final saved in savedSongs) {
        bool fileExistsOnThisDevice = false;
        if (saved.filePath != null && saved.filePath!.isNotEmpty) {
          try {
            fileExistsOnThisDevice = File(saved.filePath!).existsSync();
          } catch (_) {
            fileExistsOnThisDevice = false;
          }
        }

        final resolvedArtworkPath = ArtworkCacheService.resolveArtworkPath(
          artworkPath: saved.artworkPath,
          contentHash: saved.contentHash,
          artist: saved.artist,
          album: saved.album,
        );

        final resolved = saved.copyWith(
          isAvailable: fileExistsOnThisDevice,
          artworkPath: resolvedArtworkPath,
        );

        if (saved.filePath != null && saved.filePath!.isNotEmpty) {
          _existingNormalizedPaths.add(MusicImportService.normalizePath(saved.filePath!));
        }
        if (saved.contentHash != null && saved.contentHash!.isNotEmpty) {
          _existingContentHashes.add(saved.contentHash!);
        }

        final existingIdx = _songs.indexWhere((s) =>
            (s.dbId != null && s.dbId == saved.dbId) ||
            (s.filePath != null &&
                saved.filePath != null &&
                MusicImportService.normalizePath(s.filePath!) ==
                    MusicImportService.normalizePath(saved.filePath!)));

        if (existingIdx >= 0) {
          _songs[existingIdx] = resolved.copyWith(
            artworkBytes: _songs[existingIdx].artworkBytes,
            artworkPath: resolved.artworkPath ?? _songs[existingIdx].artworkPath,
          );
        } else {
          _songs.insert(0, resolved);
        }
      }

      if ((_currentSong == null || _currentSong!.isDemo) && _songs.any((s) => !s.isDemo)) {
        _currentSong = _songs.firstWhere((s) => !s.isDemo);
      }
      _queue = List<Song>.from(_songs);

      final favoriteDbIds = await _apiClient.fetchFavorites();
      for (final song in _songs) {
        if (song.dbId != null && favoriteDbIds.contains(song.dbId)) {
          _favoriteIds.add(song.id);
        }
      }

      final savedPlaylists = await _apiClient.fetchPlaylists();
      if (savedPlaylists.isNotEmpty) {
        _playlists.clear();
        _playlists.addAll(savedPlaylists);
      }
    } catch (_) {}
  }

  // =========================================================================
  // PLAYBACK OPERATIONS (Always responsive & non-blocking)
  // =========================================================================

  Future<void> playSong(
    Song song, {
    List<Song>? queueContext,
    String? sourceContext,
    Duration? initialPosition,
    String caller = 'ui',
  }) async {
    _playbackErrorMessage = null;

    if (sourceContext != null && sourceContext.trim().isNotEmpty) {
      _playbackSourceDescription = sourceContext.trim();
    }

    if (queueContext != null && queueContext.isNotEmpty) {
      _queue = AudioPlayerService.deduplicateSongs(queueContext);
      final idx = _queue.indexWhere((s) => s.id == song.id);
      _queueIndex = idx >= 0 ? idx : 0;
    } else {
      if (!_queue.any((s) => s.id == song.id)) {
        _queue.add(song);
      }
      _queueIndex = _queue.indexWhere((s) => s.id == song.id);
    }

    _recentlyPlayed.removeWhere((s) => s.id == song.id);
    _recentlyPlayed.insert(0, song);
    if (_recentlyPlayed.length > 20) {
      _recentlyPlayed.removeLast();
    }

    unawaited(_localDb.recordPlaybackStart(song.id).catchError((_) {}));

    // Ensure Android 13+ notification permission is requested for lockscreen & status-bar controls
    unawaited(PermissionService.requestNotificationPermission().catchError((_) => true));

    if (song.dbId != null) {
      unawaited(_apiClient.recordHistory(song.dbId!).catchError((_) => false));
    }

    _currentSong = song;
    notifyListeners();

    _statusNotice = null;
    final ok = await _audioService.playSong(
      song,
      queueContext: _queue,
      initialPosition: initialPosition,
      caller: caller,
    );
    if (ok) {
      _currentSong = _audioService.currentSong ?? song;
      _queue = List<Song>.from(_audioService.queue);
      _queueIndex = _audioService.queueIndex;
      _isPlaying = _audioService.isPlaying;
    } else {
      _currentSong = song;
      _isPlaying = false;
      if (_audioService.lastError != null && _audioService.lastError!.isNotEmpty) {
        _playbackErrorMessage = 'Could not decode or play "${song.title}".';
      }
    }

    unawaited(savePlaybackStateImmediate());
    notifyListeners();
  }

  Future<void> pause({String caller = 'ui_button'}) async {
    if (_isPlaying || _audioService.isPlaying) {
      await _audioService.pause(caller: caller);
      _isPlaying = _audioService.isPlaying;
      _flushListeningTime();
      unawaited(savePlaybackStateImmediate());
      notifyListeners();
    }
  }

  Future<void> togglePlayPause({String caller = 'ui_button'}) async {
    _playbackErrorMessage = null;
    if (_currentSong == null && _songs.isNotEmpty) {
      await playSong(_songs.first, caller: caller);
      return;
    }

    if (_isPlaying) {
      await _audioService.pause(caller: caller);
      _isPlaying = _audioService.isPlaying;
      _flushListeningTime();
      unawaited(savePlaybackStateImmediate());
    } else {
      if (_currentSong != null && (_currentSong!.hasFile || _currentSong!.isDemo)) {
        if (_audioService.currentSong?.id == _currentSong!.id &&
            _audioService.processingState != ProcessingState.idle) {
          await _audioService.resume(caller: caller);
          _isPlaying = _audioService.isPlaying;
        } else {
          await playSong(
            _currentSong!,
            queueContext: _queue,
            initialPosition: _currentPosition,
            caller: caller,
          );
        }
      } else if (_currentSong != null) {
        _isPlaying = true;
      }
      unawaited(savePlaybackStateImmediate());
    }
    notifyListeners();
  }

  Future<void> seekTo(Duration position, {String caller = 'ui_button'}) async {
    if (_currentSong != null) {
      await _audioService.seek(position, caller: caller);
    }
    _currentPosition = position;
    unawaited(savePlaybackStateImmediate());
    notifyListeners();
  }

  Future<void> nextSong({bool autoAdvance = false, String caller = 'ui_button'}) async {
    if (_audioService.queue.isEmpty && _queue.isNotEmpty) {
      _audioService.setQueue(_queue, initialIndex: _queueIndex, caller: caller);
    }
    await _audioService.playNext(caller: caller);
  }

  Future<void> previousSong({String caller = 'ui_button'}) async {
    if (_audioService.queue.isEmpty && _queue.isNotEmpty) {
      _audioService.setQueue(_queue, initialIndex: _queueIndex, caller: caller);
    }
    await _audioService.playPrevious(caller: caller);
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    await _audioService.setVolume(_volume);
    notifyListeners();
  }

  void playAll(List<Song> songs) {
    if (songs.isEmpty) return;
    playSong(songs.first, queueContext: songs);
  }

  void shufflePlay(List<Song> songs) {
    if (songs.isEmpty) return;
    _audioService.setShuffle(true);
    final shuffled = List<Song>.from(songs)..shuffle();
    playSong(shuffled.first, queueContext: shuffled);
  }

  void shuffleAll() {
    shufflePlay(_songs);
  }

  void addSongsToQueue(List<Song> songs) {
    for (final song in songs) {
      _audioService.addToQueue(song);
    }
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    notifyListeners();
  }

  void playNext(Song song) {
    _audioService.addPlayNext(song);
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    _statusNotice = 'Playing next: ${song.title}';
    savePlaybackStateImmediate();
    notifyListeners();
  }

  void addToQueue(Song song) {
    _audioService.addToQueue(song);
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    _statusNotice = 'Added to queue: ${song.title}';
    savePlaybackStateImmediate();
    notifyListeners();
  }

  void reshuffleUpcoming() {
    _audioService.reshuffleUpcoming();
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    _statusNotice = 'Queue reshuffled';
    savePlaybackStateImmediate();
    notifyListeners();
  }

  void addToPlaylist(String playlistId, Song song) {
    addSongToPlaylist(playlistId, song);
  }

  Future<void> clearPlaybackHistory() async {
    _recentlyPlayed.clear();
    await _localDb.clearHistory();
    _statusNotice = 'Playback history cleared.';
    notifyListeners();
  }

  Future<void> resetDatabaseIndex() async {
    await _localDb.clearSongs();
    _songs.clear();
    _queue.clear();
    _queueIndex = 0;
    _currentSong = null;
    _statusNotice = 'Library database reset.';
    notifyListeners();
  }

  // Queue Operations
  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;
    _audioService.removeFromQueue(index);
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    savePlaybackStateImmediate();
    notifyListeners();
  }

  void insertIntoQueue(int index, Song song) {
    _audioService.insertIntoQueue(index, song);
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    savePlaybackStateImmediate();
    notifyListeners();
  }

  void reorderQueue(int oldIndex, int newIndex) {
    _audioService.reorderQueue(oldIndex, newIndex);
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    savePlaybackStateImmediate();
    notifyListeners();
  }

  /// Reorder queue using direct adjusted indices (used by modern onReorderItem callback)
  void reorderQueueDirect(int oldIndex, int newIndex) {
    _audioService.reorderQueue(oldIndex, newIndex);
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    savePlaybackStateImmediate();
    notifyListeners();
  }

  void playQueueItem(int index) {
    if (index >= 0 && index < _queue.length) {
      _audioService.playQueueItem(index);
      _queue = List<Song>.from(_audioService.queue);
      _queueIndex = _audioService.queueIndex;
      _currentSong = _queue.isNotEmpty ? _queue[_queueIndex] : null;
      savePlaybackStateImmediate();
      notifyListeners();
    }
  }

  void restoreSavedQueue(List<Song> savedQueue, int activeIndex) {
    _audioService.restoreQueue(queue: savedQueue, activeIndex: activeIndex, isShuffle: isShuffleEnabled);
    _queue = List<Song>.from(_audioService.queue);
    _queueIndex = _audioService.queueIndex;
    if (_queue.isNotEmpty && _queueIndex < _queue.length) {
      _currentSong = _queue[_queueIndex];
    }
    savePlaybackStateImmediate();
    notifyListeners();
  }

  void clearQueue() {
    _queue.clear();
    _queueIndex = 0;
    _currentSong = null;
    _isPlaying = false;
    _audioService.stop();
    notifyListeners();
  }

  void toggleQueue() {
    _isQueueVisible = !_isQueueVisible;
    notifyListeners();
  }

  void clearStatusNotice() {
    _statusNotice = null;
    _playbackErrorMessage = null;
    notifyListeners();
  }

  // Nav Actions
  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
  }

  void setNavIndex(int index) {
    if (_navIndex != index) {
      _navIndex = index;
      _selectedAlbumFilter = null;
      _selectedArtistFilter = null;
      _selectedLanguageFilter = null;
      _selectedGenreFilter = null;
      _activeSmartPlaylist = null;
      notifyListeners();
    }
  }

  void filterByAlbum(String albumName) {
    _selectedAlbumFilter = albumName;
    _selectedArtistFilter = null;
    _selectedLanguageFilter = null;
    _selectedGenreFilter = null;
    _activeSmartPlaylist = null;
    _navIndex = 1;
    notifyListeners();
  }

  void filterByArtist(String artistName) {
    _selectedArtistFilter = artistName;
    _selectedAlbumFilter = null;
    _selectedLanguageFilter = null;
    _selectedGenreFilter = null;
    _activeSmartPlaylist = null;
    _navIndex = 1;
    notifyListeners();
  }

  void clearFilter() {
    _selectedAlbumFilter = null;
    _selectedArtistFilter = null;
    _selectedLanguageFilter = null;
    _selectedGenreFilter = null;
    _activeSmartPlaylist = null;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void clearSearch() {
    _searchQuery = '';
    notifyListeners();
  }

  void selectSong(Song song) {
    playSong(song, queueContext: filteredSongs);
  }

  // =========================================================================
  // FAVORITES PERSISTENCE
  // =========================================================================

  bool isFavorite(String songId) => _favoriteIds.contains(songId);

  void toggleFavorite(String songId) {
    final isFav = _favoriteIds.contains(songId);
    if (isFav) {
      _favoriteIds.remove(songId);
    } else {
      _favoriteIds.add(songId);
    }
    notifyListeners();

    _localDb.setFavorite(songId, !isFav).catchError((_) {});
    _audioService.syncNotification();

    final song = _songs.firstWhere(
      (s) => s.id == songId,
      orElse: () => Song(
        id: songId,
        title: '',
        artist: '',
        album: '',
        duration: Duration.zero,
        trackNumber: 1,
      ),
    );

    if (song.dbId != null) {
      if (isFav) {
        _apiClient.removeFavorite(song.dbId!).catchError((_) => false);
      } else {
        _apiClient.addFavorite(song.dbId!).catchError((_) => false);
      }
    }
  }

  // =========================================================================
  // ARTWORK UPDATE & FAST SCROLL
  // =========================================================================

  bool _isFastScrolling = false;
  bool get isFastScrolling => _isFastScrolling;

  void setFastScrolling(bool isFast) {
    if (_isFastScrolling == isFast) return;
    _isFastScrolling = isFast;
    ArtworkRegenerationService.instance.setPaused(isFast);
  }

  void updateSongArtwork(String songId, String artworkPath) {
    bool changed = false;

    // 1. Update in master _songs
    final idx = _songs.indexWhere((s) => s.id == songId);
    if (idx != -1) {
      _songs[idx] = _songs[idx].copyWith(artworkPath: artworkPath);
      changed = true;
    }

    // 2. Update in current queue
    for (int i = 0; i < _queue.length; i++) {
      if (_queue[i].id == songId) {
        _queue[i] = _queue[i].copyWith(artworkPath: artworkPath);
        changed = true;
      }
    }

    // 3. Update in recently played
    for (int i = 0; i < _recentlyPlayed.length; i++) {
      if (_recentlyPlayed[i].id == songId) {
        _recentlyPlayed[i] = _recentlyPlayed[i].copyWith(artworkPath: artworkPath);
        changed = true;
      }
    }

    // 4. Update in active song and refresh notification MediaItem
    if (_currentSong?.id == songId) {
      _currentSong = _currentSong!.copyWith(artworkPath: artworkPath);
      _audioService.refreshCurrentMediaItemArtwork(artworkPath);
      changed = true;
    }

    if (changed) {
      notifyListeners();
    }
  }

  // =========================================================================
  // PLAYLIST PERSISTENCE
  // =========================================================================

  bool createPlaylist(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;

    final tempId = 'pl_${DateTime.now().millisecondsSinceEpoch}';
    final playlist = Playlist(id: tempId, name: trimmed);
    _playlists.add(playlist);
    notifyListeners();

    _localDb.createPlaylist(trimmed).catchError((_) => Playlist(id: tempId, name: trimmed, songs: []));

    _apiClient.createPlaylist(trimmed).then((saved) {
      if (saved != null && saved.dbId != null) {
        final idx = _playlists.indexWhere((p) => p.id == tempId);
        if (idx >= 0) {
          _playlists[idx] = playlist.copyWith(dbId: saved.dbId);
          notifyListeners();
        }
      }
    }).catchError((_) => null);

    return true;
  }

  void deletePlaylist(String playlistId) {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx >= 0) {
      final p = _playlists.removeAt(idx);
      notifyListeners();

      _localDb.deletePlaylist(playlistId).catchError((_) {});

      if (p.dbId != null) {
        _apiClient.deletePlaylist(p.dbId!).catchError((_) => false);
      }
    }
  }

  void addSongToPlaylist(String playlistId, Song song) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index >= 0) {
      if (!_playlists[index].songs.any((s) => s.id == song.id)) {
        _playlists[index].songs.add(song);
        notifyListeners();

        _localDb.addSongToPlaylist(playlistId, song.id).catchError((_) {});

        final p = _playlists[index];
        if (p.dbId != null && song.dbId != null) {
          _apiClient.addSongToPlaylist(p.dbId!, song.dbId!).catchError((_) => false);
        }
      }
    }
  }

  void removeSongFromPlaylist(String playlistId, String songId) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index >= 0) {
      final removedSong = _playlists[index].songs.firstWhere(
            (s) => s.id == songId,
            orElse: () => Song(
              id: songId,
              title: '',
              artist: '',
              album: '',
              duration: Duration.zero,
              trackNumber: 1,
            ),
          );
      _playlists[index].songs.removeWhere((s) => s.id == songId);
      notifyListeners();

      _localDb.removeSongFromPlaylist(playlistId, songId).catchError((_) {});

      final p = _playlists[index];
      if (p.dbId != null && removedSong.dbId != null) {
        _apiClient
            .removeSongFromPlaylist(p.dbId!, removedSong.dbId!)
            .catchError((_) => false);
      }
    }
  }

  bool renamePlaylist(String playlistId, String newName) {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return false;
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index >= 0) {
      _playlists[index] = _playlists[index].copyWith(name: trimmed);
      notifyListeners();
      _localDb.renamePlaylist(playlistId, trimmed).catchError((_) {});
      return true;
    }
    return false;
  }

  void reorderPlaylistSongs(String playlistId, int oldIndex, int newIndex) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index >= 0) {
      final playlist = _playlists[index];
      if (oldIndex < 0 || oldIndex >= playlist.songs.length) return;
      if (newIndex < 0 || newIndex > playlist.songs.length) return;
      int targetIndex = newIndex;
      if (oldIndex < newIndex) {
        targetIndex -= 1;
      }
      final song = playlist.songs.removeAt(oldIndex);
      playlist.songs.insert(targetIndex, song);
      notifyListeners();
      final songIds = playlist.songs.map((s) => s.id).toList();
      _localDb.reorderPlaylistSongs(playlistId, songIds).catchError((_) {});
    }
  }

  /// Exports playlist as standard M3U UTF-8 playlist format.
  String exportPlaylistToM3u(String playlistId) {
    final pl = _playlists.firstWhere((p) => p.id == playlistId, orElse: () => Playlist(id: '', name: ''));
    if (pl.id.isEmpty) return '';

    final buffer = StringBuffer('#EXTM3U\n');
    for (final s in pl.songs) {
      buffer.writeln('#EXTINF:${s.duration.inSeconds},${s.artist} - ${s.title}');
      buffer.writeln(s.filePath ?? '');
    }
    return buffer.toString();
  }

  /// Imports playlist from M3U content, matching existing library tracks.
  int importPlaylistFromM3u(String playlistName, String m3uContent) {
    final lines = m3uContent.split('\n');
    final matchedSongs = <Song>[];

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;

      // Find song with matching filePath or title
      final match = _songs.firstWhere(
        (s) => (s.filePath != null && s.filePath == trimmed) ||
               (s.filePath != null && s.filePath!.endsWith(trimmed)) ||
               s.title.toLowerCase() == trimmed.toLowerCase(),
        orElse: () => const Song(id: '', title: '', artist: '', album: '', duration: Duration.zero, trackNumber: 0),
      );
      if (match.id.isNotEmpty && !matchedSongs.any((s) => s.id == match.id)) {
        matchedSongs.add(match);
      }
    }

    if (matchedSongs.isEmpty) return 0;

    createPlaylist(playlistName);
    final created = _playlists.lastWhere((p) => p.name == playlistName, orElse: () => Playlist(id: '', name: ''));
    if (created.id.isNotEmpty) {
      for (final s in matchedSongs) {
        addSongToPlaylist(created.id, s);
      }
    }
    return matchedSongs.length;
  }

  /// Removes a song from SONIQO's library and persistence.
  /// The physical audio file remains completely safe on user device storage.
  Future<void> removeSongFromLibrary(Song song, {bool excludeFromFutureScans = true}) async {
    final songId = song.id;
    _songs.removeWhere((s) => s.id == songId);
    _invalidateCatalogCache();
    _recentlyPlayed.removeWhere((s) => s.id == songId);
    _favoriteIds.remove(songId);

    for (final pl in _playlists) {
      pl.songs.removeWhere((s) => s.id == songId);
    }

    if (song.filePath != null) {
      final norm = MusicImportService.normalizePath(song.filePath!);
      _existingNormalizedPaths.remove(norm);
      if (excludeFromFutureScans) {
        _excludedNormalizedPaths.add(norm);
      }
    }
    if (song.contentHash != null) {
      _existingContentHashes.remove(song.contentHash!);
    }

    // Playback-aware: safely advance if the currently playing song is removed
    final isCurrent = _currentSong?.id == songId;
    final qIdx = _queue.indexWhere((s) => s.id == songId);
    if (qIdx >= 0) {
      _queue.removeAt(qIdx);
      if (_queue.isEmpty) {
        _currentSong = null;
        _isPlaying = false;
        await _audioService.stop();
      } else if (isCurrent) {
        _queueIndex = _queueIndex.clamp(0, _queue.length - 1);
        unawaited(playSong(_queue[_queueIndex]));
      } else if (qIdx < _queueIndex) {
        _queueIndex--;
      }
    } else if (isCurrent) {
      if (_queue.isNotEmpty) {
        _queueIndex = 0;
        unawaited(playSong(_queue.first));
      } else {
        _currentSong = null;
        _isPlaying = false;
        await _audioService.stop();
      }
    }

    _statusNotice = 'Removed "${song.title}" from library.';
    notifyListeners();

    await _localDb.removeSongFromLibrary(songId, excludeFromFutureScans: excludeFromFutureScans);
  }

  /// Permanently deletes an audio file from device storage, then cleans up library state.
  /// Requires explicit user confirmation beforehand.
  Future<bool> deleteAudioFile(Song song) async {
    final filePath = song.filePath;
    if (filePath == null || filePath.isEmpty || song.isDemo) {
      // Demo tracks or tracks without physical file paths are removed from library
      await removeSongFromLibrary(song);
      return true;
    }

    // If currently playing, stop playback first so file is not locked by ExoPlayer
    if (_currentSong?.id == song.id) {
      await _audioService.stop();
    }

    bool fileDeleted = false;
    try {
      final file = File(filePath);
      if (file.existsSync()) {
        file.deleteSync();
        fileDeleted = true;
      } else {
        fileDeleted = true; // Already gone from disk
      }
    } catch (e) {
      debugPrint('[Controller] Physical storage file delete notice (Scoped Storage restricted): $e');
      // On Android 10+ Scoped Storage, direct POSIX deleteSync is restricted.
      // We still cleanly purge the song from SQLite, playlists, and add it to
      // excluded_songs so it is completely removed from the user's music experience.
      fileDeleted = false;
    }

    await removeSongFromLibrary(song, excludeFromFutureScans: true);
    await savePlaybackStateImmediate();
    _statusNotice = fileDeleted
        ? 'Permanently deleted "${song.title}".'
        : 'Removed "${song.title}" from library (storage delete restricted by Android).';
    notifyListeners();
    return true;
  }

  /// Bulk removes multiple songs from the library without touching physical files.
  Future<void> removeSongsFromLibraryBatch(List<String> songIds, {bool excludeFromFutureScans = true}) async {
    if (songIds.isEmpty) return;
    final idSet = songIds.toSet();

    _songs.removeWhere((s) => idSet.contains(s.id));
    _invalidateCatalogCache();
    _recentlyPlayed.removeWhere((s) => idSet.contains(s.id));
    _favoriteIds.removeWhere((id) => idSet.contains(id));

    for (final pl in _playlists) {
      pl.songs.removeWhere((s) => idSet.contains(s.id));
    }

    final isCurrentRemoved = _currentSong != null && idSet.contains(_currentSong!.id);
    _queue.removeWhere((s) => idSet.contains(s.id));

    if (_queue.isEmpty) {
      _currentSong = null;
      _isPlaying = false;
      await _audioService.stop();
      _queueIndex = 0;
    } else if (isCurrentRemoved) {
      _queueIndex = _queueIndex.clamp(0, _queue.length - 1);
      unawaited(playSong(_queue[_queueIndex]));
    } else if (_currentSong != null) {
      final activeIdx = _queue.indexWhere((s) => s.id == _currentSong!.id);
      _queueIndex = activeIdx >= 0 ? activeIdx : 0;
    }

    _statusNotice = 'Removed ${songIds.length} track(s) from library.';
    notifyListeners();

    await _localDb.removeSongsFromLibraryBatch(songIds, excludeFromFutureScans: excludeFromFutureScans);
  }

  /// Bulk deletes audio files from device storage, then cleans up library state.
  Future<Map<String, int>> deleteAudioFilesBatch(List<Song> songs) async {
    if (songs.isEmpty) return {'deleted': 0, 'failed': 0};

    int deleted = 0;
    int failed = 0;
    final List<String> removedIds = [];

    for (final song in songs) {
      final filePath = song.filePath;
      if (filePath != null && filePath.isNotEmpty && !song.isDemo) {
        if (_currentSong?.id == song.id) {
          await _audioService.stop();
        }
        try {
          final file = File(filePath);
          if (file.existsSync()) {
            file.deleteSync();
            deleted++;
          } else {
            deleted++;
          }
          removedIds.add(song.id);
        } catch (e) {
          failed++;
          // Even if OS denies direct disk write, purge from library
          removedIds.add(song.id);
        }
      } else {
        deleted++;
        removedIds.add(song.id);
      }
    }

    if (removedIds.isNotEmpty) {
      await removeSongsFromLibraryBatch(removedIds, excludeFromFutureScans: true);
    }

    _statusNotice = 'Deleted $deleted file(s)${failed > 0 ? ', $failed failed' : ''}.';
    notifyListeners();

    return {'deleted': deleted, 'failed': failed};
  }

  /// Returns how many file paths are currently excluded from automatic re-import.
  int get excludedSongsCount => _excludedNormalizedPaths.length;

  /// Clears the exclusion list so previously removed files will be re-scanned if present.
  Future<void> clearLibraryExclusions() async {
    await _localDb.clearExclusions();
    _excludedNormalizedPaths.clear();
    _statusNotice = 'Cleared exclusion list. All audio files can now be rescanned.';
    notifyListeners();
  }

  /// Edits audio tags and embedded artwork for a song with copy-verify-write safety.
  Future<TagEditResult> editSongTags(Song song, EditableAudioTags tags) async {
    final result = await AudioMetadataEditorService.instance.editSongTags(
      song: song,
      tags: tags,
    );

    if (result.success && result.updatedSong != null) {
      final updated = result.updatedSong!;
      final idx = _songs.indexWhere((s) => s.id == song.id);
      if (idx != -1) {
        _songs[idx] = updated;
        _invalidateCatalogCache();
      }
      if (_currentSong?.id == song.id) {
        _currentSong = updated;
      }
      for (int i = 0; i < _queue.length; i++) {
        if (_queue[i].id == song.id) {
          _queue[i] = updated;
        }
      }
      _statusNotice = result.modifiedPhysicalFile
          ? 'Updated tags & audio file for "${updated.title}".'
          : 'Updated tags in SONIQO library for "${updated.title}".';
      notifyListeners();
    }
    return result;
  }

  /// Batch updates metadata for multiple songs (e.g. whole album or folder).
  Future<List<TagEditResult>> batchEditSongs({
    required List<Song> songs,
    String? newArtist,
    String? newAlbum,
    String? newGenre,
    String? newYear,
    Uint8List? newArtworkBytes,
  }) async {
    final results = await AudioMetadataEditorService.instance.batchEditSongs(
      songs: songs,
      newArtist: newArtist,
      newAlbum: newAlbum,
      newGenre: newGenre,
      newYear: newYear,
      newArtworkBytes: newArtworkBytes,
    );

    for (final res in results) {
      if (res.success && res.updatedSong != null) {
        final updated = res.updatedSong!;
        final idx = _songs.indexWhere((s) => s.id == updated.id);
        if (idx != -1) {
          _songs[idx] = updated;
        }
        if (_currentSong?.id == updated.id) {
          _currentSong = updated;
        }
        for (int i = 0; i < _queue.length; i++) {
          if (_queue[i].id == updated.id) {
            _queue[i] = updated;
          }
        }
      }
    }

    _statusNotice = 'Batch updated ${results.where((r) => r.success).length} track(s).';
    notifyListeners();
    return results;
  }

  bool _isDisposed = false;

  @override
  void notifyListeners() {
    _cachedFilteredSongs = null;
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  void _initAdaptiveQualityMonitor() {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return;
    try {
      WidgetsBinding.instance.addTimingsCallback((timings) {
        if (_isDisposed) return;
        if (_effectsQuality != EffectsQuality.auto) return;
        _rollingTimings.addAll(timings);
        final now = DateTime.now();
        _lastJankCheck ??= now;
        if (now.difference(_lastJankCheck!).inMilliseconds >= 5000) {
          if (_rollingTimings.isNotEmpty) {
            int jankCount = 0;
            for (final t in _rollingTimings) {
              if (t.totalSpan.inMilliseconds > 16) {
                jankCount++;
              }
            }
            final jankRate = jankCount / _rollingTimings.length;
            if (jankRate > 0.10 && !_isAutoDowngradedToLite) {
              _isAutoDowngradedToLite = true;
              if (!_hasPromptedAdaptiveQuality) {
                _hasPromptedAdaptiveQuality = true;
                _adaptiveQualityNotice =
                    'Effects quality automatically set to Lite to preserve smooth playback.';
              }
              notifyListeners();
            } else if (jankRate < 0.03 && _isAutoDowngradedToLite) {
              _isAutoDowngradedToLite = false;
              notifyListeners();
            }
          }
          _rollingTimings.clear();
          _lastJankCheck = now;
        }
      });
    } catch (_) {}
  }

  @visibleForTesting
  void forceSetPlayingForTest(bool playing) {
    _isPlaying = playing;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    WidgetsBinding.instance.removeObserver(this);
    ProcessLifecycleService.instance.removeListener(_onLifecycleChanged);
    positionNotifier.dispose();
    _playbackStateSubscription?.cancel();
    _playbackStateSubscription = null;
    _listeningTrackerTimer?.cancel();
    _listeningTrackerTimer = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _apiClient.dispose();
    _audioService.dispose();
    super.dispose();
  }
}
