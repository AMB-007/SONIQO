import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' show ProcessingState;
import 'artwork_cache_service.dart';
import 'local_database_service.dart';

/// Dedicated background audio and system media notification handler for SONIQO.
/// Connects Android MediaSessionCompat, ExoPlayer, and Bluetooth/Headset buttons
/// with the Flutter application's audio engine.
class SoniqoAudioHandler extends BaseAudioHandler with SeekHandler, QueueHandler {
  static SoniqoAudioHandler? instance;
  static int _instanceCount = 0;

  // External action handlers wired to AudioPlayerService
  Future<void> Function({String caller})? onPlay;
  Future<void> Function({String caller})? onPause;
  Future<void> Function({String caller})? onStop;
  Future<void> Function(Duration position, {String caller})? onSeek;
  Future<void> Function({String caller})? onSkipToNext;
  Future<void> Function({String caller})? onSkipToPrevious;
  Future<void> Function(bool enabled, {String caller})? onSetShuffle;
  Future<void> Function(AudioServiceRepeatMode mode, {String caller})? onSetRepeatMode;
  Future<void> Function({required bool keepPlaying})? onTaskRemovedCallback;
  Future<void> Function()? onToggleFavorite;

  SoniqoAudioHandler() {
    assert(() {
      _instanceCount++;
      if (!Platform.environment.containsKey('FLUTTER_TEST') && _instanceCount > 1) {
        throw StateError('Multiple SoniqoAudioHandler instances detected! Exactly one handler must exist.');
      }
      return true;
    }());
    instance = this;
    _initDefaultState();
  }

  static const hauntedPrevious = MediaControl(
    androidIcon: 'drawable/ic_haunted_prev',
    label: 'Previous',
    action: MediaAction.skipToPrevious,
  );
  static const hauntedPlay = MediaControl(
    androidIcon: 'drawable/ic_haunted_play',
    label: 'Play',
    action: MediaAction.play,
  );
  static const hauntedPause = MediaControl(
    androidIcon: 'drawable/ic_haunted_pause',
    label: 'Pause',
    action: MediaAction.pause,
  );
  static const hauntedNext = MediaControl(
    androidIcon: 'drawable/ic_haunted_next',
    label: 'Next',
    action: MediaAction.skipToNext,
  );

  void _initDefaultState() {
    playbackState.add(
      PlaybackState(
        controls: const [
          hauntedPrevious,
          hauntedPlay,
          hauntedNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.play,
          MediaAction.pause,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
          MediaAction.stop,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: AudioProcessingState.idle,
        playing: false,
        updatePosition: Duration.zero,
        bufferedPosition: Duration.zero,
        speed: 1.0,
        updateTime: DateTime.now(),
      ),
    );
  }

  /// Synchronizes Android MediaSession and Notification with the current playback status.
  void updatePlaybackState({
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    required Duration bufferedPosition,
    required ProcessingState processingState,
    double speed = 1.0,
    bool hasPrevious = true,
    bool hasNext = true,
    bool isShuffle = false,
    bool isFavorite = false,
    AudioServiceRepeatMode repeatMode = AudioServiceRepeatMode.none,
  }) {
    final audioProcessingState = switch (processingState) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };

    final favoriteControl = MediaControl.custom(
      androidIcon: isFavorite ? 'drawable/ic_favorite' : 'drawable/ic_favorite_border',
      label: isFavorite ? 'Unlike' : 'Like',
      name: 'toggleFavorite',
    );

    final controls = [
      hauntedPrevious,
      if (isPlaying) hauntedPause else hauntedPlay,
      hauntedNext,
      favoriteControl,
    ];

    playbackState.add(
      PlaybackState(
        controls: controls,
        systemActions: {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.play,
          MediaAction.pause,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
          MediaAction.stop,
          MediaAction.setShuffleMode,
          MediaAction.setRepeatMode,
          MediaAction.custom,
        },
        androidCompactActionIndices: const [0, 1, 2, 3],
        processingState: audioProcessingState,
        playing: isPlaying,
        updatePosition: position,
        bufferedPosition: bufferedPosition,
        speed: isPlaying ? speed : 0.0,
        shuffleMode: isShuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
        repeatMode: repeatMode,
        updateTime: DateTime.now(),
      ),
    );
  }

