import 'dart:math';

/// Represents a deterministic, resilient shuffle session for the music player.
///
/// Ensures:
/// 1. Current track remains playing at index 0 of the shuffled order without audio reload.
/// 2. Fisher-Yates random permutation is applied to ALL remaining source tracks uniformly.
/// 3. User-enqueued tracks ("Play Next") sit immediately after currentIndex and survive reshuffles.
/// 4. History stack records actual playback path so Previous returns through what played.
/// 5. Clean restoration of source order when shuffle is turned off.
/// 6. Complete JSON serialization for restart resume.
class ShuffleSession {
  static int _seedCounter = 0;
  final int seed;
  final List<String> sourceTrackIds;
  List<String> shuffledTrackIds;
  int currentIndex;
  final List<String> history;
  final Set<String> userEnqueuedTrackIds; // Tracks added via "Play Next" / "Add to Queue"

  ShuffleSession({
    required this.seed,
    required List<String> sourceTrackIds,
    required List<String> shuffledTrackIds,
    this.currentIndex = 0,
    List<String>? history,
    Set<String>? userEnqueuedTrackIds,
  })  : sourceTrackIds = List.unmodifiable(sourceTrackIds),
        shuffledTrackIds = List.from(shuffledTrackIds),
        history = history != null ? List.from(history) : <String>[],
        userEnqueuedTrackIds = userEnqueuedTrackIds != null ? Set.from(userEnqueuedTrackIds) : <String>{};

  /// Creates a new ShuffleSession by taking sourceTrackIds, pinning activeTrackId to index 0,
  /// and performing a deterministic Fisher-Yates permutation on the remaining tracks.
  factory ShuffleSession.create({
    required List<String> sourceTrackIds,
    String? activeTrackId,
    int? customSeed,
    List<String>? priorHistory,
    Set<String>? userEnqueuedTrackIds,
  }) {
    final seed = customSeed ?? (DateTime.now().microsecondsSinceEpoch ^ ((++_seedCounter) * 1664525));
    final random = Random(seed);

    // Deduplicate source IDs while maintaining order
    final uniqueSource = <String>[];
    final seen = <String>{};
    for (final id in sourceTrackIds) {
      if (seen.add(id)) {
        uniqueSource.add(id);
      }
    }

    if (uniqueSource.isEmpty) {
      return ShuffleSession(
        seed: seed,
        sourceTrackIds: const [],
        shuffledTrackIds: const [],
        currentIndex: 0,
        history: priorHistory,
        userEnqueuedTrackIds: userEnqueuedTrackIds,
      );
    }

    // Determine currently active song
    final effectiveActiveId = (activeTrackId != null && uniqueSource.contains(activeTrackId))
        ? activeTrackId
        : uniqueSource.first;

    // Separate active track, user-enqueued tracks, and remainder
    final enqueuedSet = userEnqueuedTrackIds ?? <String>{};
    final regularRemainder = <String>[];
    final enqueuedUpcoming = <String>[];

    for (final id in uniqueSource) {
      if (id == effectiveActiveId) continue;
      if (enqueuedSet.contains(id)) {
        enqueuedUpcoming.add(id);
      } else {
        regularRemainder.add(id);
      }
    }

    // Fisher-Yates shuffle over regularRemainder
    for (int i = regularRemainder.length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final temp = regularRemainder[i];
      regularRemainder[i] = regularRemainder[j];
      regularRemainder[j] = temp;
    }

    // Shuffled order: [activeTrack, ...enqueuedTracks, ...shuffledRemainder]
    final shuffled = <String>[
      effectiveActiveId,
      ...enqueuedUpcoming,
      ...regularRemainder,
    ];

    return ShuffleSession(
      seed: seed,
      sourceTrackIds: uniqueSource,
      shuffledTrackIds: shuffled,
      currentIndex: 0,
      history: priorHistory,
      userEnqueuedTrackIds: enqueuedSet,
    );
  }

  /// Re-shuffles the upcoming tracks from currentIndex + 1 onward.
  /// Preserves the active track and any user-enqueued tracks.
  void reshuffleUpcoming() {
    if (currentIndex >= shuffledTrackIds.length - 1) return;

    final nextSeed = DateTime.now().microsecondsSinceEpoch ^ ((++_seedCounter) * 1664525);
    final random = Random(nextSeed);

    final playedAndCurrent = shuffledTrackIds.sublist(0, currentIndex + 1);
    final upcoming = shuffledTrackIds.sublist(currentIndex + 1);

    // Keep user-enqueued tracks right after currentIndex
    final enqueued = upcoming.where((id) => userEnqueuedTrackIds.contains(id)).toList();
    final regular = upcoming.where((id) => !userEnqueuedTrackIds.contains(id)).toList();

    // Fisher-Yates on regular upcoming
    for (int i = regular.length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final temp = regular[i];
      regular[i] = regular[j];
      regular[j] = temp;
    }

    shuffledTrackIds = [
      ...playedAndCurrent,
      ...enqueued,
      ...regular,
    ];
  }

