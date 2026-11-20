import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/artwork_cache_service.dart';
import 'package:music_player/services/artwork_regeneration_service.dart';
import 'package:music_player/services/local_database_service.dart';
import 'package:music_player/widgets/premium_components.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory testTempDir;
  late Directory persistentArtDir;
  late Database inMemoryDb;

  setUpAll(() async {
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
            return {'duration': 180000000};
          default:
            return {};
        }
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => '.',
    );
  });

  setUp(() async {
    ArtworkRegenerationService.instance.resetForTesting();
    testTempDir = await Directory.systemTemp.createTemp('soniqo_art_persist_test_');
    persistentArtDir = Directory('${testTempDir.path}${Platform.pathSeparator}soniqo_persistent_artwork');
    persistentArtDir.createSync(recursive: true);
    ArtworkCacheService.setExplicitCacheDirectory(persistentArtDir.path);

    inMemoryDb = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS songs (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        artist TEXT NOT NULL,
        album TEXT NOT NULL,
        file_path TEXT NOT NULL,
        normalized_path TEXT NOT NULL UNIQUE,
        file_name TEXT NOT NULL,
        file_format TEXT NOT NULL,
        file_size_bytes INTEGER,
        duration_ms INTEGER NOT NULL DEFAULT 0,
        track_number INTEGER NOT NULL DEFAULT 1,
        date_added INTEGER NOT NULL,
        last_played_at INTEGER,
        is_favorite INTEGER NOT NULL DEFAULT 0,
        is_available INTEGER NOT NULL DEFAULT 1,
        artwork_path TEXT,
        language TEXT,
        language_verified INTEGER NOT NULL DEFAULT 0,
        secondary_languages TEXT,
        content_hash TEXT,
        play_count INTEGER NOT NULL DEFAULT 0,
        source_type TEXT NOT NULL DEFAULT 'LOCAL_FILE',
        genres_csv TEXT,
        moods_csv TEXT
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS artwork_records (
        art_key TEXT PRIMARY KEY,
        state TEXT NOT NULL DEFAULT 'none',
        file_path TEXT,
        size_bytes INTEGER NOT NULL DEFAULT 0,
        last_checked_at INTEGER NOT NULL DEFAULT 0,
        retry_count INTEGER NOT NULL DEFAULT 0,
        next_retry_at INTEGER NOT NULL DEFAULT 0
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS playlists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        created_at INTEGER NOT NULL
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS playlist_songs (
        playlist_id TEXT NOT NULL,
        song_id TEXT NOT NULL,
        position INTEGER NOT NULL,
        PRIMARY KEY (playlist_id, song_id)
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS excluded_songs (
        normalized_path TEXT PRIMARY KEY,
        content_hash TEXT,
        excluded_at INTEGER NOT NULL
      );
    ''');

    LocalDatabaseService.instance.setDatabaseForTesting(inMemoryDb);
  });

  tearDown(() async {
    ArtworkRegenerationService.instance.cancel();
    await inMemoryDb.close();
    if (testTempDir.existsSync()) {
      try {
        testTempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('Part A: Artwork Persistence & Regeneration Engine', () {
    test('ArtworkRecord CRUD operations in LocalDatabaseService operate correctly', () async {
      final db = LocalDatabaseService.instance;

      final record = ArtworkRecord(
        artKey: 'song_test_1',
        state: 'extracted',
        filePath: '/mock/path/art_1.jpg',
        sizeBytes: 4096,
        lastCheckedAt: 123456789,
        retryCount: 0,
        nextRetryAt: 0,
      );

      await db.upsertArtworkRecord(record);

      final fetched = await db.getArtworkRecord('song_test_1');
      expect(fetched, isNotNull);
      expect(fetched!.artKey, equals('song_test_1'));
      expect(fetched.state, equals('extracted'));
      expect(fetched.filePath, equals('/mock/path/art_1.jpg'));
      expect(fetched.sizeBytes, equals(4096));

      // Test all records map
      final all = await db.getAllArtworkRecords();
      expect(all.containsKey('song_test_1'), isTrue);

      // Test clear
      await db.clearAllArtworkRecords();
      final afterClear = await db.getAllArtworkRecords();
      expect(afterClear.isEmpty, isTrue);
    });

    test('Artwork files in persistent directory survive simulated cache wipe and regenerate', () async {
      // 1. Create a dummy audio file and local cover art in folder
      final songFile = File('${testTempDir.path}${Platform.pathSeparator}test_song.mp3');
      await songFile.writeAsString('mock_audio_data');

      // Create a valid dummy JPEG in folder as cover.jpg
      final validJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46]);
      final folderCover = File('${testTempDir.path}${Platform.pathSeparator}cover.jpg');
      await folderCover.writeAsBytes(validJpeg, flush: true);

      // Save initial artwork to persistent storage
      final initialPath = ArtworkCacheService.saveArtworkBytesSync(
        validJpeg,
        artist: 'Test Artist',
        album: 'Test Album',
      );
      expect(initialPath, isNotNull);
      expect(File(initialPath!).existsSync(), isTrue);

      // 2. Simulate Android App info "Clear Cache" by deleting files in cache or temp
      // Notice: persistent files should remain, but even if deleted:
      await ArtworkCacheService.clearThumbnails();
      expect(File(initialPath).existsSync(), isFalse);

      // 3. Trigger regeneration
      final testSong = Song(
        id: 'test_song_1',
        title: 'Test Song',
        artist: 'Test Artist',
        album: 'Test Album',
        duration: const Duration(seconds: 180),
        trackNumber: 1,
        filePath: songFile.path,
        artworkPath: null, // cleared
      );

      bool notified = false;
      String? updatedPath;
      ArtworkCacheService.artworkUpdateStream.listen((id) {
        if (id == 'test_song_1') {
          notified = true;
          updatedPath = ArtworkCacheService.resolveArtworkPath(
            artist: 'Test Artist',
            album: 'Test Album',
          );
        }
      });

      ArtworkRegenerationService.instance.requestVisibleArtwork(testSong);

      // Wait briefly for isolate extraction to complete
      int waitMs = 0;
      while (!notified && waitMs < 3000) {
        await Future.delayed(const Duration(milliseconds: 50));
        waitMs += 50;
      }

      expect(notified, isTrue, reason: 'Must notify UI stream that artwork was regenerated');
      expect(updatedPath, isNotNull);
      expect(File(updatedPath!).existsSync(), isTrue, reason: 'Regenerated artwork file must exist on disk');
    });

    test('Corrupted or missing embedded image enters failed state with exponential backoff (no retry storm)', () async {
      // Create a file without any cover image
      final emptyAudioFile = File('${testTempDir.path}${Platform.pathSeparator}silent.mp3');
      await emptyAudioFile.writeAsString('non_media_bytes');

      final song = Song(
        id: 'corrupt_song_1',
        title: 'Corrupt Audio',
        artist: 'None',
        album: 'Empty',
        duration: const Duration(seconds: 10),
        trackNumber: 1,
        filePath: emptyAudioFile.path,
      );

      ArtworkRegenerationService.instance.requestVisibleArtwork(song);

      // Wait for extraction attempt
      await Future.delayed(const Duration(milliseconds: 500));

      final rec = await LocalDatabaseService.instance.getArtworkRecord('corrupt_song_1');
      expect(rec, isNotNull);
      expect(rec!.state, equals('failed'));
      expect(rec.retryCount, equals(1));
      expect(rec.nextRetryAt, greaterThan(DateTime.now().millisecondsSinceEpoch));

      // Requesting again within backoff window must not trigger another extraction
      final prevRetryAt = rec.nextRetryAt;
      ArtworkRegenerationService.instance.requestVisibleArtwork(song);
      await Future.delayed(const Duration(milliseconds: 200));

      final recAfterSecondRequest = await LocalDatabaseService.instance.getArtworkRecord('corrupt_song_1');
      expect(recAfterSecondRequest!.nextRetryAt, equals(prevRetryAt),
          reason: 'Must not retry within exponential backoff window, preventing retry storms');
    });

    testWidgets('PremiumArtwork displays placeholder gracefully and updates when artwork is regenerated', (tester) async {
      final sampleJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02, 0x03, 0x04]);

      final song = Song(
        id: 'widget_art_song',
        title: 'Widget Art Track',
        artist: 'Obsidian Sound',
        album: 'Dark Resonance',
        duration: const Duration(seconds: 200),
        trackNumber: 1,
        filePath: '${testTempDir.path}${Platform.pathSeparator}dummy.mp3',
        artworkPath: null,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PremiumArtwork(
              size: 80,
              song: song,
            ),
          ),
        ),
      );
      await tester.pump();

      // Initially shows fallback vinyl custom paint
      expect(find.byType(CustomPaint), findsWidgets);
      expect(find.byType(Image), findsNothing);

      // Save artwork and trigger update event
      final savedPath = ArtworkCacheService.saveArtworkBytesSync(
        sampleJpeg,
        artist: song.artist,
        album: song.album,
      );
      expect(savedPath, isNotNull);

      ArtworkCacheService.notifyArtworkUpdated(song.id, savedPath!);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Widget should now re-render and resolve the new image
      expect(find.byType(Image), findsOneWidget);
    });
  });
}