  /// Updates the current media item displayed on the notification, quick settings, and lock screen.
  void updateCurrentMediaItem({
    required String id,
    required String title,
    required String artist,
    required String album,
    required Duration duration,
    String? artworkPath,
    Uint8List? artworkBytes,
  }) {
    Uri? artUri;
    String? resolvedPath = artworkPath;

    // 1. Verify if provided path actually exists or can be recovered across sandbox shifts
    if (resolvedPath != null && resolvedPath.isNotEmpty) {
      try {
        final artFile = ArtworkCacheService.recoverArtworkFile(resolvedPath);
        if (artFile != null && artFile.existsSync() && artFile.lengthSync() > 0) {
          resolvedPath = artFile.path;
        } else {
          resolvedPath = null;
        }
      } catch (_) {
        resolvedPath = null;
      }
    }

    // 2. Resolve via ArtworkCacheService lookup by artist and album
    resolvedPath ??= ArtworkCacheService.resolveArtworkPath(
      artist: artist,
      album: album,
    );

    // 3. If artwork bytes exist but file not yet on disk, save atomically
    if (resolvedPath == null && artworkBytes != null && artworkBytes.isNotEmpty) {
      resolvedPath = ArtworkCacheService.saveArtworkBytesSync(
        artworkBytes,
        artist: artist,
        album: album,
      );
    }

    // 4. Fallback to pre-cached default SONIQO album art file
    resolvedPath ??= ArtworkCacheService.getDefaultArtworkPathSync();

    if (resolvedPath != null && resolvedPath.isNotEmpty) {
      try {
        final artFile = File(resolvedPath);
        if (artFile.existsSync() && artFile.lengthSync() > 0) {
          artUri = artFile.uri;
        }
      } catch (e) {
        debugPrint('[SoniqoAudioHandler] Artwork URI resolution notice: $e');
        artUri = null;
      }
    }

    final item = MediaItem(
      id: id,
      title: title.trim().isNotEmpty ? title : 'Unknown Title',
      artist: artist.trim().isNotEmpty ? artist : 'Unknown Artist',
      album: album.trim().isNotEmpty ? album : 'Unknown Album',
      duration: duration > Duration.zero ? duration : null,
      artUri: artUri,
      displayTitle: title.trim().isNotEmpty ? title : 'Unknown Title',
      displaySubtitle: artist.trim().isNotEmpty ? artist : 'Unknown Artist',
      displayDescription: album.trim().isNotEmpty ? album : 'Unknown Album',
    );

    mediaItem.add(item);
  }

  @override
  Future<void> play({String caller = 'notification'}) async {
    playbackState.add(
      playbackState.value.copyWith(
        playing: true,
        controls: [
          MediaControl.skipToPrevious,
          MediaControl.pause,
          MediaControl.skipToNext,
          ...playbackState.value.controls.where((c) => c.action == MediaAction.custom),
        ],
        speed: 1.0,
      ),
    );
    if (onPlay != null) {
      await onPlay!(caller: caller);
    }
  }

  @override
  Future<void> pause({String caller = 'notification'}) async {
    playbackState.add(
      playbackState.value.copyWith(
        playing: false,
        controls: [
          MediaControl.skipToPrevious,
          MediaControl.play,
          MediaControl.skipToNext,
          ...playbackState.value.controls.where((c) => c.action == MediaAction.custom),
        ],
        speed: 0.0,
      ),
    );
    if (onPause != null) {
      await onPause!(caller: caller);
    }
  }

  @override
  Future<dynamic> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == 'toggleFavorite') {
      if (onToggleFavorite != null) {
        await onToggleFavorite!();
      }
      return true;
    }
    return super.customAction(name, extras);
  }

  @override
  Future<void> stop({String caller = 'notification'}) async {
    if (onStop != null) {
      await onStop!(caller: caller);
    }
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.idle,
        playing: false,
      ),
    );
  }

  @override
  Future<void> seek(Duration position, {String caller = 'notification'}) async {
    if (onSeek != null) {
      await onSeek!(position, caller: caller);
    }
  }

  @override
  Future<void> skipToNext({String caller = 'notification'}) async {
    if (onSkipToNext != null) {
      await onSkipToNext!(caller: caller);
    }
  }

  @override
  Future<void> skipToPrevious({String caller = 'notification'}) async {
    if (onSkipToPrevious != null) {
      await onSkipToPrevious!(caller: caller);
    }
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode, {String caller = 'notification'}) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    if (onSetShuffle != null) {
      await onSetShuffle!(enabled, caller: caller);
    }
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode, {String caller = 'notification'}) async {
    if (onSetRepeatMode != null) {
      await onSetRepeatMode!(repeatMode, caller: caller);
    }
  }

  @override
  Future<void> onTaskRemoved() async {
    String onRecents = 'pauseAndRemember';
    try {
      final val = await LocalDatabaseService.instance.getSetting('on_recents_cleared');
      if (val != null && val.isNotEmpty) {
        onRecents = val;
      }
    } catch (_) {}

    final keepPlaying = onRecents == 'keepPlaying';

    if (onTaskRemovedCallback != null) {
      await onTaskRemovedCallback!(keepPlaying: keepPlaying);
    }

    if (!keepPlaying) {
      await pause(caller: 'task_removed');
      await stop(caller: 'task_removed');
    }

    await super.onTaskRemoved();
  }

  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    switch (button) {
      case MediaButton.media:
        if (playbackState.value.playing) {
          await pause(caller: 'headset');
        } else {
          await play(caller: 'headset');
        }
        break;
      case MediaButton.next:
        await skipToNext(caller: 'headset');
        break;
      case MediaButton.previous:
        await skipToPrevious(caller: 'headset');
        break;
    }
  }
}

