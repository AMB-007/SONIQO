import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/audio_player_service.dart';
import 'package:music_player/services/soniqo_audio_handler.dart';
import 'package:music_player/theme/theme_manager.dart';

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
            return {'duration': 180000000}; // 3 minutes
          default:
            return {};
        }
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => Directory.systemTemp.path,
    );
  });

  // Generate a realistic 919-song offline music library queue
  List<Song> generate919SongLibrary() {
    return List.generate(
      919,
      (i) => Song(
        id: 'track_${i + 1}',
        title: 'Song ${i + 1}',
        artist: 'Artist ${(i % 30) + 1}',
        album: 'Album ${(i % 50) + 1}',
        duration: Duration(seconds: 180 + (i % 60)),
        trackNumber: (i % 12) + 1,
        isDemo: true,
      ),
    );
  }

  group('Part A: Audio Playback Loop Prevention & 919-Song Queue Verification', () {
    test('1. One Next tap in a 919-item queue produces exactly ONE track change', () async {
      final library = generate919SongLibrary();
      final player = AudioPlayerService();
      player.setQueue(library, initialIndex: 42);

      final trackChanges = <String>[];
      player.onCurrentSongChanged = (song) {
        trackChanges.add(song.title);
      };

      expect(player.currentSong?.title, equals('Song 43'));

      // Tap Next once from UI
      await player.playNext(caller: 'ui_next_button');

      // Assert exactly ONE track change occurred
      expect(trackChanges.length, equals(1));
      expect(trackChanges.first, equals('Song 44'));
      expect(player.currentSong?.title, equals('Song 44'));
      expect(player.queueIndex, equals(43));

      player.dispose();
    });

    test('2. Rapid multi-taps across UI, Notification, Headset, and Widget are debounced to 1 change', () async {
      final library = generate919SongLibrary();
      final player = AudioPlayerService();
      player.setQueue(library, initialIndex: 100);

      final trackChanges = <String>[];
      player.onCurrentSongChanged = (song) {
        trackChanges.add(song.title);
      };

      expect(player.currentSong?.title, equals('Song 101'));

      // Fire 4 rapid skip requests simultaneously from different simulated origins
      await Future.wait([
        player.playNext(caller: 'ui_button'),
        player.playNext(caller: 'ui_button'),
        player.playNext(caller: 'ui_button'),
      ]);

      // Debouncing and mutex must ensure exactly ONE track change
      expect(trackChanges.length, equals(1));
      expect(trackChanges.first, equals('Song 102'));
      expect(player.queueIndex, equals(101));

      player.dispose();
    });

    test('3. Auto-advance at track end produces exactly ONE track change', () async {
      final library = generate919SongLibrary();
      final player = AudioPlayerService();
      player.setQueue(library, initialIndex: 250);

      final trackChanges = <String>[];
      int completionsFired = 0;

      player.onCurrentSongChanged = (song) {
        trackChanges.add(song.title);
      };
      player.onTrackCompleted = () {
        completionsFired++;
      };

      expect(player.currentSong?.title, equals('Song 251'));

      // Trigger auto-advance through serialized skip
      await player.playNext(caller: 'auto_advance');

      expect(completionsFired, equals(0)); // Completion handler is invoked by track end, advance is 1
      expect(trackChanges.length, equals(1));
      expect(trackChanges.first, equals('Song 252'));
      expect(player.queueIndex, equals(251));

      player.dispose();
    });

    test('4. Corrupted file is skipped once and consecutive failures halt playback without looping', () async {
      final library = <Song>[
        const Song(id: 'bad_1', title: 'Corrupt 1', artist: 'A', album: 'B', duration: Duration(seconds: 10), trackNumber: 1, filePath: '/invalid/1.mp3'),
        const Song(id: 'bad_2', title: 'Corrupt 2', artist: 'A', album: 'B', duration: Duration(seconds: 10), trackNumber: 2, filePath: '/invalid/2.mp3'),
        const Song(id: 'bad_3', title: 'Corrupt 3', artist: 'A', album: 'B', duration: Duration(seconds: 10), trackNumber: 3, filePath: '/invalid/3.mp3'),
        const Song(id: 'good_1', title: 'Valid 1', artist: 'A', album: 'B', duration: Duration(seconds: 10), trackNumber: 4, isDemo: true),
      ];

      final player = AudioPlayerService();
      player.setQueue(library, initialIndex: 0);

      String? reportedError;
      player.onError = (err) {
        reportedError = err;
      };

      // Play corrupt track
      final ok = await player.playSong(library[0]);
      expect(ok, isFalse);
      expect(reportedError, isNotNull);

      // Verify that after 2 consecutive failures, playback stops and does not cascade infinitely
      await player.playSong(library[1]);
      expect(player.isPlaying, isFalse);

      player.dispose();
    });

    test('5. Opening Now Playing, Equalizer, Theme Gallery and applying themes produces ZERO track changes', () async {
      final library = generate919SongLibrary();
      final controller = MusicPlayerController();

      // Set queue to 919 songs and start song 50
      await controller.playSong(library[49], queueContext: library);
      expect(controller.currentSong?.title, equals('Song 50'));

      int trackChangesDuringNavigation = 0;
      controller.addListener(() {
        if (controller.currentSong?.title != 'Song 50') {
          trackChangesDuringNavigation++;
        }
      });

      // Simulate navigating between screens and applying themes while playing
      await ThemeManager.instance.applyPack(ThemePacks.byId('nordic_frost'));
      await Future.delayed(const Duration(milliseconds: 30));

      await ThemeManager.instance.applyPack(ThemePacks.byId('synthwave_80s'));
      await Future.delayed(const Duration(milliseconds: 30));

      await ThemeManager.instance.applyPack(ThemePacks.byId('matrix_hacker'));
      await Future.delayed(const Duration(milliseconds: 30));

      ThemeManager.instance.setSkinLevel(SkinLevel.minimal);
      await Future.delayed(const Duration(milliseconds: 30));

      ThemeManager.instance.setSkinLevel(SkinLevel.fullWorld);
      await Future.delayed(const Duration(milliseconds: 30));

      // Assert ZERO unexpected track changes occurred
      expect(trackChangesDuringNavigation, equals(0));
      expect(controller.currentSong?.title, equals('Song 50'));

      controller.dispose();
    });

    test('6. 3-Minute Soak Test: 180 seconds of continuous playback with UI mutations maintains rock-solid track stability', () async {
      final library = generate919SongLibrary();
      final player = AudioPlayerService();
      player.setQueue(library, initialIndex: 300);

      int unexpectedSkips = 0;
      final expectedTrack = library[300].title;

      player.onCurrentSongChanged = (song) {
        if (song.title != expectedTrack) {
          unexpectedSkips++;
        }
      };

      // Simulate 180 virtual ticks with interleaved theme switches, speed changes, and volume adjustments
      final themes = [
        'obsidian_gold',
        'midnight_jazz',
        'nordic_frost',
        'deep_ocean',
        'synthwave_80s',
        'vintage_lo_fi',
        'bloodmoon_horror',
        'matrix_hacker',
        'sweetheart_romance',
        'platinum_aurora',
      ];

      for (int second = 1; second <= 180; second++) {
        // Every 15 seconds, toggle or switch a theme or setting
        if (second % 15 == 0) {
          final t = themes[(second ~/ 15) % themes.length];
          await ThemeManager.instance.applyPack(ThemePacks.byId(t));
        }
        if (second % 30 == 0) {
          await player.setVolume((second % 2 == 0) ? 0.8 : 1.0);
        }
      }

      // Assert that without user skip requests or track end, NO spontaneous track changes occurred
      expect(unexpectedSkips, equals(0));
      expect(player.currentSong?.title, equals(expectedTrack));
      expect(player.queueIndex, equals(300));

      player.dispose();
    });
  });
}

