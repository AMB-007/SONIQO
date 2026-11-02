import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/audio_player_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 2: Gapless Playback Pipeline Tests', () {
    test('AudioPlayerService defaults gapless playback to enabled', () {
      final player = AudioPlayerService();
      expect(player.isGapless, isTrue);

      player.setGapless(false);
      expect(player.isGapless, isFalse);

      player.setGapless(true);
      expect(player.isGapless, isTrue);

      player.dispose();
    });

    test('MusicPlayerController toggles gapless playback and syncs with service', () {
      final controller = MusicPlayerController();
      expect(controller.gaplessPlayback, isTrue);

      controller.setGaplessPlayback(false);
      expect(controller.gaplessPlayback, isFalse);

      controller.setGaplessPlayback(true);
      expect(controller.gaplessPlayback, isTrue);
    });

    test('Corrupt or missing audio file does not throw unhandled exception', () async {
      final player = AudioPlayerService();
      final corruptSong = Song(
        id: 'corrupt_song',
        title: 'Corrupt Track',
        artist: 'Unknown',
        album: 'Unknown',
        filePath: '/non_existent/path/audio.mp3',
        duration: const Duration(seconds: 180),
        trackNumber: 1,
      );

      final ok = await player.playSong(corruptSong);
      // Fails gracefully returning false without throwing or crashing
      expect(ok, isFalse);
      expect(player.lastError, isNotNull);

      player.dispose();
    });
  });
}
