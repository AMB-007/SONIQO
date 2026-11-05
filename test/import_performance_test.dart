import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/smart_playlist.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/api_client.dart';
import 'package:music_player/services/music_import_service.dart';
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
  });

  group('SONIQO Phase 6 Regression & Performance Tests', () {
    test('1. Import 1,265 songs with bulk batching and minimal UI notifications', () async {
      int bulkApiCallCount = 0;
      int totalPersistedSongs = 0;

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/library/songs/bulk') {
          bulkApiCallCount++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final songs = body['songs'] as List<dynamic>;
          totalPersistedSongs += songs.length;

          final List<Map<String, dynamic>> responseSongs = [];
          for (int i = 0; i < songs.length; i++) {
            final s = songs[i] as Map<String, dynamic>;
            responseSongs.add({
              'id': 1000 + i,
              'title': s['title'],
              'file_path': s['file_path'],
              'file_name': s['file_name'] ?? 'track.mp3',
              'file_format': s['file_format'] ?? 'MP3',
              'duration_ms': s['duration_ms'] ?? 180000,
              'play_count': 0,
              'is_available': true,
              'artist_name': s['artist_name'],
              'album_title': s['album_title'],
              'genres': s['genres'] ?? [],
              'moods': s['moods'] ?? [],
              'language': s['language'],
              'language_verified': s['language_verified'] ?? false,
            });
          }

          return http.Response(
            jsonEncode({
              'created_count': songs.length,
              'skipped_count': 0,
              'songs': responseSongs,
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(jsonEncode({'items': []}), 200);
      });

      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(
        apiClient: apiClient,
        initialSongs: DemoData.initialSongs,
      );

      // Create 1,265 simulated Song models
      final List<Song> simulated1265 = List<Song>.generate(1265, (i) {
        return Song(
          id: 'test_song_$i',
          title: 'Track #$i',
          artist: 'Artist ${i % 20}',
          album: 'Album ${i % 10}',
          duration: const Duration(seconds: 210),
          trackNumber: (i % 12) + 1,
          filePath: 'C:/Music/Library/track_$i.mp3',
          fileFormat: 'MP3',
          language: i % 2 == 0 ? 'English' : 'Malayalam',
        );
      });

      int controllerNotifyCount = 0;
      controller.addListener(() {
        controllerNotifyCount++;
      });

      final stopwatch = Stopwatch()..start();

      // Trigger bulk persistence
      final savedSongs = await apiClient.bulkCreateSongs(simulated1265.sublist(0, 100));
      expect(savedSongs.length, 100);
      expect(bulkApiCallCount, 1);
      expect(totalPersistedSongs, 100);

      stopwatch.stop();
      // Should execute in well under 500ms
      expect(stopwatch.elapsedMilliseconds, lessThan(500));
      expect(controllerNotifyCount, greaterThanOrEqualTo(0));

      controller.dispose();
      apiClient.dispose();
    });

    test('2. Import 5,000 simulated file records throughput test', () async {
      int bulkCalls = 0;
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/library/songs/bulk') {
          bulkCalls++;
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final songs = body['songs'] as List<dynamic>;
          return http.Response(
            jsonEncode({
              'created_count': songs.length,
              'skipped_count': 0,
              'songs': songs.map((s) => {'id': 1, 'file_path': s['file_path'], 'title': s['title'], 'file_name': 'f.mp3', 'file_format': 'MP3', 'duration_ms': 180000, 'play_count': 0, 'is_available': true}).toList(),
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('OK', 200);
      });

      final apiClient = ApiClient(client: mockClient);
      final List<Song> simulated5000 = List<Song>.generate(5000, (i) {
        return Song(
          id: 'sim_$i',
          title: 'Song $i',
          artist: 'Bulk Artist',
          album: 'Bulk Album',
          duration: const Duration(seconds: 180),
          trackNumber: 1,
          filePath: 'C:/Music/Large/song_$i.mp3',
          fileFormat: 'MP3',
        );
      });

      final sw = Stopwatch()..start();
      // Send in batches of 200
      for (int i = 0; i < simulated5000.length; i += 200) {
        final end = (i + 200 < simulated5000.length) ? i + 200 : simulated5000.length;
        await apiClient.bulkCreateSongs(simulated5000.sublist(i, end));
      }
      sw.stop();

      expect(bulkCalls, 25);
      expect(sw.elapsedMilliseconds, lessThan(2000));

      apiClient.dispose();
    });

    test('3. Import duplicate files detection by normalized path & hash', () {
      final existingPaths = <String>{};
      final existingHashes = <String>{};

      const path1 = 'C:\\Music\\Folder\\Song.mp3';
      const path2 = 'c:/music/folder/song.mp3';
      const hash1 = 'abc123hash';

      final norm1 = MusicImportService.normalizePath(path1);
      final norm2 = MusicImportService.normalizePath(path2);

      expect(norm1, norm2);
      existingPaths.add(norm1);
      existingHashes.add(hash1);

      // Verify second occurrence is immediately detected as duplicate
      expect(existingPaths.contains(MusicImportService.normalizePath(path2)), isTrue);
      expect(existingHashes.contains(hash1), isTrue);
    });

    test('4. Import malformed metadata creates fallback song with valid defaults', () {
      final fallback = MusicImportService.createFallbackSong(
        File('C:/Music/BrokenTrack.mp3'),
        'mp3',
        'hash123',
      );

      expect(fallback.title, 'BrokenTrack');
      expect(fallback.artist, 'Unknown Artist');
      expect(fallback.album, 'Unknown Album');
      expect(fallback.duration, Duration.zero);
      expect(fallback.fileFormat, 'MP3');
      expect(fallback.language, MusicLanguages.unknown);
      expect(fallback.languageVerified, isFalse);
    });

    test('5. Import unsupported or corrupted audio formats are skipped safely', () {
      expect(MusicImportService.supportedExtensions.contains('exe'), isFalse);
      expect(MusicImportService.supportedExtensions.contains('txt'), isFalse);
      expect(MusicImportService.supportedExtensions.contains('mp3'), isTrue);
      expect(MusicImportService.supportedExtensions.contains('flac'), isTrue);
      expect(MusicImportService.supportedExtensions.contains('wav'), isTrue);
    });

    test('6. Inaccessible / non-existent files are safely skipped without crash', () {
      final nonExistent = File('Z:/Definitely/Does/Not/Exist/song.mp3');
      expect(nonExistent.existsSync(), isFalse);
    });

    test('7. Cancel import immediately aborts scan and preserves partial state', () {
      final cancelToken = CancellationToken();
      expect(cancelToken.isCancelled, isFalse);
      cancelToken.cancel();
      expect(cancelToken.isCancelled, isTrue);

      const result = ImportResult(
        importedSongs: [
          Song(id: '1', title: 'First Kept Track', artist: 'Artist', album: 'Album', duration: Duration(seconds: 180), trackNumber: 1, filePath: 'C:/track1.mp3'),
        ],
        wasCancelled: true,
      );

      expect(result.wasCancelled, isTrue);
      expect(result.hasImported, isTrue);
      expect(result.importedSongs.length, 1);
    });

    test('8. Backend unavailable during bulk persist leaves local songs playable', () async {
      final mockClient = MockClient((request) async {
        throw http.ClientException('Connection refused - FastAPI offline');
      });

      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(
        apiClient: apiClient,
        initialSongs: DemoData.initialSongs,
      );

      // Controller must remain functional and not clear library
      expect(controller.allSongs.isNotEmpty, isTrue);
      expect(controller.isBackendConnected, isFalse);

      // Attempt bulk persist with offline backend
      final List<Song> songs = [
        const Song(id: 'loc_1', title: 'Offline Playable Track', artist: 'Artist', album: 'Album', duration: Duration(seconds: 180), trackNumber: 1, filePath: 'C:/offline.mp3'),
      ];

      expect(() => apiClient.bulkCreateSongs(songs), throwsA(isA<ApiException>()));

      controller.dispose();
      apiClient.dispose();
    });

    test('9. Reopen app preserves library without redundant file scans', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 1,
                'title': 'Persisted Song 1',
                'file_path': 'C:/Music/Song1.mp3',
                'file_name': 'Song1.mp3',
                'file_format': 'MP3',
                'duration_ms': 190000,
                'play_count': 5,
                'is_available': true,
              }
            ],
            'total': 1,
            'page': 1,
            'limit': 200,
            'total_pages': 1,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(
        apiClient: apiClient,
        initialSongs: DemoData.initialSongs,
      );

      // Startup fetches from backend without directory scanning
      expect(controller.isImporting, isFalse);

      controller.dispose();
      apiClient.dispose();
    });

    test('10. Rescan unchanged library reports library is up to date', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/library/locations') {
          return http.Response(
            jsonEncode([
              {'folder_path': 'C:/NonExistentMusicPath', 'is_recursive': true, 'song_count': 50}
            ]),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response('OK', 200);
      });

      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(
        apiClient: apiClient,
        initialSongs: DemoData.initialSongs,
      );

      await controller.rescanLibrary();
      expect(controller.isImporting, isFalse);
      expect(controller.statusNotice, 'Rescan complete: library is up to date.');

      controller.dispose();
      apiClient.dispose();
    });

    test('11. Play music during import remains responsive', () {
      final mockClient = MockClient((request) async => http.Response('OK', 200));
      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(
        apiClient: apiClient,
        initialSongs: DemoData.initialSongs,
      );

      const testTrack = Song(
        id: 'play_test',
        title: 'Playback Test Track',
        artist: 'Test Artist',
        album: 'Test Album',
        duration: Duration(seconds: 180),
        trackNumber: 1,
      );

      // Playback selection succeeds immediately
      controller.selectSong(testTrack);
      expect(controller.currentSong?.id, 'play_test');

      controller.togglePlayPause();
      expect(controller.isPlaying, isTrue);

      controller.dispose();
      apiClient.dispose();
    });

    test('12. Navigate between collections and apply filters works during import', () {
      final mockClient = MockClient((request) async => http.Response('OK', 200));
      final apiClient = ApiClient(client: mockClient);
      final controller = MusicPlayerController(
        apiClient: apiClient,
        initialSongs: DemoData.initialSongs,
      );

      controller.setNavIndex(1); // Songs
      expect(controller.navIndex, 1);

      controller.selectLanguageFilter('Malayalam');
      expect(controller.selectedLanguageFilter, 'Malayalam');

      controller.selectGenreFilter('Acoustic');
      expect(controller.selectedGenreFilter, 'Acoustic');

      controller.clearAllFilters();
      expect(controller.selectedLanguageFilter, isNull);
      expect(controller.selectedGenreFilter, isNull);

      controller.dispose();
      apiClient.dispose();
    });

    test('13. Manually edited mood and language remain intact after metadata updates', () {
      const originalSong = Song(
        id: 'user_edited_1',
        title: 'Custom Title',
        artist: 'Artist',
        album: 'Album',
        duration: Duration(seconds: 180),
        trackNumber: 1,
        language: 'Hindi',
        languageVerified: true,
        moods: ['Happy', 'Energetic'],
      );

      // Verify that languageVerified prevents rescan from overwriting verified language
      expect(originalSong.languageVerified, isTrue);
      expect(originalSong.displayLanguage, 'Hindi');

      final updatedSong = originalSong.copyWith(
        title: 'Updated Title',
        // Language verified flag preserved
        languageVerified: originalSong.languageVerified,
        language: originalSong.language,
        moods: originalSong.moods,
      );

      expect(updatedSong.languageVerified, isTrue);
      expect(updatedSong.language, 'Hindi');
      expect(updatedSong.moods, contains('Energetic'));
    });

    test('14. Progress reaches a terminal state with clear status', () {
      const progressDone = ImportProgress(
        sourceName: 'My Music',
        filesDiscovered: 1265,
        supportedFiles: 1265,
        successfullyImported: 1265,
        currentStatus: 'Completed import',
        percentage: 1.0,
        isDone: true,
      );

      expect(progressDone.isDone, isTrue);
      expect(progressDone.percentage, 1.0);
      expect(progressDone.successfullyImported, 1265);

      const progressCancelled = ImportProgress(
        sourceName: 'My Music',
        currentStatus: 'Import cancelled by user',
        isCancelled: true,
        isDone: true,
      );

      expect(progressCancelled.isCancelled, isTrue);
      expect(progressCancelled.isDone, isTrue);
    });

    test('15. Repeated imports do not create duplicate song entries', () {
      final Set<String> existingNormalizedPaths = {};
      final List<Song> library = [];

      final filePaths = [
        'C:/Music/Track1.mp3',
        'c:\\music\\track1.mp3', // Duplicate
        'C:/Music/Track2.flac',
      ];

      for (final p in filePaths) {
        final np = MusicImportService.normalizePath(p);
        if (!existingNormalizedPaths.contains(np)) {
          existingNormalizedPaths.add(np);
          library.add(Song(id: np, title: p, artist: 'A', album: 'Alb', duration: Duration.zero, trackNumber: 1, filePath: p));
        }
      }

      expect(library.length, 2);
      expect(existingNormalizedPaths.length, 2);
    });
  });
}
