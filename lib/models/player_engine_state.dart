/// Explicit player state machine modeling the complete lifecycle of audio playback.
enum PlayerEngineState {
  idle,
  loading,
  readyPaused,
  playing,
  buffering,
  completed,
  error;

  bool get isPlaying => this == PlayerEngineState.playing;
  bool get isPaused => this == PlayerEngineState.readyPaused;
  bool get isLoading => this == PlayerEngineState.loading;
  bool get isBuffering => this == PlayerEngineState.buffering;
  bool get isWorking => this == PlayerEngineState.loading || this == PlayerEngineState.buffering;
  bool get isIdle => this == PlayerEngineState.idle;
  bool get isError => this == PlayerEngineState.error;
  bool get isCompleted => this == PlayerEngineState.completed;
}

/// Immutable snapshot of the single source of truth for playback.
class PlaybackSnapshot {
  final PlayerEngineState state;
  final String? currentTrackId;
  final String? currentTrackTitle;
  final String? currentArtist;
  final String? currentAlbum;
  final String? artworkPath;
  final int queueIndex;
  final int queueLength;
  final Duration position;
  final Duration duration;
  final bool isShuffle;
  final String repeatMode;
  final double speed;
  final String? errorMessage;
  final DateTime updatedAt;

  const PlaybackSnapshot({
    required this.state,
    this.currentTrackId,
    this.currentTrackTitle,
    this.currentArtist,
    this.currentAlbum,
    this.artworkPath,
    required this.queueIndex,
    required this.queueLength,
    required this.position,
    required this.duration,
    required this.isShuffle,
    required this.repeatMode,
    required this.speed,
    this.errorMessage,
    required this.updatedAt,
  });

  factory PlaybackSnapshot.initial() => PlaybackSnapshot(
        state: PlayerEngineState.idle,
        queueIndex: -1,
        queueLength: 0,
        position: Duration.zero,
        duration: Duration.zero,
        isShuffle: false,
        repeatMode: 'off',
        speed: 1.0,
        updatedAt: DateTime.now(),
      );

  PlaybackSnapshot copyWith({
    PlayerEngineState? state,
    String? currentTrackId,
    String? currentTrackTitle,
    String? currentArtist,
    String? currentAlbum,
    String? artworkPath,
    int? queueIndex,
    int? queueLength,
    Duration? position,
    Duration? duration,
    bool? isShuffle,
    String? repeatMode,
    double? speed,
    String? errorMessage,
    DateTime? updatedAt,
  }) {
    return PlaybackSnapshot(
      state: state ?? this.state,
      currentTrackId: currentTrackId ?? this.currentTrackId,
      currentTrackTitle: currentTrackTitle ?? this.currentTrackTitle,
      currentArtist: currentArtist ?? this.currentArtist,
      currentAlbum: currentAlbum ?? this.currentAlbum,
      artworkPath: artworkPath ?? this.artworkPath,
      queueIndex: queueIndex ?? this.queueIndex,
      queueLength: queueLength ?? this.queueLength,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isShuffle: isShuffle ?? this.isShuffle,
      repeatMode: repeatMode ?? this.repeatMode,
      speed: speed ?? this.speed,
      errorMessage: errorMessage ?? this.errorMessage,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

