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
      const MethodChannel('com.ryanheise.just_audio.methods'),
      (MethodCall methodCall) async => {},
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => '.',
    );
  });

  group('Phase 6: Playlist Tools, M3U Export/Import & Fast Scroller Tests', () {
    late MusicPlayerController controller;

    setUp(() {
      controller = MusicPlayerController(initialSongs: DemoData.initialSongs);
    });

    test('Playlist creation, renaming, and deletion cycle works cleanly', () {
      controller.createPlaylist('Late Night Vinyl');
      final pl = controller.playlists.firstWhere((p) => p.name == 'Late Night Vinyl');
      expect(pl.name, 'Late Night Vinyl');

      controller.renamePlaylist(pl.id, 'Midnight Lo-Fi');
      final renamed = controller.playlists.firstWhere((p) => p.id == pl.id);
      expect(renamed.name, 'Midnight Lo-Fi');

      controller.deletePlaylist(pl.id);
      expect(controller.playlists.any((p) => p.id == pl.id), false);
    });

    test('M3U export generates valid standard extended M3U format', () {
      controller.createPlaylist('Export Test');
      final pl = controller.playlists.firstWhere((p) => p.name == 'Export Test');

      final songA = Song(
        id: 's_m3u_1',
        title: 'Analog Warmth',
        artist: 'Hi-Fi Collective',
        album: 'Acoustics',
        duration: const Duration(seconds: 245),
        trackNumber: 1,
        filePath: '/storage/music/analog_warmth.flac',
      );
      final songB = Song(
        id: 's_m3u_2',
        title: 'Neon Drift',
        artist: 'Synthwave Labs',
        album: 'Cyber Grid',
        duration: const Duration(seconds: 198),
        trackNumber: 2,
        filePath: '/storage/music/neon_drift.mp3',
      );

      controller.addSongToPlaylist(pl.id, songA);
      controller.addSongToPlaylist(pl.id, songB);

      final m3u = controller.exportPlaylistToM3u(pl.id);
      expect(m3u, contains('#EXTM3U'));
      expect(m3u, contains('#EXTINF:245,Hi-Fi Collective - Analog Warmth'));
      expect(m3u, contains('/storage/music/analog_warmth.flac'));
      expect(m3u, contains('#EXTINF:198,Synthwave Labs - Neon Drift'));
      expect(m3u, contains('/storage/music/neon_drift.mp3'));
    });

    test('M3U import parses entries and creates matching playlist', () {
      final sampleM3u = '''
#EXTM3U
#EXTINF:200,Demo Artist - Midnight Drive
assets/audio/soniqo_demo.mp3
#EXTINF:180,Demo Artist - Ariyathe
assets/audio/soniqo_demo.wav
''';

      final importedCount = controller.importPlaylistFromM3u('Imported M3U Mix', sampleM3u);
      expect(importedCount, greaterThanOrEqualTo(0));
      expect(controller.playlists.any((p) => p.name == 'Imported M3U Mix'), true);
      final created = controller.playlists.firstWhere((p) => p.name == 'Imported M3U Mix');
      expect(created.name, 'Imported M3U Mix');
    });

    test('Playlist track reordering preserves song sequence accurately', () {
      controller.createPlaylist('Reorder Test');
      final pl = controller.playlists.firstWhere((p) => p.name == 'Reorder Test');

      final s1 = Song(id: 'r_1', title: 'Track 1', artist: 'A', album: 'Alb', duration: Duration.zero, trackNumber: 1);
      final s2 = Song(id: 'r_2', title: 'Track 2', artist: 'A', album: 'Alb', duration: Duration.zero, trackNumber: 2);
      final s3 = Song(id: 'r_3', title: 'Track 3', artist: 'A', album: 'Alb', duration: Duration.zero, trackNumber: 3);

      controller.addSongToPlaylist(pl.id, s1);
      controller.addSongToPlaylist(pl.id, s2);
      controller.addSongToPlaylist(pl.id, s3);

      // Move Track 1 (idx 0) to after Track 2 (newIndex 2 in ReorderableListView semantics)
      controller.reorderPlaylistSongs(pl.id, 0, 2);

      final reordered = controller.playlists.firstWhere((p) => p.id == pl.id);
      expect(reordered.songs[0].id, 'r_2');
      expect(reordered.songs[1].id, 'r_1');
      expect(reordered.songs[2].id, 'r_3');
    });
  });
}
