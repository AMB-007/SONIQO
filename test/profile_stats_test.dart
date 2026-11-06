import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/audio_player_service.dart';
import 'package:music_player/services/local_database_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Part 4: Profile Stats & Single Source of Truth Tests', () {
    test('Stats compute accurately from in-memory controller and reflect dynamic changes', () async {
      final db = LocalDatabaseService.instance;

      final audioService = AudioPlayerService();
      final song1 = const Song(
        id: 'stat_1',
        title: 'Track One',
        artist: 'Artist A',
        album: 'Album X',
        filePath: '/music/folderA/track1.mp3',
        duration: Duration(seconds: 180),
        trackNumber: 1,
      );
      final song2 = const Song(
        id: 'stat_2',
        title: 'Track Two',
        artist: 'Artist B',
        album: 'Album Y',
        filePath: '/music/folderA/track2.mp3',
        duration: Duration(seconds: 210),
        trackNumber: 2,
      );
      final song3 = const Song(
        id: 'stat_3',
        title: 'Track Three',
        artist: 'Artist A',
        album: 'Album X',
        filePath: '/music/folderB/track3.mp3',
        duration: Duration(seconds: 240),
        trackNumber: 3,
      );

      final controller = MusicPlayerController(
        audioService: audioService,
        localDb: db,
        initialSongs: [song1, song2, song3],
      );

      // Verify song counts
      expect(controller.totalSongsCount, 3);
      expect(controller.totalArtistsCount, 2); // Artist A and Artist B
      expect(controller.totalAlbumsCount, 2); // Album X and Album Y

      // Initially no favorites
      expect(controller.totalFavoritesCount, 0);

      // Toggling favorite on song1 updates totalFavoritesCount dynamically
      controller.toggleFavorite('stat_1');
      expect(controller.totalFavoritesCount, 1);
      expect(controller.isFavorite('stat_1'), isTrue);

      // Toggling favorite on song2 updates totalFavoritesCount dynamically
      controller.toggleFavorite('stat_2');
      expect(controller.totalFavoritesCount, 2);
      expect(controller.isFavorite('stat_2'), isTrue);

      // Verify folder playlists generated dynamically from paths folderA and folderB
      expect(controller.totalFolderPlaylistsCount, 2);

      // Add a custom user playlist
      controller.createPlaylist('My Custom Mix');
      final plId = controller.playlists.first.id;
      controller.addSongToPlaylist(plId, song1);
      controller.addSongToPlaylist(plId, song2);

      expect(controller.totalUserPlaylistsCount, 1);
      // Total playlists count includes both user playlists and folder playlists
      expect(controller.totalPlaylistsCount, 3); // 1 user + 2 folder

      // Liked songs playlist is pinned system playlist
      expect(controller.likedSongsPlaylist.songs.length, 2);

      controller.dispose();
      audioService.dispose();
    });
  });
}
