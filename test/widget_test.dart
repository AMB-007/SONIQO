import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/app.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/equalizer_service.dart';
import 'package:music_player/services/music_import_service.dart';
import 'package:music_player/services/local_database_service.dart';
import 'fixtures/demo_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
        duration_ms INTEGER DEFAULT 0,
        file_path TEXT,
        track_number INTEGER,
        is_favorite INTEGER DEFAULT 0,
        play_count INTEGER DEFAULT 0,
        date_added INTEGER DEFAULT 0
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS playlists (
        id TEXT PRIMARY KEY,
        name TEXT,
        is_smart INTEGER DEFAULT 0,
        created_at INTEGER
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS playback_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_id TEXT,
        duration_listened_ms INTEGER,
        timestamp INTEGER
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
            return {'duration': 12000000};
          default:
            return {};
        }
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (MethodCall methodCall) async => 1,
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (MethodCall methodCall) async => 1,
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.soniqo.equalizer'),
      (MethodCall methodCall) async {
        if (methodCall.method == 'attachEqualizer') {
          return {
            'supported': true,
            'numberOfBands': 10,
            'minLevel': -1500,
            'maxLevel': 1500,
            'centerFreqs': [31000, 62000, 125000, 250000, 500000, 1000000, 2000000, 4000000, 8000000, 16000000],
          };
        }
        return true;
      },
    );
  });

  group('MusicImportService Unit Tests', () {
    test('cleanFileName strips audio file extensions cleanly', () {
      expect(MusicImportService.cleanFileName('01 - Song Title.mp3'), '01 - Song Title');
      expect(MusicImportService.cleanFileName('track_name.flac'), 'track_name');
      expect(MusicImportService.cleanFileName('recording.wav'), 'recording');
      expect(MusicImportService.cleanFileName('file.with.dots.m4a'), 'file.with.dots');
      expect(MusicImportService.cleanFileName('no_extension'), 'no_extension');
    });

    test('normalizePath normalizes case and slashes for duplicate prevention', () {
      const path1 = r'C:\Music\MySong.MP3';
      const path2 = 'c:/music/mysong.mp3';
      expect(MusicImportService.normalizePath(path1), MusicImportService.normalizePath(path2));
      expect(MusicImportService.normalizePath(path1), 'c:/music/mysong.mp3');
    });
  });

  group('MusicPlayerController Queue & State Unit Tests', () {
    test('Queue correctly tracks active item, advances, and handles removal', () async {
      final controller = MusicPlayerController(initialSongs: DemoData.initialSongs);

      expect(controller.playbackQueue.isNotEmpty, true);
      expect(controller.currentSong, isNotNull);

      final initialSong = controller.currentSong!;
      expect(initialSong.id, 'demo_1');

      // Test next song in queue
      await controller.nextSong();
      expect(controller.currentSong?.id, 'demo_2');

      // Wait for skip debounce (250ms)
      await Future.delayed(const Duration(milliseconds: 300));

      // Test previous song in queue
      await controller.previousSong();
      expect(controller.currentSong?.id, 'demo_1');

      // Test queue removal
      final initialQueueLength = controller.playbackQueue.length;
      controller.removeFromQueue(initialQueueLength - 1);
      expect(controller.playbackQueue.length, initialQueueLength - 1);

      controller.dispose();
    });

    test('Favorite toggling is consistent across controller state', () {
      final controller = MusicPlayerController(initialSongs: DemoData.initialSongs);

      expect(controller.isFavorite('demo_1'), false);
      controller.toggleFavorite('demo_1');
      expect(controller.isFavorite('demo_1'), true);
      controller.toggleFavorite('demo_1');
      expect(controller.isFavorite('demo_1'), false);

      controller.dispose();
    });

    test('Song model copyWith correctly preserves and updates properties', () {
      const song = Song(
        id: 'test_1',
        title: 'Original Title',
        artist: 'Original Artist',
        album: 'Original Album',
        duration: Duration(minutes: 3),
        trackNumber: 1,
        isDemo: false,
        filePath: r'C:\test.mp3',
        fileFormat: 'MP3',
      );

      final updated = song.copyWith(
        title: 'Updated Title',
        duration: const Duration(minutes: 4),
      );

      expect(updated.id, 'test_1');
      expect(updated.title, 'Updated Title');
      expect(updated.artist, 'Original Artist');
      expect(updated.duration, const Duration(minutes: 4));
      expect(updated.hasFile, true);
    });
  });

  group('EqualizerService Unit Tests', () {
    test('Standard 10 bands are properly initialized with center frequencies', () {
      final eq = EqualizerService.instance;
      expect(eq.bands.length, 10);
      expect(eq.bands.first.centerFreqHz, 31);
      expect(eq.bands.last.centerFreqHz, 16000);
    });

    test('Built-in presets apply appropriate gain profiles', () async {
      final eq = EqualizerService.instance;
      expect(eq.presets.length >= 10, true);

      await eq.selectPreset('Rock');
      expect(eq.activePresetName, 'Rock');
      expect(eq.bands[0].gainDb, 5.0);

      await eq.reset();
      expect(eq.activePresetName, 'Flat');
      expect(eq.bands.every((b) => b.gainDb == 0.0), true);
    });

    test('Saving and deleting custom presets persists correctly', () async {
      final eq = EqualizerService.instance;
      await eq.saveCustomPreset('My Custom Sound');
      expect(eq.allPresets.any((p) => p.name == 'My Custom Sound'), true);

      final custom = eq.allPresets.firstWhere((p) => p.name == 'My Custom Sound');
      await eq.deleteCustomPreset(custom.id);
      expect(eq.allPresets.any((p) => p.name == 'My Custom Sound'), false);
    });
  });

  group('MusicPlayerApp UI Smoke Test', () {
    testWidgets('Initial UI renders 5-destination bottom navigation and luxury header', (WidgetTester tester) async {
      await tester.runAsync(() async {
        await LocalDatabaseService.instance.database;
      });

      await tester.pumpWidget(const MusicPlayerApp(skipSplashScreen: true));
      await tester.runAsync(() async {
        await Future.delayed(const Duration(milliseconds: 150));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify SONIQO brand title is displayed
      expect(find.text('SONIQO'), findsOneWidget);

      // Verify 5-destination bottom navigation bar
      expect(find.text('HOME'), findsWidgets);
      expect(find.text('LIBRARY'), findsWidgets);
      expect(find.text('PLAYLISTS'), findsWidgets);
      expect(find.text('EQ'), findsWidgets);
      expect(find.text('PROFILE'), findsWidgets);

      // Tap Library tab
      await tester.tap(find.text('LIBRARY').last);
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Library view tabs
      expect(find.text('Albums'), findsOneWidget);
      expect(find.text('Artists'), findsOneWidget);
      expect(find.text('Folders'), findsOneWidget);

      // Tap Equalizer tab
      await tester.tap(find.text('EQ').last);
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Equalizer controls
      expect(find.text('5-Band'), findsWidgets);
      expect(find.text('10-Band'), findsWidgets);

      // Tap back arrow to leave Equalizer and restore bottom navigation
      if (find.byIcon(Icons.arrow_back_rounded).evaluate().isNotEmpty) {
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pump(const Duration(milliseconds: 300));
      }

      // Tap Profile tab
      await tester.tap(find.text('PROFILE').last);
      await tester.runAsync(() async {
        await Future.delayed(const Duration(milliseconds: 250));
      });
      await tester.pump(const Duration(milliseconds: 300));

      // Verify Profile stats
      expect(find.text('Audiophile'), findsOneWidget);
      expect(find.text('LISTENING STATISTICS'), findsOneWidget);

      // Clean up widget tree and allow any background pending futures/timers to elapse
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(() async {
        await Future.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump(const Duration(seconds: 20));
    });
  });
}
