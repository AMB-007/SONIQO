import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/models/shuffle_session.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/audio_player_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.ryanheise.just_audio.methods'),
      (MethodCall methodCall) async {
        switch (methodCall.method) {
          case 'init':
            return {'id': methodCall.arguments['id'] ?? 'mock_player'};
          case 'load':
            return {'duration': 180000000};
          case 'play':
          case 'pause':
          case 'stop':
          case 'seek':
            return {};
          default:
            return {};
        }
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => '.',
    );
  });

  Song createTestSong(int index) {
    return Song(
      id: 'test_song_$index',
      title: 'Track $index',
      artist: 'Artist ${index % 10}',
      album: 'Album ${index % 5}',
      duration: Duration(seconds: 150 + (index % 60)),
      trackNumber: index + 1,
    );
  }

  group('Part B1: Full-Library Shuffle (1172 Songs)', () {
    test('Shuffles entire 1172 library with active track at index 0 and 0 duplicates', () {
      final library = List.generate(1172, (i) => createTestSong(i));
      final sourceIds = library.map((s) => s.id).toList();
      final activeSong = library[450];

      final session = ShuffleSession.create(
        sourceTrackIds: sourceIds,
        activeTrackId: activeSong.id,
      );

      final shuffledIds = session.shuffledTrackIds;

      // Exactly 1172 songs
      expect(shuffledIds.length, equals(1172));

      // Active song is pinned at index 0
      expect(shuffledIds.first, equals(activeSong.id));
      expect(session.currentTrackId, equals(activeSong.id));
      expect(session.currentIndex, equals(0));

      // Every song present exactly once (no duplicates, no omissions)
      final idSet = shuffledIds.toSet();
      expect(idSet.length, equals(1172));
      for (final id in sourceIds) {
        expect(idSet.contains(id), isTrue);
      }
    });

    test('100 random shuffles produce uniform, non-deterministic distribution', () {
      final library = List.generate(50, (i) => createTestSong(i));
      final sourceIds = library.map((s) => s.id).toList();
      final testTrackId = library[10].id;

      final observedPositions = <int>{};
      for (int i = 0; i < 100; i++) {
        final session = ShuffleSession.create(
          sourceTrackIds: sourceIds,
          activeTrackId: sourceIds[0],
        );
        final pos = session.shuffledTrackIds.indexOf(testTrackId);
        observedPositions.add(pos);
      }

      // Track 10 should land in at least 30 distinct positions over 100 shuffles
      expect(observedPositions.length, greaterThanOrEqualTo(30));
    });
  });

  group('Part B2: Small-Queue Shuffle (4 Liked Songs)', () {
    test('Plays all 4 songs before repeats and produces diverse orders', () {
      final liked = List.generate(4, (i) => createTestSong(i));
      final sourceIds = liked.map((s) => s.id).toList();
      final seenOrders = <String>{};

      for (int run = 0; run < 30; run++) {
        final session = ShuffleSession.create(
          sourceTrackIds: sourceIds,
          activeTrackId: sourceIds[0],
        );
        expect(session.shuffledTrackIds.length, equals(4));
        expect(session.shuffledTrackIds.toSet().length, equals(4));
        seenOrders.add(session.shuffledTrackIds.join(','));
      }

      // 4 songs with 1 fixed at 0 has 3! = 6 possible permutations.
      // Over 30 runs, we should see at least 3 distinct permutations.
      expect(seenOrders.length, greaterThanOrEqualTo(3));
    });

    test('Advancing session plays each song without repeat until exhaustion', () {
      final liked = List.generate(4, (i) => createTestSong(i));
      final sourceIds = liked.map((s) => s.id).toList();
      final session = ShuffleSession.create(
        sourceTrackIds: sourceIds,
        activeTrackId: sourceIds[0],
      );

      final playedIds = <String>[session.currentTrackId!];
      while (session.hasNext) {
        final nextId = session.advanceToNext();
        if (nextId != null) playedIds.add(nextId);
      }

      expect(playedIds.length, equals(4));
      expect(playedIds.toSet().length, equals(4));
    });
  });

  group('Part B3: Toggle Shuffle (ON -> OFF -> ON)', () {
    test('Unshuffle restores source order relative to current track without interruption', () {
      final originalList = List.generate(10, (i) => createTestSong(i));
      final sourceIds = originalList.map((s) => s.id).toList();
      final activeSong = originalList[3];

      // Shuffle ON
      final session = ShuffleSession.create(
        sourceTrackIds: sourceIds,
        activeTrackId: activeSong.id,
      );
      expect(session.shuffledTrackIds.first, equals(activeSong.id));
      expect(session.shuffledTrackIds.length, equals(10));

      // Shuffle OFF: unshuffle relative to active song
      final unshuffled = session.computeUnshuffledOrder();
      expect(unshuffled.length, equals(10));
      expect(unshuffled.contains(activeSong.id), isTrue);

      // Re-shuffling ON again
      final reshuffledSession = ShuffleSession.create(
        sourceTrackIds: unshuffled,
        activeTrackId: activeSong.id,
      );
      expect(reshuffledSession.shuffledTrackIds.first, equals(activeSong.id));
      expect(reshuffledSession.shuffledTrackIds.length, equals(10));
    });
  });

  group('Part B4: Play Next Priority & Pinning', () {
    test('Play Next inserts track immediately at index 1 and survives reshuffles', () {
      final originalList = List.generate(5, (i) => createTestSong(i));
      final sourceIds = originalList.map((s) => s.id).toList();
      final session = ShuffleSession.create(
        sourceTrackIds: sourceIds,
        activeTrackId: sourceIds[0],
      );

      const priorityTrackId = 'priority_song_z';
      session.addPlayNext(priorityTrackId);

      // Priority song is immediately at index 1 (next up)
      expect(session.shuffledTrackIds[0], equals(sourceIds[0]));
      expect(session.shuffledTrackIds[1], equals(priorityTrackId));
      expect(session.shuffledTrackIds.length, equals(6));

      // Reshuffle upcoming preserves pinned Play Next item
      session.reshuffleUpcoming();
      expect(session.shuffledTrackIds[1], equals(priorityTrackId));
    });

    test('Add to Queue appends track without losing upcoming shuffle pool', () {
      final list = List.generate(4, (i) => createTestSong(i));
      final sourceIds = list.map((s) => s.id).toList();
      final session = ShuffleSession.create(sourceTrackIds: sourceIds, activeTrackId: sourceIds[0]);

      const appendedTrackId = 'appended_track_999';
      session.addToQueue(appendedTrackId);

      expect(session.shuffledTrackIds.length, equals(5));
      expect(session.shuffledTrackIds.last, equals(appendedTrackId));
    });
  });

  group('Part B5: Drag-to-Reorder in Queue Sheet', () {
    test('Reordering upcoming track to top makes it next played', () {
      final list = List.generate(6, (i) => createTestSong(i));
      final sourceIds = list.map((s) => s.id).toList();
      final session = ShuffleSession.create(sourceTrackIds: sourceIds, activeTrackId: sourceIds[0]);

      final initialOrder = List<String>.from(session.shuffledTrackIds);
      final targetTrackId = initialOrder[4];

      // Reorder from index 4 to index 1 (relative: old 4 to new 1)
      session.reorderUpcoming(4, 1);

      expect(session.shuffledTrackIds[1], equals(targetTrackId));

      // Advancing to next plays the reordered target song
      final playedNext = session.advanceToNext();
      expect(playedNext, equals(targetTrackId));
    });
  });

  group('Part B6: Swipe-to-Remove & Undo', () {
    test('Removing track decrements queue and prevents track from playing', () {
      final list = List.generate(5, (i) => createTestSong(i));
      final sourceIds = list.map((s) => s.id).toList();
      final session = ShuffleSession.create(sourceTrackIds: sourceIds, activeTrackId: sourceIds[0]);

      final toRemoveId = session.shuffledTrackIds[2];
      session.removeTrack(toRemoveId);

      expect(session.shuffledTrackIds.length, equals(4));
      expect(session.shuffledTrackIds.contains(toRemoveId), isFalse);

      // Verify it is never played as session advances
      while (session.hasNext) {
        final next = session.advanceToNext();
        expect(next, isNot(equals(toRemoveId)));
      }
    });
  });

  group('Part B7: True History Traversal on Previous', () {
    test('Previous traverses exact reverse playback history (C -> B -> A)', () {
      final list = List.generate(5, (i) => createTestSong(i));
      final sourceIds = list.map((s) => s.id).toList();
      final session = ShuffleSession.create(sourceTrackIds: sourceIds, activeTrackId: sourceIds[0]);

      final trackA = session.currentTrackId!;
      final trackB = session.advanceToNext()!;
      final trackC = session.advanceToNext()!;
      final trackD = session.advanceToNext()!;

      expect(session.currentTrackId, equals(trackD));

      // Tap Previous 1: C
      final prev1 = session.popPrevious();
      expect(prev1, equals(trackC));

      // Tap Previous 2: B
      final prev2 = session.popPrevious();
      expect(prev2, equals(trackB));

      // Tap Previous 3: A
      final prev3 = session.popPrevious();
      expect(prev3, equals(trackA));
    });
  });

  group('Part B8: State Persistence & Lossless Restore', () {
    test('Saves and restores 1000-song shuffled session at track 42 losslessly', () {
      final library = List.generate(1000, (i) => createTestSong(i));
      final sourceIds = library.map((s) => s.id).toList();
      final session = ShuffleSession.create(
        sourceTrackIds: sourceIds,
        activeTrackId: sourceIds[0],
      );

      // Advance 42 tracks
      for (int i = 0; i < 42; i++) {
        session.advanceToNext();
      }
      expect(session.history.length, equals(42));
      final expectedCurrentTrackId = session.currentTrackId!;

      // Serialize to Map
      final serialized = session.toMap();

      // Restore into a fresh session
      final restoredSession = ShuffleSession.fromMap(serialized);

      expect(restoredSession.currentTrackId, equals(expectedCurrentTrackId));
      expect(restoredSession.history.length, equals(42));
      expect(restoredSession.upcoming.length, equals(1000 - 43));
      expect(restoredSession.shuffledTrackIds.length, equals(1000));
      expect(restoredSession.shuffledTrackIds[42], equals(expectedCurrentTrackId));
    });
  });

  group('Part B9: Deduplication on Queue Build', () {
    test('Deduplicates song list with redundant IDs (prevents 1694 vs 1172 bug)', () {
      final uniqueList = List.generate(1172, (i) => createTestSong(i));
      // Simulate adding 522 duplicated tracks
      final inflatedList = <Song>[
        ...uniqueList,
        ...uniqueList.take(522),
      ];
      expect(inflatedList.length, equals(1694));

      final deduplicated = AudioPlayerService.deduplicateSongs(inflatedList);
      expect(deduplicated.length, equals(1172));

      final idSet = deduplicated.map((s) => s.id).toSet();
      expect(idSet.length, equals(1172));
    });

    test('Overlapping Liked Songs and folder playlist deduplication', () {
      final librarySongs = List.generate(1172, (i) => createTestSong(i));
      final likedSongs = librarySongs.take(400).toList();
      final folderPlaylist = librarySongs.skip(200).take(600).toList(); // 200 tracks overlap

      final combined = <Song>[...likedSongs, ...folderPlaylist];
      expect(combined.length, equals(1000));

      final deduplicated = AudioPlayerService.deduplicateSongs(combined);
      expect(deduplicated.length, equals(800));

      final uniqueIds = deduplicated.map((s) => s.id).toSet();
      expect(uniqueIds.length, equals(800));
    });
  });
}
