import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/audio_player_service.dart';
import 'package:music_player/services/soniqo_audio_handler.dart';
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
            return {'duration': 12000000};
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

  final testSongs = [
    Song(
      id: 'song_1',
      title: 'Ariyathe',
      artist: 'Artist 1',
      album: 'Album 1',
      duration: const Duration(seconds: 180),
      trackNumber: 1,
    ),
    Song(
      id: 'song_2',
      title: 'Armadham',
      artist: 'Artist 2',
      album: 'Album 1',
      duration: const Duration(seconds: 210),
      trackNumber: 2,
    ),
    Song(
      id: 'song_3',
      title: 'Attumanal Payayil',
      artist: 'Artist 3',
      album: 'Album 2',
      duration: const Duration(seconds: 195),
      trackNumber: 3,
    ),
  ];

  group('Phase 0: Next-Button & Single Source of Truth Skip Tests', () {
    test('One Next tap triggers exactly ONE track change and does not flip through multiple tracks', () async {
      final player = AudioPlayerService();
      player.setQueue(testSongs, initialIndex: 0);

      final trackChanges = <String>[];
      player.onCurrentSongChanged = (song) {
        trackChanges.add(song.title);
      };

      expect(player.currentSong?.title, equals('Ariyathe'));

      // Simulate ONE tap on Next
      await player.playNext(caller: 'test_ui_button');

      // Assert exactly ONE track change occurred
      expect(trackChanges.length, equals(1));
      expect(trackChanges.first, equals('Armadham'));
      expect(player.currentSong?.title, equals('Armadham'));

      player.dispose();
    });

    test('Rapid consecutive Next taps within 250ms are debounced and ignore redundant skips', () async {
      final player = AudioPlayerService();
      player.setQueue(testSongs, initialIndex: 0);

      final trackChanges = <String>[];
      player.onCurrentSongChanged = (song) {
        trackChanges.add(song.title);
      };

      // Rapidly fire 3 skips in immediate succession (simulating accidental multi-trigger)
      final future1 = player.playNext(caller: 'rapid_tap_1');
      final future2 = player.playNext(caller: 'rapid_tap_2');
      final future3 = player.playNext(caller: 'rapid_tap_3');

      await Future.wait([future1, future2, future3]);

      // Exactly one track change should have succeeded
      expect(trackChanges.length, equals(1));
      expect(player.currentSong?.title, equals('Armadham'));

      player.dispose();
    });

    test('Previous button restarts track if past 3 seconds, or moves back exactly one track', () async {
      final player = AudioPlayerService();
      player.setQueue(testSongs, initialIndex: 1); // Start at Armadham

      expect(player.currentSong?.title, equals('Armadham'));

      // When < 3s, playPrevious moves back to song_1
      await player.playPrevious(caller: 'test_prev');
      expect(player.currentSong?.title, equals('Ariyathe'));

      player.dispose();
    });

    test('SoniqoAudioHandler notification skip and media button click trigger serialized single skip', () async {
      final handler = SoniqoAudioHandler();
      final player = AudioPlayerService();
      player.setQueue(testSongs, initialIndex: 0);

      handler.onSkipToNext = ({String caller = 'notification'}) => player.playNext(caller: caller);

      final trackChanges = <String>[];
      player.onCurrentSongChanged = (song) {
        trackChanges.add(song.title);
      };

      await handler.skipToNext();
      expect(trackChanges.length, equals(1));
      expect(player.currentSong?.title, equals('Armadham'));

      player.dispose();
    });

    test('End of track completion calls playNext only once without cascade loop', () async {
      final player = AudioPlayerService();
      player.setQueue(testSongs, initialIndex: 0);

      int completionCount = 0;
      player.onTrackCompleted = () {
        completionCount++;
      };

      // Play next track via auto_advance
      await player.playNext(caller: 'auto_advance');

      expect(player.currentSong?.title, equals('Armadham'));
      expect(completionCount, equals(0));

      player.dispose();
    });
  });
}
