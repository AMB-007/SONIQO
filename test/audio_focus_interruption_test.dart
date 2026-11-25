import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/player_engine_state.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/audio_player_service.dart';
import 'package:music_player/services/local_database_service.dart';
import 'package:music_player/services/playback_diagnostics_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const sampleSong = Song(
    id: 'focus_track_1',
    title: 'Silent Guard',
    artist: 'SONIQO Mono',
    album: 'Monochrome',
    filePath: 'assets/audio/soniqo_demo.mp3',
    duration: Duration(minutes: 3, seconds: 15),
    trackNumber: 1,
    isDemo: true,
  );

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
            return {'duration': 195000000};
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

  group('Audio Focus Interruption & Pause Lockout Behavior', () {
    late AudioPlayerService audioService;

    setUp(() {
      AudioPlayerService.resetForTesting();
      PlaybackDiagnosticsService.instance.clearHistory();
      audioService = AudioPlayerService(forceNew: true);
    });

    tearDown(() {
      audioService.dispose();
    });

    test('Playback remains PAUSED when social media/external audio focus ends (non-voice time)', () async {
      audioService.setQueue([sampleSong], initialIndex: 0, caller: 'test');
      await audioService.playSong(sampleSong, caller: 'ui_button');
      expect(audioService.isPlaying, isTrue);

      // Social media app starts playing a video -> audio focus pause interruption begins
      audioService.handleAudioInterruptionEvent(
        AudioInterruptionEvent(true, AudioInterruptionType.pause),
      );
      await Future.delayed(const Duration(milliseconds: 30));
      expect(audioService.isPlaying, isFalse);
      expect(audioService.isUserPaused, isTrue);
      expect(audioService.engineState, equals(PlayerEngineState.readyPaused));

      // Social media enters silent/non-voice clip or releases focus -> interruption ends
      audioService.handleAudioInterruptionEvent(
        AudioInterruptionEvent(false, AudioInterruptionType.pause),
      );
      await Future.delayed(const Duration(milliseconds: 30));

      // Must NOT auto-resume without user tapping Play
      expect(audioService.isPlaying, isFalse);
      expect(audioService.isUserPaused, isTrue);
      expect(audioService.engineState, equals(PlayerEngineState.readyPaused));

      // Explicitly tapping Play resumes playback
      await audioService.resume(caller: 'ui_button');
      expect(audioService.isPlaying, isTrue);
      expect(audioService.isUserPaused, isFalse);
    });

    test('Explicitly paused song NEVER starts playing across repeated social media interruption cycles', () async {
      final controller = MusicPlayerController(audioService: audioService);
      controller.loadTestFixtureSongs([sampleSong]);

      await controller.playSong(sampleSong, caller: 'ui_button');
      expect(controller.isPlaying, isTrue);

      // User explicitly taps Pause before opening social media
      await controller.togglePlayPause(caller: 'ui_button');
      expect(controller.isPlaying, isFalse);
      expect(audioService.isUserPaused, isTrue);

      // Simulate scrolling through social media: transient pause, non-voice end, ducking begin & end
      for (int i = 0; i < 5; i++) {
        audioService.handleAudioInterruptionEvent(
          AudioInterruptionEvent(true, AudioInterruptionType.pause),
        );
        await Future.delayed(const Duration(milliseconds: 10));
        audioService.handleAudioInterruptionEvent(
          AudioInterruptionEvent(false, AudioInterruptionType.pause),
        );
        await Future.delayed(const Duration(milliseconds: 10));
        audioService.handleAudioInterruptionEvent(
          AudioInterruptionEvent(true, AudioInterruptionType.duck),
        );
        await Future.delayed(const Duration(milliseconds: 10));
        audioService.handleAudioInterruptionEvent(
          AudioInterruptionEvent(false, AudioInterruptionType.duck),
        );
        await Future.delayed(const Duration(milliseconds: 10));

        expect(controller.isPlaying, isFalse);
        expect(audioService.isPlaying, isFalse);
        expect(audioService.isUserPaused, isTrue);
      }

      // Direct call with legacy 'audio_focus_resumed' caller is also rejected
      await audioService.resume(caller: 'audio_focus_resumed');
      expect(controller.isPlaying, isFalse);
      expect(audioService.isPlaying, isFalse);

      // Stays paused until user explicitly taps Play button
      await controller.togglePlayPause(caller: 'ui_button');
      expect(controller.isPlaying, isTrue);
      expect(audioService.isUserPaused, isFalse);

      controller.dispose();
    });
  });
}