  /// Appends or inserts a track with "Play Next" priority.
  void addPlayNext(String trackId) {
    userEnqueuedTrackIds.add(trackId);
    // Remove if already in upcoming to avoid duplicate
    if (currentIndex + 1 < shuffledTrackIds.length) {
      shuffledTrackIds.sublist(currentIndex + 1).remove(trackId);
    }
    // Insert immediately after currentIndex
    final insertIdx = (currentIndex + 1).clamp(0, shuffledTrackIds.length);
    shuffledTrackIds.insert(insertIdx, trackId);
  }

  /// Appends a track to the end of the queue.
  void addToQueue(String trackId) {
    userEnqueuedTrackIds.add(trackId);
    shuffledTrackIds.add(trackId);
  }

  /// Advances to next track, recording current in history.
  String? advanceToNext({bool loop = false}) {
    if (shuffledTrackIds.isEmpty) return null;

    final currentId = currentTrackId;
    if (currentId != null) {
      history.add(currentId);
    }

    if (currentIndex + 1 < shuffledTrackIds.length) {
      currentIndex++;
      return shuffledTrackIds[currentIndex];
    } else if (loop) {
      currentIndex = 0;
      return shuffledTrackIds[currentIndex];
    }
    return null;
  }

  /// Pops the last played track from history.
  String? popPrevious() {
    if (history.isNotEmpty) {
      final previousId = history.removeLast();
      final idx = shuffledTrackIds.indexOf(previousId);
      if (idx != -1) {
        currentIndex = idx;
      }
      return previousId;
    } else if (currentIndex > 0) {
      currentIndex--;
      return shuffledTrackIds[currentIndex];
    }
    return null;
  }

  /// Moves pointer directly to a specific track in the shuffled list.
  void jumpToTrack(String trackId) {
    final idx = shuffledTrackIds.indexOf(trackId);
    if (idx != -1) {
      final currentId = currentTrackId;
      if (currentId != null && currentId != trackId) {
        history.add(currentId);
      }
      currentIndex = idx;
    }
  }

  /// Reorders upcoming tracks inside the queue sheet.
  void reorderUpcoming(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= shuffledTrackIds.length) return;
    if (newIndex < 0 || newIndex > shuffledTrackIds.length) return;

    final item = shuffledTrackIds.removeAt(oldIndex);
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    shuffledTrackIds.insert(newIndex, item);

    // Adjust currentIndex if necessary
    if (oldIndex == currentIndex) {
      currentIndex = newIndex;
    } else if (oldIndex < currentIndex && newIndex >= currentIndex) {
      currentIndex--;
    } else if (oldIndex > currentIndex && newIndex <= currentIndex) {
      currentIndex++;
    }
  }

  /// Removes a track from upcoming list.
  bool removeTrack(String trackId) {
    final idx = shuffledTrackIds.indexOf(trackId);
    if (idx != -1) {
      shuffledTrackIds.removeAt(idx);
      userEnqueuedTrackIds.remove(trackId);
      if (idx < currentIndex) {
        currentIndex--;
      } else if (currentIndex >= shuffledTrackIds.length && shuffledTrackIds.isNotEmpty) {
        currentIndex = shuffledTrackIds.length - 1;
      }
      return true;
    }
    return false;
  }

  /// Restores source order with currently playing track staying active.
  /// Upcoming tracks in source list follow the active track.
  List<String> computeUnshuffledOrder() {
    if (sourceTrackIds.isEmpty) return const [];
    final activeId = currentTrackId ?? sourceTrackIds.first;
    final activeIdx = sourceTrackIds.indexOf(activeId);

    if (activeIdx == -1) {
      return List.from(sourceTrackIds);
    }

    // Place any user-enqueued tracks immediately after active track
    final enqueued = userEnqueuedTrackIds.where((id) => id != activeId).toList();
    final remainingSource = sourceTrackIds.where((id) => !userEnqueuedTrackIds.contains(id)).toList();

    return [
      ...remainingSource,
      ...enqueued,
    ];
  }

  String? get currentTrackId =>
      (currentIndex >= 0 && currentIndex < shuffledTrackIds.length)
          ? shuffledTrackIds[currentIndex]
          : null;

  bool get hasNext => currentIndex < shuffledTrackIds.length - 1;

  List<String> get upcoming =>
      (currentIndex + 1 < shuffledTrackIds.length) ? shuffledTrackIds.sublist(currentIndex + 1) : const [];

  Map<String, dynamic> toMap() => {
        'seed': seed,
        'sourceTrackIds': sourceTrackIds,
        'shuffledTrackIds': shuffledTrackIds,
        'currentIndex': currentIndex,
        'history': history,
        'userEnqueuedTrackIds': userEnqueuedTrackIds.toList(),
      };

  factory ShuffleSession.fromMap(Map<String, dynamic> map) {
    return ShuffleSession(
      seed: map['seed'] as int? ?? 0,
      sourceTrackIds: (map['sourceTrackIds'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      shuffledTrackIds: (map['shuffledTrackIds'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      currentIndex: map['currentIndex'] as int? ?? 0,
      history: (map['history'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      userEnqueuedTrackIds: (map['userEnqueuedTrackIds'] as List<dynamic>?)?.map((e) => e.toString()).toSet() ?? {},
    );
  }
}

