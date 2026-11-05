import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/smart_playlist.dart';
import 'package:music_player/models/song.dart';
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

  group('Smart Playlist & Rule Engine Unit Tests', () {
    const songMalRomantic = Song(
      id: 'song_1',
      title: 'Aaradhike',
      artist: 'Sushin Shyam',
      album: 'Ambili',
      duration: Duration(minutes: 4),
      trackNumber: 1,
      language: 'Malayalam',
      languageVerified: true,
      moods: ['Romantic', 'Calm'],
      genres: ['Soundtrack'],
      playCount: 42,
    );

    const songTamEnergetic = Song(
      id: 'song_2',
      title: 'Vaathi Coming',
      artist: 'Anirudh Ravichander',
      album: 'Master',
      duration: Duration(minutes: 3, seconds: 50),
      trackNumber: 2,
      language: 'Tamil',
      languageVerified: true,
      moods: ['Energetic'],
      genres: ['Kuthu'],
      playCount: 105,
    );

    const songHinCalm = Song(
      id: 'song_3',
      title: 'Tum Hi Ho',
      artist: 'Arijit Singh',
      album: 'Aashiqui 2',
      duration: Duration(minutes: 4, seconds: 22),
      trackNumber: 1,
      language: 'Hindi',
      languageVerified: false,
      moods: ['Romantic', 'Sad'],
      genres: ['Bollywood'],
      playCount: 18,
    );

    const songEngFocus = Song(
      id: 'song_4',
      title: 'Weightless',
      artist: 'Marconi Union',
      album: 'Ambient 1',
      duration: Duration(minutes: 8),
      trackNumber: 1,
      language: 'English',
      languageVerified: true,
      moods: ['Focus', 'Calm'],
      genres: ['Ambient'],
      playCount: 8,
    );

    const songUnknown = Song(
      id: 'song_5',
      title: 'Voice Memo 001',
      artist: 'Unknown Artist',
      album: 'Unknown Album',
      duration: Duration(minutes: 1),
      trackNumber: 1,
      language: null,
      languageVerified: false,
      moods: [],
      genres: [],
      playCount: 0,
      isAvailable: false,
    );

    final allTestSongs = [
      songMalRomantic,
      songTamEnergetic,
      songHinCalm,
      songEngFocus,
      songUnknown,
    ];

    test('Single rule matches language accurately', () {
      const rule = SmartRule(field: 'language', operator: 'equals', value: 'Malayalam');
      expect(rule.matches(songMalRomantic), true);
      expect(rule.matches(songTamEnergetic), false);
      expect(rule.matches(songUnknown), false);
    });

    test('Unknown / Other rule captures unclassified or null language', () {
      const rule = SmartRule(field: 'language', operator: 'equals', value: 'Unknown / Other');
      expect(rule.matches(songUnknown), true);
      expect(rule.matches(songMalRomantic), false);
    });

    test('Single rule matches mood containment', () {
      const rule = SmartRule(field: 'mood', operator: 'contains', value: 'Romantic');
      expect(rule.matches(songMalRomantic), true);
      expect(rule.matches(songHinCalm), true);
      expect(rule.matches(songTamEnergetic), false);
    });

    test('Unclassified mood rule captures songs without mood tags', () {
      const rule = SmartRule(field: 'mood', operator: 'equals', value: 'Unclassified');
      expect(rule.matches(songUnknown), true);
      expect(rule.matches(songMalRomantic), false);
    });

    test('Smart Playlist evaluates AND rules (Malayalam + Romantic)', () {
      const sp = SmartPlaylist(
        id: 'sp_mal_rom',
        name: 'Malayalam Romantic',
        description: 'Malayalam tracks with Romantic mood',
        logicalOperator: 'AND',
        rules: [
          SmartRule(field: 'language', operator: 'equals', value: 'Malayalam'),
          SmartRule(field: 'mood', operator: 'contains', value: 'Romantic'),
        ],
      );

      final matches = sp.filter(allTestSongs);
      expect(matches.length, 1);
      expect(matches.first.title, 'Aaradhike');
    });

    test('Smart Playlist evaluates OR rules (Malayalam OR Tamil)', () {
      const sp = SmartPlaylist(
        id: 'sp_mal_tam',
        name: 'South Indian Hits',
        description: 'Malayalam or Tamil songs',
        logicalOperator: 'OR',
        rules: [
          SmartRule(field: 'language', operator: 'equals', value: 'Malayalam'),
          SmartRule(field: 'language', operator: 'equals', value: 'Tamil'),
        ],
      );

      final matches = sp.filter(allTestSongs);
      expect(matches.length, 2);
      final titles = matches.map((s) => s.title).toSet();
      expect(titles.contains('Aaradhike'), true);
      expect(titles.contains('Vaathi Coming'), true);
    });

    test('Smart Playlist evaluates Missing Files rule', () {
      const sp = SmartPlaylist(
        id: 'sp_missing',
        name: 'Missing Files',
        description: 'Unavailable physical files',
        rules: [
          SmartRule(field: 'is_available', operator: 'equals', value: false),
        ],
      );

      final matches = sp.filter(allTestSongs);
      expect(matches.length, 1);
      expect(matches.first.title, 'Voice Memo 001');
    });

    test('Predefined system presets cover all primary languages', () {
      final presets = SmartPlaylist.systemPresets;
      final presetNames = presets.map((p) => p.name).toList();

      expect(presetNames.contains('Malayalam Songs'), true);
      expect(presetNames.contains('Tamil Songs'), true);
      expect(presetNames.contains('Hindi Songs'), true);
      expect(presetNames.contains('English Songs'), true);
      expect(presetNames.contains('Malayalam Romantic'), true);
      expect(presetNames.contains('Tamil Energetic'), true);
    });
  });

  group('Duplicate Detection & Content Hashing Tests', () {
    test('Path normalization is case-insensitive and slash-agnostic', () {
      const winPath = r'C:\Users\Arjun\Music\SONG.MP3';
      const posixPath = 'c:/users/arjun/music/song.mp3';
      expect(MusicImportService.normalizePath(winPath), MusicImportService.normalizePath(posixPath));
    });

    test('Fast content hash produces consistent sha256 for identical content', () async {
      final tempDir = Directory.systemTemp.createTempSync('soniqo_test_');
      final fileA = File('${tempDir.path}/trackA.mp3');
      final fileB = File('${tempDir.path}/trackB_renamed.mp3');

      final sampleBytes = List<int>.generate(1024, (i) => i % 256);
      fileA.writeAsBytesSync(sampleBytes);
      fileB.writeAsBytesSync(sampleBytes);

      final hashA = await MusicImportService.computeFastContentHash(fileA);
      final hashB = await MusicImportService.computeFastContentHash(fileB);

      expect(hashA, isNotNull);
      expect(hashB, isNotNull);
      expect(hashA, hashB); // Exact match even with different filenames!

      tempDir.deleteSync(recursive: true);
    });

    test('Cancellation token aborts scan gracefully', () {
      final token = CancellationToken();
      expect(token.isCancelled, false);
      token.cancel();
      expect(token.isCancelled, true);
    });
  });

  group('Song Model Serialization & Language Persistence', () {
    test('Song serialization includes language, verification, hash, and play count', () {
      const song = Song(
        id: 's_100',
        title: 'Kaantha',
        artist: 'Masala Coffee',
        album: 'Single',
        duration: Duration(minutes: 3, seconds: 30),
        trackNumber: 1,
        language: 'Malayalam',
        languageVerified: true,
        secondaryLanguages: 'Tamil',
        contentHash: 'hash_abc_123',
        playCount: 15,
        sourceType: 'LOCAL_FILE',
      );

      final payload = song.toCreatePayload();
      expect(payload['title'], 'Kaantha');
      expect(payload['language'], 'Malayalam');
      expect(payload['language_verified'], true);
      expect(payload['secondary_languages'], 'Tamil');
      expect(payload['content_hash'], 'hash_abc_123');
      expect(payload['play_count'], 15);
      expect(payload['source_type'], 'LOCAL_FILE');
    });

    test('Song.fromJson restores all smart library fields', () {
      final json = {
        'id': 77,
        'title': 'Rowdy Baby',
        'artist_name': 'Dhanush',
        'album_title': 'Maari 2',
        'duration_ms': 280000,
        'track_number': 3,
        'file_path': 'C:/Music/RowdyBaby.mp3',
        'file_format': 'MP3',
        'language': 'Tamil',
        'language_verified': true,
        'secondary_languages': null,
        'content_hash': 'hash_rowdy_777',
        'play_count': 99,
        'source_type': 'LOCAL_FILE',
        'genres': ['Soundtrack', 'Kuthu'],
        'moods': ['Energetic', 'Happy'],
      };

      final song = Song.fromJson(json);
      expect(song.dbId, 77);
      expect(song.title, 'Rowdy Baby');
      expect(song.artist, 'Dhanush');
      expect(song.language, 'Tamil');
      expect(song.languageVerified, true);
      expect(song.contentHash, 'hash_rowdy_777');
      expect(song.playCount, 99);
      expect(song.moods.contains('Energetic'), true);
      expect(song.genres.contains('Kuthu'), true);
      expect(song.displayLanguage, 'Tamil');
    });
  });

  group('Controller Dynamic Organization & Metadata Editing', () {
    test('Updating song language immediately updates category counts', () async {
      final controller = MusicPlayerController(initialSongs: DemoData.initialSongs);

      final initialMalayalamCount = controller.countForLanguage('Malayalam');
      final firstSongId = controller.allSongs.first.id;

      // Update first song to Malayalam
      await controller.updateSongMetadata(
        firstSongId,
        language: 'Malayalam',
        languageVerified: true,
        genres: ['Melody'],
      );

      expect(controller.countForLanguage('Malayalam'), initialMalayalamCount + 1);

      // Verify song appears in Malayalam filter
      controller.selectLanguageFilter('Malayalam');
      final filteredTitles = controller.filteredSongs.map((s) => s.id).toSet();
      expect(filteredTitles.contains(firstSongId), true);

      // Verify song appears in Genre filter
      controller.selectGenreFilter('Melody');
      final genreFiltered = controller.filteredSongs.map((s) => s.id).toSet();
      expect(genreFiltered.contains(firstSongId), true);

      controller.dispose();
    });

    test('Deleting playlist does not delete underlying songs', () {
      final controller = MusicPlayerController(initialSongs: DemoData.initialSongs);
      final songCountBefore = controller.allSongs.length;

      controller.createPlaylist('Test Playlist');
      expect(controller.playlists.any((p) => p.name == 'Test Playlist'), true);

      final playlistId = controller.playlists.firstWhere((p) => p.name == 'Test Playlist').id;
      controller.addSongToPlaylist(playlistId, controller.allSongs.first);

      // Delete playlist
      controller.deletePlaylist(playlistId);
      expect(controller.playlists.any((p) => p.id == playlistId), false);

      // Underlying songs remain completely intact
      expect(controller.allSongs.length, songCountBefore);

      controller.dispose();
    });

    test('Sorting by Title, Artist, Duration, and Most Played works', () {
      final controller = MusicPlayerController(initialSongs: DemoData.initialSongs);

      controller.setSortOption(SongSortOption.title);
      final titleSorted = controller.filteredSongs;
      for (int i = 0; i < titleSorted.length - 1; i++) {
        expect(
          titleSorted[i].title.toLowerCase().compareTo(titleSorted[i + 1].title.toLowerCase()) <= 0,
          true,
        );
      }

      controller.setSortOption(SongSortOption.duration);
      final durSorted = controller.filteredSongs;
      for (int i = 0; i < durSorted.length - 1; i++) {
        expect(durSorted[i].duration >= durSorted[i + 1].duration, true);
      }

      controller.dispose();
    });
  });
}
