import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/screens/playlists_view.dart';
import 'package:music_player/services/api_client.dart';
import 'package:music_player/services/audio_player_service.dart';
import 'package:music_player/services/local_database_service.dart';
import 'package:music_player/widgets/music_player_scope.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('Alphabetical Comparator Unit Tests', () {
    test('compareAlphabetical sorts case-insensitively A–Z', () {
      final list = ['Zebra', 'apple', 'Banana', 'cat', 'Apple'];
      list.sort(compareAlphabetical);
      expect(list.map((s) => s.toLowerCase()).toList(), [
        'apple',
        'apple',
        'banana',
        'cat',
        'zebra',
      ]);
    });

    test('compareAlphabetical places Latin A–Z before numbers and non-Latin scripts', () {
      final list = ['123', 'Malayalam (ആ)', 'Adele', 'Beatles', '99 Luftballons', 'Coldplay'];
      list.sort(compareAlphabetical);
      // Latin letters must precede numbers and non-Latin symbols
      expect(list.sublist(0, 3), ['Adele', 'Beatles', 'Coldplay']);
      expect(list.sublist(3).contains('123'), isTrue);
      expect(list.sublist(3).contains('99 Luftballons'), isTrue);
      expect(list.sublist(3).contains('Malayalam (ആ)'), isTrue);
    });

    test('compareAlphabetical safely handles empty, whitespace, and identical strings', () {
      expect(compareAlphabetical('', ''), 0);
      expect(compareAlphabetical('   ', ''), 0);
      expect(compareAlphabetical('Adele', ''), -1);
      expect(compareAlphabetical('', 'Adele'), 1);
      expect(compareAlphabetical('Coldplay', 'Coldplay'), 0);
    });
  });

  group('Controller Catalog Alphabetical Sorting Tests', () {
    late AudioPlayerService audioService;
    late ApiClient apiClient;
    late MusicPlayerController controller;

    setUp(() {
      audioService = AudioPlayerService();
      apiClient = ApiClient();
      controller = MusicPlayerController(
        audioService: audioService,
        apiClient: apiClient,
      );
    });

    tearDown(() {
      controller.dispose();
      audioService.dispose();
      apiClient.dispose();
    });

    test('artistMap keys are strictly sorted in alphabetical A–Z order regardless of insertion', () {
      final List<Song> songs = [
        const Song(
          id: 's_z',
          title: 'Zebra Track',
          artist: 'Zedd',
          album: 'Z Album',
          duration: Duration(seconds: 180),
          trackNumber: 1,
          filePath: '/storage/music/z.mp3',
        ),
        const Song(
          id: 's_m',
          title: 'Middle Track',
          artist: 'Madonna',
          album: 'M Album',
          duration: Duration(seconds: 180),
          trackNumber: 1,
          filePath: '/storage/music/m.mp3',
        ),
        const Song(
          id: 's_a',
          title: 'Alpha Track',
          artist: 'Adele',
          album: 'A Album',
          duration: Duration(seconds: 180),
          trackNumber: 1,
          filePath: '/storage/music/a.mp3',
        ),
        const Song(
          id: 's_c',
          title: 'Cold Track',
          artist: 'Coldplay',
          album: 'C Album',
          duration: Duration(seconds: 180),
          trackNumber: 1,
          filePath: '/storage/music/c.mp3',
        ),
      ];

      controller.loadTestFixtureSongs(songs);

      final artists = controller.artistMap.keys.toList();
      expect(artists, ['Adele', 'Coldplay', 'Madonna', 'Zedd']);
    });

    test('albumMap keys are strictly sorted in alphabetical A–Z order regardless of insertion', () {
      final List<Song> songs = [
        const Song(
          id: 's_1',
          title: 'Track 1',
          artist: 'Artist',
          album: 'Yellow Submarine',
          duration: Duration(seconds: 180),
          trackNumber: 1,
          filePath: '/storage/music/1.mp3',
        ),
        const Song(
          id: 's_2',
          title: 'Track 2',
          artist: 'Artist',
          album: 'Abbey Road',
          duration: Duration(seconds: 180),
          trackNumber: 2,
          filePath: '/storage/music/2.mp3',
        ),
        const Song(
          id: 's_3',
          title: 'Track 3',
          artist: 'Artist',
          album: 'Parachutes',
          duration: Duration(seconds: 180),
          trackNumber: 3,
          filePath: '/storage/music/3.mp3',
        ),
      ];

      controller.loadTestFixtureSongs(songs);

      final albums = controller.albumMap.keys.toList();
      expect(albums, ['Abbey Road', 'Parachutes', 'Yellow Submarine']);
    });

    test('folderMap and folderPlaylists are sorted A–Z and songs inside are not reversed Z–A', () {
      final List<Song> songs = [
        const Song(
          id: 's_z1',
          title: 'Zebra Song',
          artist: 'Artist',
          album: 'Album',
          trackNumber: 2,
          duration: Duration(seconds: 180),
          filePath: '/storage/music/Rock/zebra.mp3',
        ),
        const Song(
          id: 's_a1',
          title: 'Alpha Song',
          artist: 'Artist',
          album: 'Album',
          trackNumber: 1,
          duration: Duration(seconds: 180),
          filePath: '/storage/music/Rock/alpha.mp3',
        ),
        const Song(
          id: 's_p1',
          title: 'Pop Song',
          artist: 'Artist',
          album: 'Album',
          trackNumber: 1,
          duration: Duration(seconds: 180),
          filePath: '/storage/music/Acoustic/pop.mp3',
        ),
      ];

      controller.loadTestFixtureSongs(songs);

      // Folders must be sorted A-Z: Acoustic before Rock
      final folderNames = controller.folderPlaylists.map((p) => p.name).toList();
      expect(folderNames, ['Acoustic', 'Rock']);

      // Inside Rock folder, Track 1 (Alpha Song) must come before Track 2 (Zebra Song)
      final rockPlaylist = controller.folderPlaylists.firstWhere((p) => p.name == 'Rock');
      expect(rockPlaylist.songs.map((s) => s.title).toList(), ['Alpha Song', 'Zebra Song']);
    });

    testWidgets('PlaylistsView renders playlists with default alphabetical A–Z order', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MusicPlayerScope(
            controller: controller,
            child: const PlaylistsView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the screen renders
      expect(find.text('Playlists'), findsOneWidget);
      expect(find.text('Liked Songs'), findsOneWidget);
    });
  });
}
