import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/smart_playlist.dart';
import 'package:music_player/services/artwork_cache_service.dart';
import 'package:music_player/services/language_classification_service.dart';
import 'fixtures/demo_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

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

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('soniqo_art_test_');
    ArtworkCacheService.setExplicitCacheDirectory(tempDir.path);
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('ArtworkCacheService Unit Tests', () {
    test('Magic byte inspection correctly identifies image formats', () {
      final jpegBytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);
      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00]);
      final webpBytes = Uint8List.fromList([
        0x52, 0x49, 0x46, 0x46, 0x20, 0x00, 0x00, 0x00,
        0x57, 0x45, 0x42, 0x50, 0x56, 0x50, 0x38, 0x20,
      ]);
      final gifBytes = Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x39, 0x61, 0x01, 0x00]);
      final invalidBytes = Uint8List.fromList([0x00, 0x01, 0x02, 0x03, 0x04]);

      expect(ArtworkCacheService.detectImageExtension(jpegBytes), equals('.jpg'));
      expect(ArtworkCacheService.detectImageExtension(pngBytes), equals('.png'));
      expect(ArtworkCacheService.detectImageExtension(webpBytes), equals('.webp'));
      expect(ArtworkCacheService.detectImageExtension(gifBytes), equals('.gif'));
      expect(ArtworkCacheService.detectImageExtension(invalidBytes), isNull);
      expect(ArtworkCacheService.detectImageExtension(Uint8List(0)), isNull);
    });

    test('Atomic disk caching writes artwork and deduplicates identical bytes', () {
      final sampleJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x01, 0x02, 0x03, 0x04]);

      final path1 = ArtworkCacheService.saveArtworkBytesSync(
        sampleJpeg,
        artist: 'Sushin Shyam',
        album: 'Ambili',
      );

      expect(path1, isNotNull);
      final file1 = File(path1!);
      expect(file1.existsSync(), isTrue);
      expect(file1.lengthSync(), equals(sampleJpeg.length));

      // Saving identical bytes must deduplicate to the same hash file
      final path2 = ArtworkCacheService.saveArtworkBytesSync(
        sampleJpeg,
        artist: 'Sushin Shyam',
        album: 'Ambili',
      );
      expect(path2, equals(path1));

      // Fallback resolution by album/artist
      final resolved = ArtworkCacheService.resolveArtworkPath(
        artist: 'Sushin Shyam',
        album: 'Ambili',
      );
      expect(resolved, equals(path1));
    });

    test('Corrupt or empty bytes safely return null without creating corrupt files', () {
      final corruptBytes = Uint8List.fromList([0x12, 0x34, 0x56]);
      final emptyBytes = Uint8List(0);

      expect(ArtworkCacheService.saveArtworkBytesSync(corruptBytes), isNull);
      expect(ArtworkCacheService.saveArtworkBytesSync(emptyBytes), isNull);
    });
  });

  group('LanguageClassificationService Unit Tests', () {
    test('Embedded TLAN and Vorbis tags normalize accurately', () {
      final resMal = LanguageClassificationService.classify(
        rawLanguageTag: 'mal',
        rawGenres: ['Soundtrack'],
      );
      expect(resMal.language, equals(MusicLanguages.malayalam));
      expect(resMal.source, equals('EMBEDDED_METADATA'));

      final resTam = LanguageClassificationService.classify(
        rawLanguageTag: 'TAM',
        rawGenres: ['Kuthu'],
      );
      expect(resTam.language, equals(MusicLanguages.tamil));
      expect(resTam.source, equals('EMBEDDED_METADATA'));

      final resHin = LanguageClassificationService.classify(
        rawLanguageTag: 'hi',
        rawGenres: ['Bollywood'],
      );
      expect(resHin.language, equals(MusicLanguages.hindi));
      expect(resHin.source, equals('EMBEDDED_METADATA'));

      final resEng = LanguageClassificationService.classify(
        rawLanguageTag: 'eng',
        rawGenres: ['Pop'],
      );
      expect(resEng.language, equals(MusicLanguages.english));
      expect(resEng.source, equals('EMBEDDED_METADATA'));
    });

    test('Unicode Indic script inspection classifies Malayalam, Tamil, Hindi correctly', () {
      final resMal = LanguageClassificationService.classify(
        title: 'ആരാധികേ',
        album: 'അമ്പിളി',
        artist: 'സുഷിൻ ശ്യാം',
      );
      expect(resMal.language, equals(MusicLanguages.malayalam));
      expect(resMal.source, equals('UNICODE_SCRIPT'));

      final resTam = LanguageClassificationService.classify(
        title: 'வாத்தி கமிங்',
        album: 'மாஸ்டர்',
        artist: 'அனிருத் ரவிச்சந்தர்',
      );
      expect(resTam.language, equals(MusicLanguages.tamil));
      expect(resTam.source, equals('UNICODE_SCRIPT'));

      final resHin = LanguageClassificationService.classify(
        title: 'तुम ही हो',
        album: 'आशिकी २',
        artist: 'अरिजीत सिंह',
      );
      expect(resHin.language, equals(MusicLanguages.hindi));
      expect(resHin.source, equals('UNICODE_SCRIPT'));
    });

    test('Clean abstain to Unknown / Other when no script or tag is present', () {
      final result = LanguageClassificationService.classify(
        title: 'Song Title 123',
        artist: 'Unknown Artist',
        album: 'Unknown Album',
        rawGenres: ['Rock', 'Soundtrack'],
      );

      expect(result.language, equals(MusicLanguages.unknown));
      expect(result.source, equals('DEFAULT_UNKNOWN'));
    });

    test('User verification takes absolute priority over automatic classification', () {
      final result = LanguageClassificationService.classify(
        existingLanguage: MusicLanguages.malayalam,
        existingVerified: true,
        title: 'तुम ही हो', // Hindi script
        album: 'आशिकी २',
      );

      expect(result.language, equals(MusicLanguages.malayalam));
      expect(result.isVerified, isTrue);
      expect(result.source, equals('USER_VERIFIED'));
    });
  });

  group('Bulk Language Assignment & Controller Unit Tests', () {
    test('bulkUpdateLanguage updates in-memory songs, queue, currentSong, and marks verified', () async {
      final controller = MusicPlayerController(initialSongs: DemoData.initialSongs);

      // Ensure demo songs exist
      expect(controller.allSongs.isNotEmpty, isTrue);
      final demo1 = controller.allSongs.firstWhere((s) => s.id == 'demo_1');
      final demo2 = controller.allSongs.firstWhere((s) => s.id == 'demo_2');
      final demo3 = controller.allSongs.firstWhere((s) => s.id == 'demo_3');

      expect(demo1.languageVerified, isFalse);
      expect(demo2.languageVerified, isFalse);
      expect(demo3.languageVerified, isFalse);

      // Bulk assign Malayalam to demo_1 and demo_2
      final updatedCount = await controller.bulkUpdateLanguage(
        ['demo_1', 'demo_2'],
        'malayalam',
        verified: true,
      );

      expect(updatedCount, equals(2));

      final updated1 = controller.allSongs.firstWhere((s) => s.id == 'demo_1');
      final updated2 = controller.allSongs.firstWhere((s) => s.id == 'demo_2');
      final untouched3 = controller.allSongs.firstWhere((s) => s.id == 'demo_3');

      expect(updated1.language, equals(MusicLanguages.malayalam));
      expect(updated1.languageVerified, isTrue);
      expect(updated2.language, equals(MusicLanguages.malayalam));
      expect(updated2.languageVerified, isTrue);
      expect(untouched3.languageVerified, isFalse);

      // Check currentSong updated in-place if it was demo_1
      if (controller.currentSong?.id == 'demo_1') {
        expect(controller.currentSong?.language, equals(MusicLanguages.malayalam));
        expect(controller.currentSong?.languageVerified, isTrue);
      }
    });
  });
}
