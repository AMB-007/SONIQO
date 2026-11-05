import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'fixtures/demo_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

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
      const MethodChannel('com.ryanheise.just_audio.methods'),
      (MethodCall methodCall) async => {},
    );
  });

  group('Part 1: Shuffle Stability & Permutation Unit Tests', () {
    late MusicPlayerController controller;

    setUp(() {
      controller = MusicPlayerController(initialSongs: DemoData.initialSongs);
    });

    tearDown(() {
      controller.dispose();
    });

    test('Toggling shuffle ON pins currentSong at index 0 without changing active track', () {
      expect(controller.isShuffleEnabled, isFalse);
      final initialSong = controller.currentSong;
      expect(initialSong, isNotNull);
      expect(initialSong!.id, 'demo_1');

      controller.toggleShuffle();

      expect(controller.isShuffleEnabled, isTrue);
      expect(controller.currentSong?.id, 'demo_1');
      expect(controller.playbackQueue.first.id, 'demo_1');
      expect(controller.playbackQueue.length, DemoData.initialSongs.length);
      expect(
        controller.playbackQueue.map((s) => s.id).toSet(),
        DemoData.initialSongs.map((s) => s.id).toSet(),
      );
    });

    test('Toggling shuffle OFF restores original queue order with current track intact', () {
      controller.toggleShuffle(); // Turn on
      expect(controller.isShuffleEnabled, isTrue);

      controller.toggleShuffle(); // Turn off
      expect(controller.isShuffleEnabled, isFalse);

      expect(controller.currentSong?.id, 'demo_1');
      expect(
        controller.playbackQueue.map((s) => s.id).toList(),
        DemoData.initialSongs.map((s) => s.id).toList(),
      );
    });

    test('Previous button leverages playback history across skips', () async {
      await controller.playSong(DemoData.initialSongs[0]);
      await controller.playSong(DemoData.initialSongs[1]);
      expect(controller.currentSong?.id, 'demo_2');

      await controller.previousSong();
      expect(controller.currentSong?.id, 'demo_1');
    });
  });
}
