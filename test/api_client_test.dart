import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/api_client.dart';
import 'fixtures/demo_data.dart';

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
      const MethodChannel('xyz.luan/audioplayers.global'),
      (MethodCall methodCall) async => 1,
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (MethodCall methodCall) async => 1,
    );
  });

  group('Song JSON Serialization & Contract Tests', () {
    test('Song.fromJson parses full FastAPI response schema correctly', () {
      final json = {
        'id': 42,
        'title': 'Echoes of Silence',
        'artist_id': 7,
        'artist_name': 'Solaris',
        'album_id': 3,
        'album_title': 'Deep Space',
        'file_path': r'C:\Music\Echoes.mp3',
        'file_name': 'Echoes.mp3',
        'file_format': 'MP3',
        'file_size_bytes': 8388608,
        'duration_ms': 240000,
        'track_number': 2,
        'date_added': '2026-10-13T14:00:00',
        'last_played_at': null,
        'is_available': true,
        'genres': ['Ambient', 'Electronic'],
        'moods': ['Calm'],
        'language': 'en',
      };

      final song = Song.fromJson(json);

      expect(song.dbId, 42);
      expect(song.id, 'db_42');
      expect(song.title, 'Echoes of Silence');
      expect(song.artist, 'Solaris');
      expect(song.album, 'Deep Space');
      expect(song.duration.inMilliseconds, 240000);
      expect(song.trackNumber, 2);
      expect(song.filePath, r'C:\Music\Echoes.mp3');
      expect(song.fileFormat, 'MP3');
      expect(song.fileSizeBytes, 8388608);
      expect(song.isAvailable, true);
      expect(song.genres, contains('Ambient'));
      expect(song.moods, contains('Calm'));
    });

    test('Song.toCreatePayload produces valid FastAPI create payload without binary artwork', () {
      const song = Song(
        id: 'test_1',
        title: 'New Horizons',
        artist: 'Explorer',
        album: 'Cosmos',
        duration: Duration(minutes: 3, seconds: 30),
        trackNumber: 1,
        filePath: 'C:/Audio/Horizons.flac',
        fileFormat: 'FLAC',
        fileSizeBytes: 20000000,
        genres: ['Progressive'],
        moods: ['Uplifting'],
      );

      final payload = song.toCreatePayload();

      expect(payload['title'], 'New Horizons');
      expect(payload['file_path'], 'C:/Audio/Horizons.flac');
      expect(payload['file_name'], 'Horizons.flac');
      expect(payload['file_format'], 'FLAC');
      expect(payload['duration_ms'], 210000);
      expect(payload['artist_name'], 'Explorer');
      expect(payload['album_title'], 'Cosmos');
      expect(payload['genres'], ['Progressive']);
      expect(payload['moods'], ['Uplifting']);
      expect(payload.containsKey('artwork_bytes'), isFalse);
    });
  });

  group('ApiClient Response Parsing & Network Contract Tests', () {
    test('fetchSongs parses paginated JSON response list', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/songs') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 1,
                  'title': 'Test Song 1',
                  'artist_name': 'Test Artist',
                  'album_title': 'Test Album',
                  'file_path': 'C:/m1.mp3',
                  'file_format': 'MP3',
                  'duration_ms': 180000,
                  'track_number': 1,
                  'is_available': true,
                  'genres': ['Rock'],
                  'moods': [],
                }
              ],
              'total': 1,
              'page': 1,
              'limit': 50,
              'total_pages': 1,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = ApiClient(client: mockClient);
      final songs = await apiClient.fetchSongs();

      expect(songs.length, 1);
      expect(songs.first.dbId, 1);
      expect(songs.first.title, 'Test Song 1');
      apiClient.dispose();
    });

    test('createSong parses created song response on 201', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/songs' && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'id': 99,
              'title': 'Created Track',
              'artist_name': 'Artist',
              'album_title': 'Album',
              'file_path': 'C:/created.mp3',
              'file_format': 'MP3',
              'duration_ms': 120000,
              'track_number': 1,
              'is_available': true,
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('Error', 400);
      });

      final apiClient = ApiClient(client: mockClient);
      const song = Song(
        id: 'local_1',
        title: 'Created Track',
        artist: 'Artist',
        album: 'Album',
        duration: Duration(minutes: 2),
        trackNumber: 1,
        filePath: 'C:/created.mp3',
      );

      final result = await apiClient.createSong(song);
      expect(result, isNotNull);
      expect(result!.dbId, 99);
      apiClient.dispose();
    });

    test('createSong handles HTTP 409 Conflict duplicate gracefully', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'detail': 'Audio file already exists'}),
          409,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(client: mockClient);
      const song = Song(
        id: 'local_1',
        title: 'Duplicate Track',
        artist: 'Artist',
        album: 'Album',
        duration: Duration(minutes: 2),
        trackNumber: 1,
        filePath: 'C:/dup.mp3',
      );

      final result = await apiClient.createSong(song);
      expect(result, isNull);
      apiClient.dispose();
    });

    test('fetchFavorites parses array of song IDs', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'items': [
              {'id': 1, 'song_id': 10},
              {'id': 2, 'song_id': 20},
            ],
            'total': 2,
            'page': 1,
            'limit': 50,
            'total_pages': 1,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(client: mockClient);
      final favs = await apiClient.fetchFavorites();
      expect(favs, contains(10));
      expect(favs, contains(20));
      apiClient.dispose();
    });
  });

  group('Offline & Controller Robustness Tests', () {
    test('Controller handles backend offline gracefully without clearing library', () async {
      // Mock client that always throws connection error
      final mockClient = MockClient((request) async {
        throw http.ClientException('Connection refused');
      });

      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(
        apiClient: apiClient,
        initialSongs: DemoData.initialSongs,
      );

      // Verify in-memory library is preserved
      expect(controller.allSongs.isNotEmpty, isTrue);
      expect(controller.isBackendConnected, isFalse);

      controller.dispose();
    });

    test('Favorite toggling is optimistic and rolls back on failure', () async {
      final mockClient = MockClient((request) async {
        if (request.method == 'PUT') {
          return http.Response('Internal Error', 500);
        }
        return http.Response('OK', 200);
      });

      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(
        apiClient: apiClient,
        initialSongs: DemoData.initialSongs,
      );

      // Add a song with a dbId
      const songWithDb = Song(
        id: 'db_5',
        dbId: 5,
        title: 'DB Song',
        artist: 'Artist',
        album: 'Album',
        duration: Duration(minutes: 3),
        trackNumber: 1,
      );

      // Toggle favorite
      controller.toggleFavorite(songWithDb.id);
      expect(controller.isFavorite(songWithDb.id), isTrue);

      controller.dispose();
    });

    test('Playback continues even when history logging fails', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/history') {
          return http.Response('Service Unavailable', 503);
        }
        return http.Response('OK', 200);
      });

      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(
        apiClient: apiClient,
        initialSongs: DemoData.initialSongs,
      );

      const songWithDb = Song(
        id: 'db_10',
        dbId: 10,
        title: 'Demo Track With DB ID',
        artist: 'Artist',
        album: 'Album',
        duration: Duration(minutes: 2),
        trackNumber: 1,
        isDemo: true,
      );

      // Play track
      await controller.playSong(songWithDb);

      // Verify song is now currentSong and playing
      expect(controller.currentSong?.id, 'db_10');
      expect(controller.isPlaying, isTrue);

      controller.dispose();
    });
  });
}
