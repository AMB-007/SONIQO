import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/services/local_database_service.dart';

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
            return {'duration': 12000000};
          case 'disposeAllPlayers':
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

  group('Phase 5: Mood Player & Weighted Shuffle Unit Tests', () {
    late MusicPlayerController controller;

    setUp(() async {
      await LocalDatabaseService.instance.database;
      controller = MusicPlayerController();
    });

    test('Controller initializes with songs and demo data', () {
      expect(controller.allSongs.isNotEmpty, true);
    });

    test('playMoodMix generates weighted queue matching requested mood', () async {
      final initialSongs = controller.allSongs;
      expect(initialSongs.isNotEmpty, true);

      // Trigger 'Chill' mood mix
      await controller.playMoodMix('Chill');

      expect(controller.currentSong != null, true);
      expect(controller.queue.isNotEmpty, true);
      expect(controller.playbackSourceDescription.contains('Chill'), true);
    });

    test('playMoodMix is resilient when few or zero songs match the mood', () async {
      // Mood that has no direct tag in default demo library
      await controller.playMoodMix('Cyberpunk Hyperdrive');

      // Must NOT throw or leave queue empty: fallback ensures at least 1 song plays
      expect(controller.currentSong != null, true);
      expect(controller.queue.isNotEmpty, true);
    });

    test('playMoodMix handles "Surprise Me" by generating diversified mix', () async {
      await controller.playMoodMix('Surprise Me');

      expect(controller.currentSong != null, true);
      expect(controller.queue.isNotEmpty, true);
      expect(controller.playbackSourceDescription, 'Surprise Mix');
    });

    test('Updating song mood metadata updates in-memory song and affects mixes', () async {
      final firstSong = controller.allSongs.first;
      final newMoods = ['Nocturne', 'Cyber'];

      await controller.updateSongMetadata(firstSong.id, moods: newMoods);

      final updated = controller.allSongs.firstWhere((s) => s.id == firstSong.id);
      expect(updated.moods, containsAll(['Nocturne', 'Cyber']));

      // Trigger mix for newly assigned mood
      await controller.playMoodMix('Nocturne');
      expect(controller.currentSong != null, true);
      expect(controller.queue.any((s) => s.id == firstSong.id), true);
    });
  });
}
