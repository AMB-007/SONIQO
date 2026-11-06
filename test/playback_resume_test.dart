import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/audio_player_service.dart';
import 'package:music_player/services/local_database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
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

  tearDown(() async {
    final db = LocalDatabaseService.instance;
    await db.clearPlaybackState();
    await db.clearSongs();
  });

  group('SONIQO Part 1 Playback State Persistence & Restoration Tests', () {
    test('SavedPlaybackState serialization roundtrip preserves all fields including queue order and sources', () {
      final now = DateTime.now();
      final original = SavedPlaybackState(
        queueTrackIds: ['track_1', 'track_2', 'track_3'],
        originalQueueTrackIds: ['track_3', 'track_2', 'track_1'],
        queueIndex: 1,
        currentTrackId: 'track_2',
        positionMs: 90000,
        durationMs: 240000,
        isShuffleEnabled: true,
        repeatMode: 'all',
        playbackSpeed: 1.25,
        sourceDescription: 'Playing from Favorites',
        sourceType: 'favorites',
        sourceId: 'fav_list',
        timestamp: now,
      );

      final map = original.toMap();
      final restored = SavedPlaybackState.fromMap(map);

      expect(restored.queueTrackIds, equals(['track_1', 'track_2', 'track_3']));
      expect(restored.originalQueueTrackIds, equals(['track_3', 'track_2', 'track_1']));
      expect(restored.queueIndex, equals(1));
      expect(restored.currentTrackId, equals('track_2'));
      expect(restored.positionMs, equals(90000));
      expect(restored.durationMs, equals(240000));
      expect(restored.isShuffleEnabled, isTrue);
      expect(restored.repeatMode, equals('all'));
      expect(restored.playbackSpeed, equals(1.25));
      expect(restored.sourceDescription, equals('Playing from Favorites'));
      expect(restored.sourceType, equals('favorites'));
      expect(restored.sourceId, equals('fav_list'));
      expect(restored.timestamp.millisecondsSinceEpoch, equals(now.millisecondsSinceEpoch));
    });

    test('LocalDatabaseService persists and retrieves playback state in SQLite', () async {
      final db = LocalDatabaseService.instance;
      final testState = SavedPlaybackState(
        queueTrackIds: ['demo_1', 'demo_2'],
        originalQueueTrackIds: ['demo_1', 'demo_2'],
        queueIndex: 0,
        currentTrackId: 'demo_1',
        positionMs: 75400,
        durationMs: 180000,
        isShuffleEnabled: false,
        repeatMode: 'off',
        playbackSpeed: 1.0,
        sourceDescription: 'Playing from Library',
        sourceType: 'library',
        timestamp: DateTime.now(),
      );

      await db.savePlaybackState(testState);
      final loaded = await db.loadPlaybackState();

      expect(loaded, isNotNull);
      expect(loaded!.currentTrackId, equals('demo_1'));
      expect(loaded.positionMs, equals(75400));
      expect(loaded.queueTrackIds, equals(['demo_1', 'demo_2']));
      expect(loaded.originalQueueTrackIds, equals(['demo_1', 'demo_2']));

      // Clear state test
      await db.clearPlaybackState();
      final cleared = await db.loadPlaybackState();
      expect(cleared, isNull);
    });

    test('Controller restores track #37 at 1:12 in paused state without advancing', () async {
      final db = LocalDatabaseService.instance;
      await db.setSetting('auto_resume', 'true');

      // Create 100 test songs
      final List<Song> allSongs = List.generate(
        100,
        (i) => Song(
          id: 'track_$i',
          title: 'Track $i',
          artist: 'Artist ${i % 5}',
          album: 'Album ${i % 3}',
          trackNumber: i + 1,
          duration: const Duration(seconds: 200),
          isDemo: true,
        ),
      );

      // Insert songs into local db
      await db.insertSongsBatch(allSongs);

      // Save playback state where track #37 is playing at 72000 ms (1:12)
      final stateToSave = SavedPlaybackState(
        queueTrackIds: allSongs.map<String>((s) => s.id).toList(),
        originalQueueTrackIds: allSongs.map<String>((s) => s.id).toList(),
        queueIndex: 37,
        currentTrackId: 'track_37',
        positionMs: 72000,
        durationMs: 200000,
        isShuffleEnabled: false,
        repeatMode: 'off',
        playbackSpeed: 1.0,
        sourceDescription: 'Playing from Library',
        timestamp: DateTime.now(),
      );
      await db.savePlaybackState(stateToSave);

      // Simulate app restart / controller initialization
      final controller = MusicPlayerController(
        audioService: AudioPlayerService(),
        localDb: db,
      );

      // Wait for local database and restore to finish
      for (int i = 0; i < 30; i++) {
        if (controller.currentSong != null) break;
        await Future.delayed(const Duration(milliseconds: 100));
      }

      expect(controller.currentSong, isNotNull);
      expect(controller.currentSong!.id, equals('track_37'));
      expect(controller.currentSong!.title, equals('Track 37'));
      expect(controller.currentPosition.inMilliseconds, equals(72000));
      expect(controller.isPlaying, isFalse);
      expect(controller.queue.length, equals(100));
      expect(controller.queueIndex, equals(37));
    });

    test('Controller restores shuffled queue order without re-shuffling', () async {
      final db = LocalDatabaseService.instance;
      await db.setSetting('auto_resume', 'true');

      final s1 = Song(id: 's_1', title: 'Song 1', artist: 'A', album: 'Alb', trackNumber: 1, duration: const Duration(seconds: 120), isDemo: true);
      final s2 = Song(id: 's_2', title: 'Song 2', artist: 'A', album: 'Alb', trackNumber: 2, duration: const Duration(seconds: 120), isDemo: true);
      final s3 = Song(id: 's_3', title: 'Song 3', artist: 'A', album: 'Alb', trackNumber: 3, duration: const Duration(seconds: 120), isDemo: true);
      final s4 = Song(id: 's_4', title: 'Song 4', artist: 'A', album: 'Alb', trackNumber: 4, duration: const Duration(seconds: 120), isDemo: true);

      await db.insertSongsBatch([s1, s2, s3, s4]);

      // Custom shuffle order: [s3, s1, s4, s2]
      final shuffledIds = ['s_3', 's_1', 's_4', 's_2'];
      final originalIds = ['s_1', 's_2', 's_3', 's_4'];

      final state = SavedPlaybackState(
        queueTrackIds: shuffledIds,
        originalQueueTrackIds: originalIds,
        queueIndex: 2, // s_4
        currentTrackId: 's_4',
        positionMs: 30000,
        durationMs: 120000,
        isShuffleEnabled: true,
        repeatMode: 'off',
        playbackSpeed: 1.0,
        sourceDescription: 'Shuffled Queue',
        timestamp: DateTime.now(),
      );
      await db.savePlaybackState(state);

      final controller = MusicPlayerController(
        audioService: AudioPlayerService(),
        localDb: db,
      );

      for (int i = 0; i < 30; i++) {
        if (controller.currentSong != null) break;
        await Future.delayed(const Duration(milliseconds: 100));
      }

      expect(controller.currentSong?.id, equals('s_4'));
      expect(controller.queue.map((s) => s.id).toList(), equals(shuffledIds));
      expect(controller.queueIndex, equals(2));
    });

    test('Deleted track falls back to next valid track in queue instead of library first', () async {
      final db = LocalDatabaseService.instance;
      await db.setSetting('auto_resume', 'true');

      final s1 = Song(id: 'valid_1', title: 'Valid 1', artist: 'A', album: 'Alb', trackNumber: 1, duration: const Duration(seconds: 120), isDemo: true);
      final s2 = Song(id: 'valid_2', title: 'Valid 2', artist: 'A', album: 'Alb', trackNumber: 2, duration: const Duration(seconds: 120), isDemo: true);

      // Note: deleted_track is NOT inserted in DB
      await db.insertSongsBatch([s1, s2]);

      final state = SavedPlaybackState(
        queueTrackIds: ['valid_1', 'deleted_track', 'valid_2'],
        originalQueueTrackIds: ['valid_1', 'deleted_track', 'valid_2'],
        queueIndex: 1,
        currentTrackId: 'deleted_track',
        positionMs: 40000,
        durationMs: 120000,
        isShuffleEnabled: false,
        repeatMode: 'off',
        playbackSpeed: 1.0,
        sourceDescription: 'Library',
        timestamp: DateTime.now(),
      );
      await db.savePlaybackState(state);

      final controller = MusicPlayerController(
        audioService: AudioPlayerService(),
        localDb: db,
      );

      for (int i = 0; i < 30; i++) {
        if (controller.currentSong != null) break;
        await Future.delayed(const Duration(milliseconds: 100));
      }

      // Should fall back to valid_2 (the next track in saved queue after deleted_track)
      expect(controller.currentSong?.id, equals('valid_2'));
      expect(controller.queue.map((s) => s.id).toList(), equals(['valid_1', 'valid_2']));
    });

    test('Cold start with empty library leaves currentSong null and queue empty', () async {
      final db = LocalDatabaseService.instance;
      await db.clearSongs();
      await db.clearPlaybackState();

      final controller = MusicPlayerController(
        audioService: AudioPlayerService(),
        localDb: db,
      );

      await Future.delayed(const Duration(milliseconds: 200));

      expect(controller.currentSong, isNull);
      expect(controller.queue, isEmpty);
      expect(controller.isPlaying, isFalse);
    });

    test('Remember Playback State off leaves queue unpopulated on launch', () async {
      final db = LocalDatabaseService.instance;
      await db.setSetting('auto_resume', 'false');

      final s1 = Song(id: 'song_a', title: 'Song A', artist: 'A', album: 'Alb', trackNumber: 1, duration: const Duration(seconds: 100), isDemo: true);
      await db.insertSongsBatch([s1]);

      final state = SavedPlaybackState(
        queueTrackIds: ['song_a'],
        queueIndex: 0,
        currentTrackId: 'song_a',
        positionMs: 20000,
        durationMs: 100000,
        isShuffleEnabled: false,
        repeatMode: 'off',
        playbackSpeed: 1.0,
        sourceDescription: 'Library',
        timestamp: DateTime.now(),
      );
      await db.savePlaybackState(state);

      final controller = MusicPlayerController(
        audioService: AudioPlayerService(),
        localDb: db,
      );

      await Future.delayed(const Duration(milliseconds: 200));

      expect(controller.currentSong, isNull);
      expect(controller.queue, isEmpty);
    });

    test('Soak test: 1,000 songs over 100 position stream events causes 0 unauthorized song changes', () async {
      final db = LocalDatabaseService.instance;
      final audioService = AudioPlayerService();

      final List<Song> bigLibrary = List.generate(
        1000,
        (i) => Song(
          id: 'soak_$i',
          title: 'Soak Track $i',
          artist: 'Artist',
          album: 'Album',
          trackNumber: i + 1,
          duration: const Duration(seconds: 240),
          isDemo: true,
        ),
      );

      final controller = MusicPlayerController(
        audioService: audioService,
        localDb: db,
        initialSongs: bigLibrary,
      );

      // Play track #500
      final target = bigLibrary[500];
      await controller.playSong(target);

      expect(controller.currentSong?.id, equals('soak_500'));
      int unexpectedChanges = 0;

      // Simulate 100 position changes without song change
      for (int sec = 1; sec <= 100; sec++) {
        audioService.onPositionChanged?.call(Duration(seconds: sec));
        if (controller.currentSong?.id != 'soak_500') {
          unexpectedChanges++;
        }
      }

      expect(unexpectedChanges, equals(0));
      expect(controller.currentSong?.id, equals('soak_500'));
    });
  });
}
