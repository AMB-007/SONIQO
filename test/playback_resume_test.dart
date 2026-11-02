import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/services/local_database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('SONIQO Phase 1 Playback State Persistence Tests', () {
    test('SavedPlaybackState serialization roundtrip preserves all fields', () {
      final now = DateTime.now();
      final original = SavedPlaybackState(
        queueTrackIds: ['track_1', 'track_2', 'track_3'],
        queueIndex: 1,
        currentTrackId: 'track_2',
        positionMs: 90000, // 1:30
        durationMs: 240000,
        isShuffleEnabled: true,
        repeatMode: 'all',
        playbackSpeed: 1.25,
        sourceDescription: 'Playing from Favorites',
        timestamp: now,
      );

      final map = original.toMap();
      final restored = SavedPlaybackState.fromMap(map);

      expect(restored.queueTrackIds, equals(['track_1', 'track_2', 'track_3']));
      expect(restored.queueIndex, equals(1));
      expect(restored.currentTrackId, equals('track_2'));
      expect(restored.positionMs, equals(90000));
      expect(restored.durationMs, equals(240000));
      expect(restored.isShuffleEnabled, isTrue);
      expect(restored.repeatMode, equals('all'));
      expect(restored.playbackSpeed, equals(1.25));
      expect(restored.sourceDescription, equals('Playing from Favorites'));
      expect(restored.timestamp.millisecondsSinceEpoch, equals(now.millisecondsSinceEpoch));
    });

    test('LocalDatabaseService persists and retrieves playback state in SQLite', () async {
      final db = LocalDatabaseService.instance;
      final testState = SavedPlaybackState(
        queueTrackIds: ['demo_1', 'demo_2'],
        queueIndex: 0,
        currentTrackId: 'demo_1',
        positionMs: 75400,
        durationMs: 180000,
        isShuffleEnabled: false,
        repeatMode: 'off',
        playbackSpeed: 1.0,
        sourceDescription: 'Playing from Library',
        timestamp: DateTime.now(),
      );

      await db.savePlaybackState(testState);
      final loaded = await db.loadPlaybackState();

      expect(loaded, isNotNull);
      expect(loaded!.currentTrackId, equals('demo_1'));
      expect(loaded.positionMs, equals(75400));
      expect(loaded.queueTrackIds, equals(['demo_1', 'demo_2']));

      // Clear state test
      await db.clearPlaybackState();
      final cleared = await db.loadPlaybackState();
      expect(cleared, isNull);
    });

    test('Real listening time accumulates and reflects in profile stats', () async {
      final db = LocalDatabaseService.instance;

      final initialStats = await db.getProfileStats();
      final initialMins = initialStats['listeningTimeMinutes'] as int;

      // Add 120,000 ms (2 full minutes)
      await db.addListeningTimeMs(120000);

      final updatedStats = await db.getProfileStats();
      final updatedMins = updatedStats['listeningTimeMinutes'] as int;

      expect(updatedMins, greaterThanOrEqualTo(initialMins + 2));
    });

    test('Profile name can be saved and updated', () async {
      final db = LocalDatabaseService.instance;
      await db.setSetting('profile_name', 'Arjun Audiophile');
      final name = await db.getSetting('profile_name');
      expect(name, equals('Arjun Audiophile'));
    });
  });
}
