import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/services/audio_player_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Phase 7: Experimental Crossfade & Dual Mixer Pipeline Tests', () {
    test('AudioPlayerService crossfade defaults to 0 and clamps to [0, 12]', () {
      final player = AudioPlayerService();

      expect(player.crossfadeSeconds, equals(0));

      player.setCrossfadeSeconds(5);
      expect(player.crossfadeSeconds, equals(5));

      player.setCrossfadeSeconds(20);
      expect(player.crossfadeSeconds, equals(12));

      player.setCrossfadeSeconds(-3);
      expect(player.crossfadeSeconds, equals(0));

      player.dispose();
    });

    test('MusicPlayerController updates crossfade seconds and syncs with player', () {
      final controller = MusicPlayerController();

      expect(controller.crossfadeSeconds, equals(0));

      controller.setCrossfadeSeconds(4);
      expect(controller.crossfadeSeconds, equals(4));

      controller.setCrossfadeSeconds(0);
      expect(controller.crossfadeSeconds, equals(0));

      controller.dispose();
    });
  });
}

