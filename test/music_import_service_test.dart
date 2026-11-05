import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/services/music_import_service.dart';
import 'package:music_player/services/permission_service.dart';

void main() {
  group('MusicImportService & Permission Tests', () {
    test('1. Supported extensions include all core offline audio formats', () {
      final exts = MusicImportService.supportedExtensions;
      expect(exts, contains('mp3'));
      expect(exts, contains('flac'));
      expect(exts, contains('wav'));
      expect(exts, contains('m4a'));
      expect(exts, contains('aac'));
      expect(exts, contains('ogg'));
      expect(exts, contains('opus'));
    });

    test('2. File extension extraction works accurately', () {
      expect(MusicImportService.getFileExtension('song.mp3'), equals('mp3'));
      expect(MusicImportService.getFileExtension('/path/to/track.FLAC'), equals('flac'));
      expect(MusicImportService.getFileExtension('audio.opus'), equals('opus'));
      expect(MusicImportService.getFileExtension('archive.tar.gz'), equals('gz'));
      expect(MusicImportService.getFileExtension('no_ext'), equals(''));
    });

    test('3. Clean file name strips trailing extension', () {
      expect(MusicImportService.cleanFileName('01 - Bohemian Rhapsody.mp3'), equals('01 - Bohemian Rhapsody'));
      expect(MusicImportService.cleanFileName('track_name.flac'), equals('track_name'));
      expect(MusicImportService.cleanFileName('already_clean'), equals('already_clean'));
    });

    test('4. Path normalization handles mixed slashes and casing', () {
      expect(
        MusicImportService.normalizePath(r'C:\Music\Rock\Track1.mp3'),
        equals('c:/music/rock/track1.mp3'),
      );
      expect(
        MusicImportService.normalizePath('/storage/emulated/0/Music/Song.FLAC'),
        equals('/storage/emulated/0/music/song.flac'),
      );
    });

    test('5. scanFolder accurately filters audio files and skips unsupported files', () async {
      // Create temporary folder structure
      final tempDir = Directory.systemTemp.createTempSync('soniqo_test_scan_');
      final audioFile1 = File('${tempDir.path}/test1.mp3')..writeAsStringSync('dummy audio content');
      final audioFile2 = File('${tempDir.path}/test2.wav')..writeAsStringSync('dummy audio content 2');
      final textFile = File('${tempDir.path}/notes.txt')..writeAsStringSync('not an audio file');

      // Subfolder with another audio file
      final subDir = Directory('${tempDir.path}/sub')..createSync();
      final audioFile3 = File('${subDir.path}/test3.flac')..writeAsStringSync('dummy audio content 3');

      try {
        final existingPaths = <String>{};
        final existingHashes = <String>{};

        // Recursive scan
        final resultRec = await MusicImportService.scanFolder(
          folderPath: tempDir.path,
          recursive: true,
          existingNormalizedPaths: existingPaths,
          existingContentHashes: existingHashes,
        );

        expect(resultRec.totalDiscovered, greaterThanOrEqualTo(4));
        expect(resultRec.importedSongs.length, equals(3));
        expect(resultRec.importedSongs.map((s) => s.fileFormat), containsAll(['MP3', 'WAV', 'FLAC']));

        // Non-recursive scan (should only find the 2 in root tempDir)
        final existingPaths2 = <String>{};
        final existingHashes2 = <String>{};
        final resultFlat = await MusicImportService.scanFolder(
          folderPath: tempDir.path,
          recursive: false,
          existingNormalizedPaths: existingPaths2,
          existingContentHashes: existingHashes2,
        );

        expect(resultFlat.importedSongs.length, equals(2));
      } finally {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('6. scanFolder respects cancellation token', () async {
      final tempDir = Directory.systemTemp.createTempSync('soniqo_test_cancel_');
      File('${tempDir.path}/song.mp3').writeAsStringSync('content');

      try {
        final cancelToken = CancellationToken()..cancel();
        final result = await MusicImportService.scanFolder(
          folderPath: tempDir.path,
          recursive: true,
          existingNormalizedPaths: {},
          existingContentHashes: {},
          cancelToken: cancelToken,
        );

        expect(result.wasCancelled, isTrue);
        expect(result.importedSongs.isEmpty, isTrue);
      } finally {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('7. Duplicate detection skips already indexed files', () async {
      final tempDir = Directory.systemTemp.createTempSync('soniqo_test_dup_');
      final audioFile = File('${tempDir.path}/dup.mp3')..writeAsStringSync('duplicate content');

      try {
        final normPath = MusicImportService.normalizePath(audioFile.path);
        final existingPaths = {normPath};

        final result = await MusicImportService.scanFolder(
          folderPath: tempDir.path,
          recursive: false,
          existingNormalizedPaths: existingPaths,
          existingContentHashes: {},
        );

        expect(result.importedSongs.isEmpty, isTrue);
        expect(result.duplicateCount, equals(1));
      } finally {
        tempDir.deleteSync(recursive: true);
      }
    });
  });
}
