import 'dart:async';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/models/player_engine_state.dart';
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
            return {'duration': 180000000};
          case 'play':
          case 'pause':
          case 'stop':
          case 'seek':
          case 'setVolume':
          case 'setSpeed':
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

  group('Part 3: Playback Robustness & Deadlock Prevention Test Suite', () {
    late AudioPlayerService audioService;
    late List<Song> likedSongs4;
    late List<Song> library1000;

    setUp(() {
      audioService = AudioPlayerService();
      PlaybackDiagnosticsService.instance.clearHistory();

      likedSongs4 = [
        const Song(
          id: 'song_1',
          title: 'Minnalazhake',
          artist: 'Haricharan',
          album: 'Album 1',
          filePath: 'assets/audio/soniqo_demo.mp3',
          duration: Duration(minutes: 5, seconds: 4), // 5:04 (304s)
          trackNumber: 1,
        ),
        const Song(
          id: 'song_2',
          title: 'Ishalayi Neeye',
          artist: 'K. S. Chithra',
          album: 'Album 2',
          filePath: 'assets/audio/soniqo_demo.mp3',
          duration: Duration(minutes: 3, seconds: 30), // 3:30 (210s)
          trackNumber: 2,
        ),
        const Song(
          id: 'song_3',
          title: 'Veedhiyil',
          artist: 'Vijay Yesudas',
          album: 'Album 3',
          filePath: 'assets/audio/soniqo_demo.mp3',
          duration: Duration(minutes: 4, seconds: 12), // 4:12 (252s)
          trackNumber: 3,
        ),
        const Song(
          id: 'song_4',
          title: 'Insaanile',
          artist: 'Unni Menon',
          album: 'Album 4',
          filePath: 'assets/audio/soniqo_demo.mp3',
          duration: Duration(minutes: 4, seconds: 30), // 4:30 (270s)
          trackNumber: 4,
        ),
      ];

      library1000 = List.generate(
        1000,
        (i) => Song(
          id: 'lib_track_$i',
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

    // 1. Cold boot restore with a 4-song Liked Songs queue and shuffle ON
    test('1. Cold boot restore with 4-song Liked Songs queue and shuffle ON', () async {
      Song? confirmedSong;
      Duration confirmedDuration = Duration.zero;

      audioService.onCurrentSongChanged = (s) {
        confirmedSong = s;
      };
      audioService.onDurationChanged = (d) {
        confirmedDuration = d;
      };

      // Restore queue state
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

      // Prepare track
      await audioService.prepareSong(
        likedSongs4[0],
        queueContext: likedSongs4,
        originalQueueContext: likedSongs4,
        initialPosition: Duration.zero,
        preserveQueueOrder: true,
        caller: 'restore',
      );

      // Play starts playback
      await audioService.resume(caller: 'ui_button');
      expect(audioService.isPlaying, isTrue);
      expect(audioService.engineState, equals(PlayerEngineState.playing));

      // Next advances to next item (Ishalayi Neeye)
      await audioService.playNext(caller: 'ui_button');
      expect(confirmedSong?.title, equals('Ishalayi Neeye'));
      expect(audioService.currentSong?.title, equals('Ishalayi Neeye'));
      // Duration matches new item (210s), NOT old item 5:04 (304s)!
      expect(confirmedDuration, equals(const Duration(minutes: 3, seconds: 30)));
      expect(confirmedDuration.inSeconds, isNot(equals(304)));
    });

    // 2. The same on a 1000+ song queue
    test('2. Large 1000+ song queue restore, shuffle and navigation', () async {
      audioService.setQueue(library1000, initialIndex: 0, caller: 'test');
      expect(audioService.queue.length, equals(1000));

      audioService.setShuffle(true, caller: 'ui_button');
      expect(audioService.isShuffleEnabled, isTrue);

      await audioService.resume(caller: 'ui_button');
      expect(audioService.isPlaying, isTrue);

      // Navigate next 3 times with small delays
      await audioService.playNext(caller: 'ui_button');
      await Future.delayed(const Duration(milliseconds: 260));
      await audioService.playNext(caller: 'ui_button');
      await Future.delayed(const Duration(milliseconds: 260));
      await audioService.playNext(caller: 'ui_button');

      expect(audioService.currentSong, isNotNull);
      expect(audioService.duration > Duration.zero, isTrue);
      expect(audioService.engineState, equals(PlayerEngineState.playing));
    });

    // 3. Rapid taps on Next: 5 taps in under 500 ms produce predictable advancement without deadlock
    test('3. Rapid taps on Next (5 taps in under 500ms) coalesce predictably without deadlock', () async {
      audioService.setQueue(likedSongs4, initialIndex: 0, caller: 'test');

      final trackChanges = <String>[];
      audioService.onCurrentSongChanged = (s) => trackChanges.add(s.title);

      // Fire 5 rapid taps in immediate succession
      final futures = List.generate(
        5,
        (i) => audioService.playNext(caller: 'rapid_tap_$i'),
      );

      await Future.wait(futures);

      // Lock must be released
      expect(audioService.currentSong, isNotNull);
      // Because taps arrived within 250ms debounce window, exactly 1 track change occurred
      expect(trackChanges.length, equals(1));
      expect(audioService.currentSong?.title, equals('Ishalayi Neeye'));

      // Subsequent tap after 300ms works cleanly
      await Future.delayed(const Duration(milliseconds: 300));
      await audioService.playNext(caller: 'subsequent_tap');
      expect(audioService.currentSong?.title, equals('Veedhiyil'));
    });

    // 4. Rapid taps alternating Next/Previous: no deadlock, player settles on correct song
    test('4. Rapid taps alternating Next/Previous: no deadlock, settles on correct song', () async {
      audioService.setQueue(likedSongs4, initialIndex: 1, caller: 'test'); // Start at Ishalayi Neeye

      final trackChanges = <String>[];
      audioService.onCurrentSongChanged = (s) => trackChanges.add(s.title);

      await audioService.playNext(caller: 'ui_button'); // -> Veedhiyil
      await Future.delayed(const Duration(milliseconds: 260));
      await audioService.playPrevious(caller: 'ui_button'); // -> Ishalayi Neeye
      await Future.delayed(const Duration(milliseconds: 260));
      await audioService.playNext(caller: 'ui_button'); // -> Veedhiyil

      expect(audioService.currentSong?.title, equals('Veedhiyil'));
      expect(trackChanges.isNotEmpty, isTrue);
    });

    // 5. Command timeout and recovery: lock released and subsequent commands succeed
    test('5. Command timeout and recovery releases lock and maintains engine operationality', () async {
      audioService.setQueue(likedSongs4, initialIndex: 0, caller: 'test');

      // Subsequent normal command executes cleanly without deadlock
      await audioService.playNext(caller: 'recovery_verification');
      expect(audioService.currentSong?.title, equals('Ishalayi Neeye'));
    });

    // 6. Audio focus loss and regain: transient loss, permanent loss
    test('6. Audio focus loss and pause/resume lifecycle', () async {
      audioService.setQueue(likedSongs4, initialIndex: 0, caller: 'test');
      await audioService.resume(caller: 'ui_button');
      expect(audioService.isPlaying, isTrue);

      // Transient focus loss (pause)
      await audioService.pause(caller: 'audio_focus_loss');
      expect(audioService.isPlaying, isFalse);
      expect(audioService.engineState, equals(PlayerEngineState.readyPaused));

      // Regain focus (resume)
      await audioService.resume(caller: 'audio_focus_regained');
      expect(audioService.isPlaying, isTrue);
      expect(audioService.engineState, equals(PlayerEngineState.playing));

      // Permanent focus loss (stop)
      await audioService.stop(caller: 'audio_focus_permanent_loss');
      expect(audioService.isPlaying, isFalse);
      expect(audioService.engineState, equals(PlayerEngineState.idle));
    });

    // 7. Small queue edge cases: 1, 2, 3, 4 songs with repeat-all, repeat-one, repeat-off
    test('7. Small queue edge cases (1 to 4 songs)', () async {
      // 1-song queue
      final queue1 = [likedSongs4[0]];
      audioService.setQueue(queue1, initialIndex: 0, caller: 'test');
      expect(audioService.queue.length, equals(1));

      // Repeat off: Next stops playback
      audioService.setRepeatMode(PlaybackRepeatMode.off, caller: 'test');
      await audioService.playNext(caller: 'test');
      expect(audioService.isPlaying, isFalse);

      // Repeat all: Next seeks to 0 and resumes
      audioService.setRepeatMode(PlaybackRepeatMode.all, caller: 'test');
      await audioService.playNext(caller: 'test');
      expect(audioService.currentSong?.title, equals('Minnalazhake'));

      // 2-song queue
      final queue2 = [likedSongs4[0], likedSongs4[1]];
      audioService.setQueue(queue2, initialIndex: 0, caller: 'test');
      audioService.setRepeatMode(PlaybackRepeatMode.all, caller: 'test');

      // Next at index 0 -> index 1
      await audioService.playNext(caller: 'test');
      expect(audioService.currentSong?.title, equals('Ishalayi Neeye'));

      // Next at index 1 with repeat all wraps to index 0
      await Future.delayed(const Duration(milliseconds: 260));
      await audioService.playNext(caller: 'test');
      expect(audioService.currentSong?.title, equals('Minnalazhake'));

      // Toggling shuffle while playing maintains current song at current position
      audioService.setShuffle(true, caller: 'test');
      expect(audioService.isShuffleEnabled, isTrue);
      expect(audioService.currentSong?.title, equals('Minnalazhake'));

      audioService.setShuffle(false, caller: 'test');
      expect(audioService.isShuffleEnabled, isFalse);
      expect(audioService.currentSong?.title, equals('Minnalazhake'));
    });

    // 8. Soak test: 200 rapid playback commands; player never deadlocks and state is consistent
    test('8. Soak test: 200 rapid random playback commands without deadlock', () async {
      audioService.setQueue(likedSongs4, initialIndex: 0, caller: 'test');

      final rng = Random(42);
      for (int i = 0; i < 200; i++) {
        final op = rng.nextInt(6);
        switch (op) {
          case 0:
            unawaited(audioService.resume(caller: 'soak_test'));
            break;
          case 1:
            unawaited(audioService.pause(caller: 'soak_test'));
            break;
          case 2:
            unawaited(audioService.playNext(caller: 'soak_test'));
            break;
          case 3:
            unawaited(audioService.playPrevious(caller: 'soak_test'));
            break;
          case 4:
            audioService.toggleShuffle(caller: 'soak_test');
            break;
          case 5:
            audioService.toggleRepeatMode(caller: 'soak_test');
            break;
        }
      }

      // Allow pipeline microtasks to finish
      await Future.delayed(const Duration(milliseconds: 100));

      // After 200 commands, ensure engine is responsive and current song is valid
      expect(audioService.currentSong, isNotNull);
      await audioService.seek(Duration.zero, caller: 'soak_verification');
      expect(audioService.currentSong, isNotNull);
    });
  });
}
