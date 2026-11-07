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

  // External action handlers wired to AudioPlayerService
  Future<void> Function()? onPlay;
  Future<void> Function()? onPause;
  Future<void> Function()? onStop;
  Future<void> Function(Duration position)? onSeek;
  Future<void> Function()? onSkipToNext;
  Future<void> Function()? onSkipToPrevious;
  Future<void> Function(bool enabled)? onSetShuffle;
  Future<void> Function(AudioServiceRepeatMode mode)? onSetRepeatMode;
  Future<void> Function({required bool keepPlaying})? onTaskRemovedCallback;

  SoniqoAudioHandler() {
    instance = this;
    _initDefaultState();
  }

  void _initDefaultState() {
    playbackState.add(
      PlaybackState(
        controls: const [
          MediaControl.skipToPrevious,
          MediaControl.play,
          MediaControl.skipToNext,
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
    AudioServiceRepeatMode repeatMode = AudioServiceRepeatMode.none,
  }) {
    final audioProcessingState = switch (processingState) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };

    final controls = [
      MediaControl.skipToPrevious,
      if (isPlaying) MediaControl.pause else MediaControl.play,
      MediaControl.skipToNext,
    ];

    playbackState.add(
      PlaybackState(
        controls: controls,
        systemActions: {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          if (isPlaying) MediaAction.pause else MediaAction.play,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
          MediaAction.stop,
          MediaAction.setShuffleMode,
          MediaAction.setRepeatMode,
        },
        androidCompactActionIndices: const [0, 1, 2],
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

    // 1. Verify if provided path actually exists and is non-empty
    if (resolvedPath != null && resolvedPath.isNotEmpty) {
      try {
        final artFile = File(resolvedPath);
        if (!artFile.existsSync() || artFile.lengthSync() == 0) {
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
  Future<void> play() async {
    if (onPlay != null) {
      await onPlay!();
    }
  }

  @override
  Future<void> pause() async {
    if (onPause != null) {
      await onPause!();
    }
  }

  @override
  Future<void> stop() async {
    if (onStop != null) {
      await onStop!();
    }
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.idle,
        playing: false,
      ),
    );
  }

  @override
  Future<void> seek(Duration position) async {
    if (onSeek != null) {
      await onSeek!(position);
    }
  }

  @override
  Future<void> skipToNext() async {
    if (onSkipToNext != null) {
      await onSkipToNext!();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (onSkipToPrevious != null) {
      await onSkipToPrevious!();
    }
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    if (onSetShuffle != null) {
      await onSetShuffle!(enabled);
    }
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    if (onSetRepeatMode != null) {
      await onSetRepeatMode!(repeatMode);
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
      await pause();
      await stop();
    }

    await super.onTaskRemoved();
  }

  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    switch (button) {
      case MediaButton.media:
        if (playbackState.value.playing) {
          await pause();
        } else {
          await play();
        }
        break;
      case MediaButton.next:
        await skipToNext();
        break;
      case MediaButton.previous:
        await skipToPrevious();
        break;
    }
  }
}

