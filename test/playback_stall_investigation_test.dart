import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/audio_player_service.dart';
import 'package:music_player/services/playback_diagnostics_service.dart';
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
            return {'duration': 120000000};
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

  group('Part 1: Playback Stall & Desync Root Cause Investigation Harness', () {
    late AudioPlayerService audioService;
    late List<Song> likedSongs4;
    late List<Song> library1000;

    setUp(() async {
      audioService = AudioPlayerService();
      PlaybackDiagnosticsService.instance.clearHistory();

      likedSongs4 = [
        const Song(
          id: 'song_1',
          title: 'Minnalazhake',
          artist: 'Haricharan',
          album: 'Album 1',
          filePath: 'assets/audio/soniqo_demo.mp3',
          duration: Duration(minutes: 5, seconds: 4), // 5:04
          trackNumber: 1,
        ),
        const Song(
          id: 'song_2',
          title: 'Ishalayi Neeye',
          artist: 'K. S. Chithra',
          album: 'Album 2',
          filePath: 'assets/audio/soniqo_demo.mp3',
          duration: Duration(minutes: 4, seconds: 12),
          trackNumber: 2,
        ),
        const Song(
          id: 'song_3',
          title: 'Veedhiyil',
          artist: 'Yesudas',
          album: 'Album 3',
          filePath: 'assets/audio/soniqo_demo.mp3',
          duration: Duration(minutes: 3, seconds: 45),
          trackNumber: 3,
        ),
        const Song(
          id: 'song_4',
          title: 'Insaanile',
          artist: 'Vijay Yesudas',
          album: 'Album 4',
          filePath: 'assets/audio/soniqo_demo.mp3',
          duration: Duration(minutes: 4, seconds: 30),
          trackNumber: 4,
        ),
      ];

      library1000 = List.generate(
        1000,
        (i) => Song(
          id: 'lib_song_$i',
          title: 'Track $i',
          artist: 'Artist ${i % 25}',
          album: 'Album ${i % 50}',
          filePath: 'assets/audio/soniqo_demo.mp3',
          duration: Duration(seconds: 180 + (i % 120)),
          trackNumber: (i % 12) + 1,
        ),
      );
    });

    tearDown(() {
      audioService.dispose();
    });

    test('Scenario 1: Cold start restore with Liked Songs (4 songs), shuffle ON, and rapid skips', () async {
      // 1. Restore queue simulating saved state from Liked Songs with shuffle ON
      audioService.restoreQueue(
        queue: likedSongs4,
        activeIndex: 0,
        originalQueue: likedSongs4,
        isShuffle: true,
        caller: 'resume',
      );

      expect(audioService.queue.length, equals(4));
      expect(audioService.isShuffleEnabled, isTrue);
      expect(audioService.currentSong?.title, equals('Minnalazhake'));

      // 2. Cold-start preparation
      await audioService.prepareSong(
        likedSongs4[0],
        queueContext: likedSongs4,
        originalQueueContext: likedSongs4,
        initialPosition: Duration.zero,
        preserveQueueOrder: true,
        caller: 'restore',
      );

      // Verify log recorded preparation
      final eventsAfterRestore = PlaybackDiagnosticsService.instance.recentEvents;
      expect(eventsAfterRestore.any((e) => e.command == 'restoreQueue'), isTrue);

      // 3. User taps Next multiple times in rapid succession
      // Tapping Next sequentially
      await audioService.playNext(caller: 'ui_button');
      await Future.delayed(const Duration(milliseconds: 300));
      await audioService.playNext(caller: 'ui_button');
      await Future.delayed(const Duration(milliseconds: 300));
      await audioService.playNext(caller: 'ui_button');

      // Check events recorded
      final eventsAfterSkips = PlaybackDiagnosticsService.instance.recentEvents;
      final skipCommands = eventsAfterSkips.where((e) => e.command == 'skipToNext' || e.command == 'skipToQueueItem').toList();
      expect(skipCommands.isNotEmpty, isTrue);

      // 4. Test Previous traversal
      await audioService.playPrevious(caller: 'ui_button');
      expect(audioService.currentSong, isNotNull);

      // 5. Test Play / Pause toggle
      await audioService.resume(caller: 'ui_button');
      await audioService.pause(caller: 'ui_button');
    });

    test('Scenario 2: Large library 1000+ songs queue with shuffle and rapid navigation', () async {
      audioService.setQueue(library1000, initialIndex: 0, caller: 'test');
      expect(audioService.queue.length, equals(1000));

      audioService.setShuffle(true, caller: 'ui_button');
      expect(audioService.isShuffleEnabled, isTrue);

      // Navigate Next across 1000-song queue
      await audioService.playNext(caller: 'ui_button');
      await Future.delayed(const Duration(milliseconds: 300));
      await audioService.playNext(caller: 'ui_button');

      expect(audioService.currentSong, isNotNull);
      final events = PlaybackDiagnosticsService.instance.recentEvents;
      expect(events.any((e) => e.command == 'setShuffle'), isTrue);
    });

    test('Scenario 3: Verification of command execution timing and caller attribution', () async {
      await audioService.playSong(likedSongs4.first, autoPlay: true, caller: 'notification');
      await audioService.pause(caller: 'notification');

      final events = PlaybackDiagnosticsService.instance.recentEvents;
      final notifCommands = events.where((e) => e.caller == 'notification').toList();
      expect(notifCommands.isNotEmpty, isTrue);

      for (final cmd in notifCommands.where((e) => e.eventType == 'command')) {
        expect(cmd.executionTimeMs, isNotNull);
        expect(cmd.executionTimeMs! >= 0, isTrue);
      }
    });
  });
}
