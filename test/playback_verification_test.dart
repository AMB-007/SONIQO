import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/api_client.dart';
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
      (MethodCall methodCall) async => {},
    );
  });

  group('SONIQO Critical Playback Engine & Diagnostics Verification Tests', () {
    test('1. PlaybackDiagnosticsService records structured audio events with sanitization', () {
      final diag = PlaybackDiagnosticsService.instance;
      diag.clearHistory();

      diag.recordEvent(
        eventType: 'play_requested',
        trackId: 'test_track_1',
        trackTitle: 'Test Song',
        sourceType: 'file',
        sanitizedErrorMessage: r'Error in C:\Users\arjun\Music\private_song.mp3',
      );

      final events = diag.recentEvents;
      expect(events.length, 1);
      final ev = events.first;
      expect(ev.eventType, 'play_requested');
      expect(ev.trackId, 'test_track_1');
      // Verify filesystem path sanitization
      expect(ev.sanitizedErrorMessage, contains('<local_path>'));
      expect(ev.sanitizedErrorMessage, isNot(contains(r'arjun\Music')));
    });

    test('2. PlaybackDiagnosticsService generates comprehensive diagnostic snapshot', () {
      final diag = PlaybackDiagnosticsService.instance;
      final snapshot = diag.getSnapshot(
        isInitialized: true,
        selectedTrackId: 'song_99',
        selectedTrackTitle: 'Kaavalaai Chekavar',
        processingState: 'ready',
        isPlaying: true,
        isBuffering: false,
        position: const Duration(seconds: 45),
        duration: const Duration(seconds: 243),
        queueSize: 12,
        queueIndex: 3,
        lastError: null,
      );

      expect(snapshot['isPlayerInitialized'], isTrue);
      expect(snapshot['selectedTrackTitle'], 'Kaavalaai Chekavar');
      expect(snapshot['isPlaying'], isTrue);
      expect(snapshot['isBuffering'], isFalse);
      expect(snapshot['positionFormatted'], '0:45');
      expect(snapshot['durationFormatted'], '4:03');
      expect(snapshot['queueSize'], 12);
      expect(snapshot['queueIndex'], 3);
    });

    test('3. Playback state reporting never reports isPlaying when source is unavailable', () async {
      final mockClient = MockClient((request) async => http.Response('OK', 200));
      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(apiClient: apiClient);

      const invalidSong = Song(
        id: 'missing_file_track',
        title: 'Non Existent Track',
        artist: 'Ghost Artist',
        album: 'Void',
        duration: Duration(minutes: 3),
        trackNumber: 1,
        filePath: r'C:\NonExistent\Folder\phantom_audio.mp3',
        isDemo: false,
      );

      await controller.playSong(invalidSong);

      // Verify playback state did not falsely mark isPlaying = true on non-existent file
      expect(controller.currentSong?.id, 'missing_file_track');
      expect(controller.isPlaying, isFalse);
      expect(controller.playbackErrorMessage, isNotNull);

      controller.dispose();
      apiClient.dispose();
    });

    test('4. Rapid track selection does not corrupt queue or trigger false errors', () async {
      final mockClient = MockClient((request) async => http.Response('OK', 200));
      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(apiClient: apiClient);

      final trackA = Song(
        id: 'track_a',
        title: 'Track Alpha',
        artist: 'Artist A',
        album: 'Album A',
        duration: const Duration(seconds: 120),
        trackNumber: 1,
      );
      final trackB = Song(
        id: 'track_b',
        title: 'Track Beta',
        artist: 'Artist B',
        album: 'Album B',
        duration: const Duration(seconds: 150),
        trackNumber: 2,
      );

      // Rapidly fire multiple selections without awaiting
      unawaited(controller.playSong(trackA));
      await controller.playSong(trackB);

      // Final active track must be trackB
      expect(controller.currentSong?.id, 'track_b');
      expect(controller.queueIndex, controller.playbackQueue.indexWhere((s) => s.id == 'track_b'));

      controller.dispose();
      apiClient.dispose();
    });

    test('5. Pause and resume sequence transitions controller state deterministically', () async {
      final mockClient = MockClient((request) async => http.Response('OK', 200));
      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(apiClient: apiClient);

      final track = Song(
        id: 'track_toggle_test',
        title: 'Toggle Test Track',
        artist: 'Test Artist',
        album: 'Test Album',
        duration: const Duration(seconds: 200),
        trackNumber: 1,
      );

      await controller.playSong(track);
      expect(controller.currentSong?.id, 'track_toggle_test');
      expect(controller.isPlaying, isTrue);

      // Toggle pause
      await controller.togglePlayPause();
      expect(controller.isPlaying, isFalse);

      // Toggle resume
      await controller.togglePlayPause();
      expect(controller.isPlaying, isTrue);

      controller.dispose();
      apiClient.dispose();
    });

    test('6. Bundled demo asset points to optimized MP3 format and exists on disk', () {
      final demoFile = File('assets/audio/soniqo_demo.mp3');
      expect(demoFile.existsSync(), isTrue);
      // Ensure file is optimized (< 500 KB compared to previous 2.1 MB WAV)
      expect(demoFile.lengthSync(), lessThan(500 * 1024));
    });
  });
}
