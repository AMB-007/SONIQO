import 'package:audio_service/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/audio_player_service.dart';
import 'package:music_player/services/local_database_service.dart';
import 'package:music_player/services/soniqo_audio_handler.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AudioPlayerService audioService;
  late SoniqoAudioHandler audioHandler;
  late MusicPlayerController controller;

  final sampleSongs = [
    Song(
      id: 'cons_track_1',
      title: 'Aura Synthesis',
      artist: 'Soniqo Mono',
      album: 'Resonance',
      filePath: 'assets/audio/soniqo_demo.mp3',
      duration: const Duration(minutes: 3, seconds: 20),
      trackNumber: 1,
    ),
    Song(
      id: 'cons_track_2',
      title: 'Monolith Detent',
      artist: 'Soniqo Mono',
      album: 'Resonance',
      filePath: 'assets/audio/soniqo_demo.mp3',
      duration: const Duration(minutes: 4, seconds: 10),
      trackNumber: 2,
    ),
    Song(
      id: 'cons_track_3',
      title: 'Obsidian Rhythm',
      artist: 'Soniqo Mono',
      album: 'Resonance',
      filePath: 'assets/audio/soniqo_demo.mp3',
      duration: const Duration(minutes: 2, seconds: 50),
      trackNumber: 3,
    ),
  ];

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final inMemoryDb = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS songs (
        id TEXT PRIMARY KEY,
        title TEXT,
        artist TEXT,
        album TEXT,
        duration INTEGER,
        file_path TEXT,
        track_number INTEGER,
        is_favorite INTEGER DEFAULT 0,
        play_count INTEGER DEFAULT 0,
        date_added INTEGER DEFAULT 0
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS listening_stats (
        period_key TEXT PRIMARY KEY,
        listening_ms INTEGER NOT NULL
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS artwork_records (
        art_key TEXT PRIMARY KEY,
        state TEXT NOT NULL DEFAULT 'none',
        file_path TEXT,
        size_bytes INTEGER NOT NULL DEFAULT 0,
        last_checked_at INTEGER NOT NULL DEFAULT 0,
        retry_count INTEGER NOT NULL DEFAULT 0,
        next_retry_at INTEGER NOT NULL DEFAULT 0
      );
    ''');
    LocalDatabaseService.instance.setDatabaseForTesting(inMemoryDb);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.ryanheise.just_audio.methods'),
      (MethodCall methodCall) async {
        switch (methodCall.method) {
          case 'init':
            return {'id': methodCall.arguments['id'] ?? 'mock_player'};
          case 'load':
            return {'duration': 200000000};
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

    audioHandler = SoniqoAudioHandler();
    controller = MusicPlayerController();
    audioService = controller.audioService;
    controller.loadTestFixtureSongs(sampleSongs);
  });

  tearDownAll(() {
    controller.dispose();
  });

  group('Part F: Playback State Consistency & Watchdog Tests (fix P7)', () {
    test('30 rapid Play/Pause toggles across App UI, Notification, and Headset button maintain 100% state agreement', () async {
      // Ensure any initial restore completes
      await Future.delayed(const Duration(milliseconds: 200));

      await controller.playSong(sampleSongs.first, caller: 'test_init');
      await Future.delayed(const Duration(milliseconds: 100));
      expect(controller.isPlaying, isTrue);
      expect(audioHandler.playbackState.value.playing, isTrue);

      for (int i = 0; i < 30; i++) {
        final mode = i % 3;
        final wasPlaying = controller.isPlaying;

        if (mode == 0) {
          // Toggle from App UI button
          await controller.togglePlayPause(caller: 'ui_button');
        } else if (mode == 1) {
          // Toggle from Notification drawer action
          if (wasPlaying) {
            await audioHandler.pause(caller: 'notification');
          } else {
            await audioHandler.play(caller: 'notification');
          }
        } else {
          // Toggle from Headset hardware / Bluetooth media button
          await audioHandler.click(MediaButton.media);
        }

        // Allow microtasks to complete state broadcast
        await Future.delayed(const Duration(milliseconds: 20));

        final currentHandlerPlaying = audioHandler.playbackState.value.playing;
        final currentControllerPlaying = controller.isPlaying;
        final currentServicePlaying = audioService.isPlaying;

        // 1. Controller and AudioHandler must never disagree
        expect(
          currentControllerPlaying,
          equals(currentHandlerPlaying),
          reason: 'Mismatch at toggle $i (mode: $mode): Controller isPlaying=$currentControllerPlaying, Handler playing=$currentHandlerPlaying',
        );

        // 2. AudioPlayerService and AudioHandler must never disagree
        expect(
          currentServicePlaying,
          equals(currentHandlerPlaying),
          reason: 'Mismatch at toggle $i (mode: $mode): Service isPlaying=$currentServicePlaying, Handler playing=$currentHandlerPlaying',
        );

        // 3. Notification controls must reflect current state (Pause when playing, Play when paused)
        final controls = audioHandler.playbackState.value.controls;
        if (currentHandlerPlaying) {
          expect(controls.any((c) => c.action == MediaAction.pause), isTrue,
              reason: 'Notification controls must contain Pause action when playing');
        } else {
          expect(controls.any((c) => c.action == MediaAction.play), isTrue,
              reason: 'Notification controls must contain Play action when paused');
        }
      }
    });

    test('Watchdog resynchronizes UI if artificially desynchronized within 1.5s', () async {
      final handlerPlaying = audioHandler.playbackState.value.playing;

      // Artificially force Controller out of sync
      controller.forceSetPlayingForTest(!handlerPlaying);
      expect(controller.isPlaying, isNot(equals(handlerPlaying)));

      // Wait 600 ms (watchdog fires every 500ms, well under the 1.5s limit)
      await Future.delayed(const Duration(milliseconds: 650));

      // Assert that watchdog resynced controller to match handler
      expect(
        controller.isPlaying,
        equals(audioHandler.playbackState.value.playing),
        reason: 'Watchdog must resynchronize divergent UI within 1.5 seconds',
      );
    });

    test('Current item and queue order are strictly preserved across state toggles', () async {
      expect(controller.currentSong?.id, equals(sampleSongs.first.id));
      expect(controller.queue.length, equals(sampleSongs.length));

      // Skip next once
      await controller.nextSong(caller: 'test_consistency');
      await Future.delayed(const Duration(milliseconds: 20));

      expect(controller.currentSong?.id, equals(sampleSongs[1].id));
      expect(audioHandler.mediaItem.value?.id, equals(sampleSongs[1].id));

      // Skip previous once
      await controller.previousSong(caller: 'test_consistency');
      await Future.delayed(const Duration(milliseconds: 20));

      expect(controller.currentSong?.id, equals(sampleSongs[0].id));
      expect(audioHandler.mediaItem.value?.id, equals(sampleSongs[0].id));
    });
  });
}
