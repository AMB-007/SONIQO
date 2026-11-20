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

  group('Part 2: Performance, Frame Throttling & Adaptive Quality Tests', () {
    test('Position updates update positionNotifier while coarse notifications are throttled', () async {
      final db = LocalDatabaseService.instance;
      final audioService = AudioPlayerService();

      final controller = MusicPlayerController(
        audioService: audioService,
        localDb: db,
      );

      int notifyCount = 0;
      controller.addListener(() {
        notifyCount++;
      });

      // Rapidly fire 30 position ticks (simulating 60fps micro-updates)
      for (int i = 1; i <= 30; i++) {
        audioService.onPositionChanged?.call(Duration(milliseconds: i * 16));
      }

      // positionNotifier must immediately hold the latest position
      expect(controller.positionNotifier.value, equals(const Duration(milliseconds: 30 * 16)));

      // coarse controller notifyCount must be throttled and NOT fire 30 times
      expect(notifyCount, lessThan(10));

      controller.dispose();
    });

    test('EffectsQuality setting switches between Auto, High, and Lite and persists', () async {
      final db = LocalDatabaseService.instance;
      final controller = MusicPlayerController(localDb: db);

      expect(controller.effectsQuality, equals(EffectsQuality.auto));
      expect(controller.isEffectiveLiteQuality, isFalse);

      await controller.setEffectsQuality(EffectsQuality.lite);
      expect(controller.effectsQuality, equals(EffectsQuality.lite));
      expect(controller.isEffectiveLiteQuality, isTrue);

      final persistedVal = await db.getSetting('effects_quality');
      expect(persistedVal, equals('lite'));

      await controller.setEffectsQuality(EffectsQuality.high);
      expect(controller.effectsQuality, equals(EffectsQuality.high));
      expect(controller.isEffectiveLiteQuality, isFalse);

      controller.dispose();
    });

    test('Performance Overlay developer toggle updates notifier and persists', () async {
      final db = LocalDatabaseService.instance;
      final controller = MusicPlayerController(localDb: db);

      expect(controller.showPerformanceOverlay, isFalse);
      expect(controller.performanceOverlayNotifier.value, isFalse);

      controller.setShowPerformanceOverlay(true);
      expect(controller.showPerformanceOverlay, isTrue);
      expect(controller.performanceOverlayNotifier.value, isTrue);

      final persisted = await db.getSetting('dev_performance_overlay');
      expect(persisted, equals('true'));

      controller.dispose();
    });

    test('SQLite indexes exist on songs table and accelerate queries', () async {
      final db = LocalDatabaseService.instance;
      final database = await db.database;

      final indexes = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' AND tbl_name = 'songs';",
      );

      final indexNames = indexes.map((row) => row['name'] as String).toSet();

      expect(indexNames, contains('idx_songs_title'));
      expect(indexNames, contains('idx_songs_artist'));
      expect(indexNames, contains('idx_songs_album'));
      expect(indexNames, contains('idx_songs_date_added'));
      expect(indexNames, contains('idx_songs_norm_path'));
    });

    test('Library query with 1,000 indexed songs returns in under 150ms on shared test runner', () async {
      final db = LocalDatabaseService.instance;
      await db.clearSongs();

      final List<Song> bigLibrary = List.generate(
        1000,
        (i) => Song(
          id: 'perf_song_$i',
          title: 'Song Title $i',
          artist: 'Artist ${i % 20}',
          album: 'Album ${i % 10}',
          trackNumber: i + 1,
          duration: const Duration(seconds: 210),
          isDemo: true,
        ),
      );

      await db.insertSongsBatch(bigLibrary);

      final stopwatch = Stopwatch()..start();
      final songs = await db.getAllSongs();
      stopwatch.stop();

      expect(songs.length, equals(1000));
      expect(stopwatch.elapsedMilliseconds, lessThan(150)); // Sub-150ms for 1,000 items

      await db.clearSongs();
    });
  });
}
