import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import '../models/song.dart';
import '../models/smart_playlist.dart';
import 'artwork_cache_service.dart';
import 'language_classification_service.dart';

/// Lightweight audio metadata container that crosses isolate boundaries cleanly.
class RawAudioMetadata {
  final String filePath;
  final String title;
  final String artist;
  final String album;
  final int durationMs;
  final int trackNumber;
  final int fileSize;
  final String format;
  final String? contentHash;
  final Uint8List? artworkBytes;
  final String? artworkPath;
  final List<String> genres;
  final List<String> moods;
  final String language;
  final bool languageVerified;
  final String languageSource;
  final double languageConfidence;
  final String? secondaryLanguages;

  const RawAudioMetadata({
    required this.filePath,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
    required this.trackNumber,
    required this.fileSize,
    required this.format,
    this.contentHash,
    this.artworkBytes,
    this.artworkPath,
    this.genres = const [],
    this.moods = const [],
    required this.language,
    this.languageVerified = false,
    this.languageSource = 'DEFAULT_UNKNOWN',
    this.languageConfidence = 0.0,
    this.secondaryLanguages,
  });
}

/// Top-level worker function executed in a background isolate via Flutter's compute.
/// Extracts ID3/Vorbis/MP4 metadata, caches embedded artwork, classifies language,
/// and calculates fast content hashes completely off the UI thread.
List<RawAudioMetadata> parseAudioFilesBatchInIsolate(List<String> filePaths) {
  final List<RawAudioMetadata> results = [];
  for (final path in filePaths) {
    try {
      final file = File(path);
      if (!file.existsSync()) continue;

      final fileName = file.uri.pathSegments.isNotEmpty
          ? file.uri.pathSegments.last
          : path.split(Platform.pathSeparator).last;
      final fallbackTitle = MusicImportService.cleanFileName(fileName);
      final ext = MusicImportService.getFileExtension(path);

      int fileSize = 0;
      try {
        fileSize = file.lengthSync();
      } catch (_) {}

      String? contentHash;
      try {
        final length = fileSize;
        final syncFile = file.openSync();
        final readLen = length > 65536 ? 65536 : length;
        final bytes = syncFile.readSync(readLen);
        syncFile.closeSync();
        final lengthBytes = utf8.encode(length.toString());
        final hashInput = Uint8List(bytes.length + lengthBytes.length);
        hashInput.setRange(0, bytes.length, bytes);
        hashInput.setRange(bytes.length, hashInput.length, lengthBytes);
        contentHash = sha256.convert(hashInput).toString();
      } catch (_) {}

      String title = fallbackTitle;
      String artist = 'Unknown Artist';
      String album = 'Unknown Album';
      Duration duration = Duration.zero;
      int trackNumber = 1;
      Uint8List? artworkBytes;
      String? artworkPath;
      final List<String> genres = [];
      final List<String> moods = [];
      String? rawLanguageTag;

      try {
        final metadata = readMetadata(file, getImage: true);

        if (metadata.title != null && metadata.title!.trim().isNotEmpty) {
          title = metadata.title!.trim();
        }
        if (metadata.artist != null && metadata.artist!.trim().isNotEmpty) {
          artist = metadata.artist!.trim();
        }
        if (metadata.album != null && metadata.album!.trim().isNotEmpty) {
          album = metadata.album!.trim();
        }
        if (metadata.duration != null && metadata.duration! > Duration.zero) {
          duration = metadata.duration!;
        }
        if (metadata.trackNumber != null && metadata.trackNumber! > 0) {
          trackNumber = metadata.trackNumber!;
        }
        if (metadata.genres.isNotEmpty) {
          for (final g in metadata.genres) {
            if (g.trim().isNotEmpty) {
              genres.add(g.trim());
            }
          }
        }
        if (metadata.pictures.isNotEmpty) {
          final pic = metadata.pictures.first;
          if (ArtworkCacheService.isValidImageBytes(pic.bytes)) {
            artworkBytes = pic.bytes;
            artworkPath = ArtworkCacheService.saveArtworkBytesSync(
              pic.bytes,
              artist: artist,
              album: album,
            );
          }
        }

        rawLanguageTag = metadata.language;
      } catch (_) {
        // Fallback defaults preserved on read error
      }

      final classResult = LanguageClassificationService.classify(
        rawLanguageTag: rawLanguageTag,
        rawGenres: genres,
        title: title,
        album: album,
        artist: artist,
      );

      results.add(RawAudioMetadata(
        filePath: path,
        title: title,
        artist: artist,
        album: album,
        durationMs: duration.inMilliseconds,
        trackNumber: trackNumber,
        fileSize: fileSize,
        format: ext.toUpperCase(),
        contentHash: contentHash,
        artworkBytes: artworkBytes,
        artworkPath: artworkPath,
        genres: genres,
        moods: moods,
        language: classResult.language,
        languageVerified: classResult.isVerified,
        languageSource: classResult.source,
        languageConfidence: classResult.confidence,
        secondaryLanguages: classResult.secondaryLanguages,
      ));
    } catch (_) {
      // Continue next file gracefully
    }
  }
  return results;
}

/// Cancellation token to gracefully abort long-running file scans.
class CancellationToken {
  bool _isCancelled = false;
  bool get isCancelled => _isCancelled;

  void cancel() {
    _isCancelled = true;
  }
}

/// Progress reporting snapshot during folder or file scanning.
class ImportProgress {
  final String sourceName;
  final int filesDiscovered;
  final int supportedFiles;
  final int successfullyImported;
  final int duplicatesSkipped;
  final int failedImports;
  final int artworkCount;
  final int missingArtworkCount;
  final int malayalamCount;
  final int tamilCount;
  final int hindiCount;
  final int englishCount;
  final int unknownLanguageCount;
  final String currentStatus;
  final double percentage;
  final bool isDone;
  final bool isCancelled;

  const ImportProgress({
    required this.sourceName,
    this.filesDiscovered = 0,
    this.supportedFiles = 0,
    this.successfullyImported = 0,
    this.duplicatesSkipped = 0,
    this.failedImports = 0,
    this.artworkCount = 0,
    this.missingArtworkCount = 0,
    this.malayalamCount = 0,
    this.tamilCount = 0,
    this.hindiCount = 0,
    this.englishCount = 0,
    this.unknownLanguageCount = 0,
    required this.currentStatus,
    this.percentage = 0.0,
    this.isDone = false,
    this.isCancelled = false,
  });

  ImportProgress copyWith({
    String? sourceName,
    int? filesDiscovered,
    int? supportedFiles,
    int? successfullyImported,
    int? duplicatesSkipped,
    int? failedImports,
    int? artworkCount,
    int? missingArtworkCount,
    int? malayalamCount,
    int? tamilCount,
    int? hindiCount,
    int? englishCount,
    int? unknownLanguageCount,
    String? currentStatus,
    double? percentage,
    bool? isDone,
    bool? isCancelled,
  }) {
    return ImportProgress(
      sourceName: sourceName ?? this.sourceName,
      filesDiscovered: filesDiscovered ?? this.filesDiscovered,
      supportedFiles: supportedFiles ?? this.supportedFiles,
      successfullyImported: successfullyImported ?? this.successfullyImported,
      duplicatesSkipped: duplicatesSkipped ?? this.duplicatesSkipped,
      failedImports: failedImports ?? this.failedImports,
      artworkCount: artworkCount ?? this.artworkCount,
      missingArtworkCount: missingArtworkCount ?? this.missingArtworkCount,
      malayalamCount: malayalamCount ?? this.malayalamCount,
      tamilCount: tamilCount ?? this.tamilCount,
      hindiCount: hindiCount ?? this.hindiCount,
      englishCount: englishCount ?? this.englishCount,
      unknownLanguageCount: unknownLanguageCount ?? this.unknownLanguageCount,
      currentStatus: currentStatus ?? this.currentStatus,
      percentage: percentage ?? this.percentage,
      isDone: isDone ?? this.isDone,
      isCancelled: isCancelled ?? this.isCancelled,
    );
  }
}

/// Result of an import or rescan operation with comprehensive classification audit.
class ImportResult {
  final List<Song> importedSongs;
  final int duplicateCount;
  final int failedCount;
  final int totalDiscovered;
  final int artworkCount;
  final int missingArtworkCount;
  final int malayalamCount;
  final int tamilCount;
  final int hindiCount;
  final int englishCount;
  final int unknownLanguageCount;
  final String? errorMessage;
  final String? scannedLocation;
  final bool wasCancelled;

  const ImportResult({
    required this.importedSongs,
    this.duplicateCount = 0,
    this.failedCount = 0,
    this.totalDiscovered = 0,
    this.artworkCount = 0,
    this.missingArtworkCount = 0,
    this.malayalamCount = 0,
    this.tamilCount = 0,
    this.hindiCount = 0,
    this.englishCount = 0,
    this.unknownLanguageCount = 0,
    this.errorMessage,
    this.scannedLocation,
    this.wasCancelled = false,
  });

  bool get hasImported => importedSongs.isNotEmpty;

  String get summaryText =>
      'Songs discovered: $totalDiscovered\n'
      'Songs imported: ${importedSongs.length}\n'
      'Duplicates skipped: $duplicateCount\n'
      'Songs with artwork: $artworkCount\n'
      'Songs without artwork: $missingArtworkCount\n'
      'Malayalam: $malayalamCount\n'
      'Tamil: $tamilCount\n'
      'Hindi: $hindiCount\n'
      'English: $englishCount\n'
      'Unknown / Other: $unknownLanguageCount\n'
      'Errors: $failedCount';
}

/// Service managing native directory and file selection, format validation,
/// content hashing, duplicate prevention, and metadata extraction.
class MusicImportService {
  static const List<String> supportedExtensions = [
    'mp3',
    'wav',
    'flac',
    'm4a',
    'aac',
    'ogg',
    'opus',
  ];

  /// Opens directory picker and recursively/flat scans a folder for audio files.
  static Future<ImportResult> pickAndImportFolder({
    required bool recursive,
    required Set<String> existingNormalizedPaths,
    required Set<String> existingContentHashes,
    Function(ImportProgress)? onProgress,
    CancellationToken? cancelToken,
  }) async {
    try {
      final selectedDirectory = await FilePicker.getDirectoryPath(
        dialogTitle: 'Select Music Folder to Import',
      );

      if (selectedDirectory == null || selectedDirectory.isEmpty) {
        return const ImportResult(importedSongs: []);
      }

      final dir = Directory(selectedDirectory);
      if (!dir.existsSync()) {
        return ImportResult(
          importedSongs: const [],
          errorMessage: 'Selected folder is not accessible or does not exist: $selectedDirectory',
          scannedLocation: selectedDirectory,
        );
      }

      return await scanFolder(
        folderPath: selectedDirectory,
        recursive: recursive,
        existingNormalizedPaths: existingNormalizedPaths,
        existingContentHashes: existingContentHashes,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
    } catch (e) {
      debugPrint('[MusicImportService] Directory picker exception: $e');
      final isPermission = e.toString().contains('Permission') || e.toString().contains('errno = 13');
      final msg = isPermission
          ? 'Storage permission denied. Please grant "All files access" in Android Settings.'
          : 'Directory picker error: ${e.toString()}';
      return ImportResult(
        importedSongs: const [],
        errorMessage: msg,
      );
    }
  }

  /// Scans a given folder path (used for both initial folder import and rescans)
  /// using asynchronous streaming to prevent blocking the UI isolate.
  static Future<ImportResult> scanFolder({
    required String folderPath,
    required bool recursive,
    required Set<String> existingNormalizedPaths,
    required Set<String> existingContentHashes,
    Function(ImportProgress)? onProgress,
    CancellationToken? cancelToken,
  }) async {
    final dir = Directory(folderPath);
    if (!dir.existsSync()) {
      return ImportResult(
        importedSongs: const [],
        errorMessage: 'Folder does not exist or cannot be read: $folderPath',
        scannedLocation: folderPath,
      );
    }

    final folderName = dir.uri.pathSegments.where((s) => s.isNotEmpty).isNotEmpty
        ? dir.uri.pathSegments.where((s) => s.isNotEmpty).last
        : folderPath;

    final stopwatch = Stopwatch()..start();
    debugPrint('[SONIQO Diagnostic] [${DateTime.now().toIso8601String()}] Directory scan started: $folderPath (recursive: $recursive)');

    onProgress?.call(ImportProgress(
      sourceName: folderName,
      currentStatus: 'Scanning directory...',
      percentage: 0.05,
    ));

    final List<File> audioFiles = [];
    int totalDiscovered = 0;

    try {
      final stream = dir.list(recursive: recursive, followLinks: false);
      await for (final entity in stream) {
        if (cancelToken?.isCancelled ?? false) break;
        totalDiscovered++;
        if (entity is File) {
          final ext = getFileExtension(entity.path);
          if (supportedExtensions.contains(ext)) {
            audioFiles.add(entity);
          }
        }
      }
    } catch (e) {
      debugPrint('[SONIQO Diagnostic] Directory scan error: $e');
      final isPermissionErr = e.toString().contains('Permission denied') || e.toString().contains('errno = 13');
      final errMsg = isPermissionErr
          ? 'Storage permission denied. Please grant "All files access" in Android Settings to scan this folder.'
          : 'Error reading directory: ${e.toString()}';
      return ImportResult(
        importedSongs: const [],
        errorMessage: errMsg,
        scannedLocation: folderPath,
      );
    }

    debugPrint('[SONIQO Diagnostic] [${DateTime.now().toIso8601String()}] [${stopwatch.elapsedMilliseconds}ms] Directory scan ended: $totalDiscovered entities, ${audioFiles.length} audio files');

    if (cancelToken?.isCancelled ?? false) {
      return ImportResult(
        importedSongs: const [],
        wasCancelled: true,
        scannedLocation: folderPath,
      );
    }

    if (audioFiles.isEmpty) {
      return ImportResult(
        importedSongs: const [],
        totalDiscovered: totalDiscovered,
        errorMessage: totalDiscovered > 0
            ? 'No supported audio files found in "$folderName" ($totalDiscovered other files discovered).'
            : 'Folder "$folderName" is empty.',
        scannedLocation: folderPath,
      );
    }

    return await _processAudioFilesList(
      files: audioFiles,
      sourceName: folderName,
      totalDiscovered: totalDiscovered,
      existingNormalizedPaths: existingNormalizedPaths,
      existingContentHashes: existingContentHashes,
      scannedLocation: folderPath,
      onProgress: onProgress,
      cancelToken: cancelToken,
    );
  }

  /// Scans standard device music folders (e.g. /storage/emulated/0/Music, Download, SD card)
  /// without requiring manual SAF folder navigation.
  static Future<ImportResult> scanCommonMusicFolders({
    required bool recursive,
    required Set<String> existingNormalizedPaths,
    required Set<String> existingContentHashes,
    Function(ImportProgress)? onProgress,
    CancellationToken? cancelToken,
  }) async {
    final candidateDirs = <String>[];

    if (Platform.isAndroid) {
      const standardPaths = [
        '/storage/emulated/0/Music',
        '/storage/emulated/0/Download',
        '/storage/emulated/0/Audiobooks',
        '/storage/emulated/0/Podcasts',
        '/sdcard/Music',
        '/sdcard/Download',
      ];
      for (final p in standardPaths) {
        if (Directory(p).existsSync()) {
          candidateDirs.add(p);
        }
      }

      // Check external SD card mounts under /storage
      try {
        final storageDir = Directory('/storage');
        if (storageDir.existsSync()) {
          for (final entity in storageDir.listSync()) {
            if (entity is Directory) {
              final seg = entity.uri.pathSegments.where((s) => s.isNotEmpty).lastOrNull ?? '';
              if (seg != 'emulated' && seg != 'self') {
                final sdMusic = '${entity.path}/Music';
                if (Directory(sdMusic).existsSync()) {
                  candidateDirs.add(sdMusic);
                } else if (Directory(entity.path).existsSync()) {
                  candidateDirs.add(entity.path);
                }
              }
            }
          }
        }
      } catch (_) {}
    } else if (Platform.isWindows) {
      final userProfile = Platform.environment['USERPROFILE'];
      if (userProfile != null) {
        final musicDir = '$userProfile\\Music';
        if (Directory(musicDir).existsSync()) candidateDirs.add(musicDir);
        final downloadsDir = '$userProfile\\Downloads';
        if (Directory(downloadsDir).existsSync()) candidateDirs.add(downloadsDir);
      }
    }

    if (candidateDirs.isEmpty) {
      return const ImportResult(
        importedSongs: [],
        errorMessage: 'No standard music folders detected on device. Use "Select Folder" to choose manually.',
      );
    }

    final List<File> audioFiles = [];
    int totalDiscovered = 0;

    onProgress?.call(ImportProgress(
      sourceName: 'Standard Music Folders',
      currentStatus: 'Searching standard music folders...',
      percentage: 0.05,
    ));

    for (final folderPath in candidateDirs) {
      if (cancelToken?.isCancelled ?? false) break;
      final dir = Directory(folderPath);
      try {
        final stream = dir.list(recursive: recursive, followLinks: false);
        await for (final entity in stream) {
          if (cancelToken?.isCancelled ?? false) break;
          totalDiscovered++;
          if (entity is File) {
            final ext = getFileExtension(entity.path);
            if (supportedExtensions.contains(ext)) {
              audioFiles.add(entity);
            }
          }
        }
      } catch (e) {
        debugPrint('[SONIQO Diagnostic] Could not scan candidate dir $folderPath: $e');
      }
    }

    if (cancelToken?.isCancelled ?? false) {
      return ImportResult(
        importedSongs: const [],
        wasCancelled: true,
        scannedLocation: candidateDirs.join('; '),
      );
    }

    if (audioFiles.isEmpty) {
      return ImportResult(
        importedSongs: const [],
        totalDiscovered: totalDiscovered,
        errorMessage: totalDiscovered > 0
            ? 'Checked ${candidateDirs.length} folder(s), but found no supported audio files.'
            : 'Could not access standard music folders. Please grant "All files access" in Android Settings.',
        scannedLocation: candidateDirs.join('; '),
      );
    }

    return await _processAudioFilesList(
      files: audioFiles,
      sourceName: 'Device Music (${candidateDirs.length} folders)',
      totalDiscovered: totalDiscovered,
      existingNormalizedPaths: existingNormalizedPaths,
      existingContentHashes: existingContentHashes,
      scannedLocation: candidateDirs.join('; '),
      onProgress: onProgress,
      cancelToken: cancelToken,
    );
  }

  /// Opens the native system file dialog and imports selected audio tracks.
  /// Uses FileType.audio to ensure native Android file picker reveals all audio formats,
  /// with a robust fallback to FileType.any if custom mime handling issues occur.
  static Future<ImportResult> pickAndImportAudioFiles({
    required Set<String> existingNormalizedPaths,
    required Set<String> existingContentHashes,
    Function(ImportProgress)? onProgress,
    CancellationToken? cancelToken,
  }) async {
    try {
      List<PlatformFile> pickedFiles = [];
      try {
        pickedFiles = await FilePicker.pickFiles(
          type: FileType.audio,
        );
      } catch (e) {
        debugPrint('[MusicImportService] FileType.audio failed, falling back to FileType.any: $e');
        pickedFiles = await FilePicker.pickFiles(
          type: FileType.any,
        );
      }

      if (pickedFiles.isEmpty) {
        return const ImportResult(importedSongs: []);
      }

      final List<File> files = [];
      for (final pf in pickedFiles) {
        if (pf.path != null && pf.path!.isNotEmpty) {
          final ext = getFileExtension(pf.path!);
          if (supportedExtensions.contains(ext) || ext.isEmpty) {
            final f = File(pf.path!);
            if (f.existsSync()) {
              files.add(f);
            }
          }
        }
      }

      if (files.isEmpty) {
        return const ImportResult(
          importedSongs: [],
          errorMessage: 'No supported audio files found among the selected items.',
        );
      }

      return await _processAudioFilesList(
        files: files,
        sourceName: '${files.length} Selected File(s)',
        totalDiscovered: files.length,
        existingNormalizedPaths: existingNormalizedPaths,
        existingContentHashes: existingContentHashes,
        onProgress: onProgress,
        cancelToken: cancelToken,
      );
    } catch (e) {
      debugPrint('[MusicImportService] pickAndImportAudioFiles exception: $e');
      return ImportResult(
        importedSongs: const [],
        errorMessage: 'File picker error: ${e.toString()}',
      );
    }
  }

  /// Processes a list of audio files with bounded background isolate concurrency,
  /// fast duplicate filtering, and throttled UI progress dispatching.
  static Future<ImportResult> _processAudioFilesList({
    required List<File> files,
    required String sourceName,
    required int totalDiscovered,
    required Set<String> existingNormalizedPaths,
    required Set<String> existingContentHashes,
    String? scannedLocation,
    Function(ImportProgress)? onProgress,
    CancellationToken? cancelToken,
  }) async {
    final List<Song> newSongs = [];
    int duplicateCount = 0;
    int failedCount = 0;
    int artworkCount = 0;
    int missingArtworkCount = 0;
    int malayalamCount = 0;
    int tamilCount = 0;
    int hindiCount = 0;
    int englishCount = 0;
    int unknownLanguageCount = 0;
    final totalFiles = files.length;

    final stopwatch = Stopwatch()..start();
    debugPrint('[SONIQO Diagnostic] [${DateTime.now().toIso8601String()}] Metadata extraction start for $totalFiles files');

    DateTime lastProgressReport = DateTime.now();

    void emitThrottledProgress({
      required int processedCount,
      required String status,
      bool force = false,
      bool isDone = false,
      bool isCancelled = false,
    }) {
      final now = DateTime.now();
      if (force || isDone || isCancelled || now.difference(lastProgressReport).inMilliseconds >= 120) {
        lastProgressReport = now;
        final pct = totalFiles > 0 ? (processedCount / totalFiles).clamp(0.0, 1.0) : 1.0;
        onProgress?.call(ImportProgress(
          sourceName: sourceName,
          filesDiscovered: totalDiscovered,
          supportedFiles: totalFiles,
          successfullyImported: newSongs.length,
          duplicatesSkipped: duplicateCount,
          failedImports: failedCount,
          artworkCount: artworkCount,
          missingArtworkCount: missingArtworkCount,
          malayalamCount: malayalamCount,
          tamilCount: tamilCount,
          hindiCount: hindiCount,
          englishCount: englishCount,
          unknownLanguageCount: unknownLanguageCount,
          currentStatus: status,
          percentage: pct,
          isDone: isDone,
          isCancelled: isCancelled,
        ));
      }
    }

    // Process files in bounded batches of 64 files off the UI thread via compute
    const int batchSize = 64;
    int processedCount = 0;

    for (int i = 0; i < totalFiles; i += batchSize) {
      if (cancelToken?.isCancelled ?? false) {
        debugPrint('[SONIQO Diagnostic] [${DateTime.now().toIso8601String()}] Import cancelled by user at file $processedCount/$totalFiles');
        emitThrottledProgress(
          processedCount: processedCount,
          status: 'Import cancelled by user',
          force: true,
          isDone: true,
          isCancelled: true,
        );
        return ImportResult(
          importedSongs: newSongs,
          duplicateCount: duplicateCount,
          failedCount: failedCount,
          totalDiscovered: totalDiscovered,
          artworkCount: artworkCount,
          missingArtworkCount: missingArtworkCount,
          malayalamCount: malayalamCount,
          tamilCount: tamilCount,
          hindiCount: hindiCount,
          englishCount: englishCount,
          unknownLanguageCount: unknownLanguageCount,
          scannedLocation: scannedLocation,
          wasCancelled: true,
        );
      }

      final end = (i + batchSize < totalFiles) ? i + batchSize : totalFiles;
      final batchFiles = files.sublist(i, end);

      // Fast pre-filter on normalized paths before spawning isolate
      final List<String> pathsToParse = [];
      for (final f in batchFiles) {
        final np = normalizePath(f.path);
        if (existingNormalizedPaths.contains(np)) {
          duplicateCount++;
          processedCount++;
        } else {
          pathsToParse.add(f.path);
        }
      }

      if (pathsToParse.isNotEmpty) {
        emitThrottledProgress(
          processedCount: processedCount,
          status: 'Reading metadata (Batch ${(i ~/ batchSize) + 1} of ${((totalFiles + batchSize - 1) ~/ batchSize)})...',
        );

        List<RawAudioMetadata> parsedBatch;
        try {
          parsedBatch = await compute(parseAudioFilesBatchInIsolate, pathsToParse);
        } catch (e) {
          debugPrint('[SONIQO Diagnostic] Isolate compute fallback: $e');
          parsedBatch = parseAudioFilesBatchInIsolate(pathsToParse);
        }

        final parsedPaths = <String>{};
        for (final raw in parsedBatch) {
          parsedPaths.add(raw.filePath);
          processedCount++;

          final np = normalizePath(raw.filePath);
          if (existingNormalizedPaths.contains(np)) {
            duplicateCount++;
            continue;
          }

          if (raw.contentHash != null && existingContentHashes.contains(raw.contentHash)) {
            duplicateCount++;
            continue;
          }

          final hasArt = (raw.artworkBytes != null && raw.artworkBytes!.isNotEmpty) ||
              (raw.artworkPath != null && raw.artworkPath!.isNotEmpty);
          if (hasArt) {
            artworkCount++;
          } else {
            missingArtworkCount++;
          }

          if (raw.language == MusicLanguages.malayalam) {
            malayalamCount++;
          } else if (raw.language == MusicLanguages.tamil) {
            tamilCount++;
          } else if (raw.language == MusicLanguages.hindi) {
            hindiCount++;
          } else if (raw.language == MusicLanguages.english) {
            englishCount++;
          } else {
            unknownLanguageCount++;
          }

          final songId = 'local_${DateTime.now().microsecondsSinceEpoch}_${raw.filePath.hashCode.abs()}_${newSongs.length}';
          final song = Song(
            id: songId,
            title: raw.title,
            artist: raw.artist,
            album: raw.album,
            duration: Duration(milliseconds: raw.durationMs),
            trackNumber: raw.trackNumber,
            isDemo: false,
            filePath: raw.filePath,
            artworkBytes: raw.artworkBytes,
            artworkPath: raw.artworkPath,
            fileFormat: raw.format,
            fileSizeBytes: raw.fileSize,
            addedAt: DateTime.now(),
            genres: raw.genres,
            moods: raw.moods,
            language: raw.language,
            languageVerified: raw.languageVerified,
            secondaryLanguages: raw.secondaryLanguages,
            contentHash: raw.contentHash,
            sourceType: 'LOCAL_FILE',
          );

          newSongs.add(song);
          existingNormalizedPaths.add(np);
          if (raw.contentHash != null) {
            existingContentHashes.add(raw.contentHash!);
          }
        }

        // Account for any file in pathsToParse that failed to parse
        for (final p in pathsToParse) {
          if (!parsedPaths.contains(p)) {
            failedCount++;
            processedCount++;
          }
        }
      }

      emitThrottledProgress(
        processedCount: processedCount,
        status: 'Processed $processedCount of $totalFiles files...',
      );
    }

    debugPrint('[SONIQO Diagnostic] [${DateTime.now().toIso8601String()}] [${stopwatch.elapsedMilliseconds}ms] Metadata extraction completed. Imported: ${newSongs.length}, Duplicates: $duplicateCount, Failed: $failedCount, Artwork: $artworkCount, Missing Art: $missingArtworkCount');

    emitThrottledProgress(
      processedCount: totalFiles,
      status: 'Completed import',
      force: true,
      isDone: true,
    );

    return ImportResult(
      importedSongs: newSongs,
      duplicateCount: duplicateCount,
      failedCount: failedCount,
      totalDiscovered: totalDiscovered,
      artworkCount: artworkCount,
      missingArtworkCount: missingArtworkCount,
      malayalamCount: malayalamCount,
      tamilCount: tamilCount,
      hindiCount: hindiCount,
      englishCount: englishCount,
      unknownLanguageCount: unknownLanguageCount,
      scannedLocation: scannedLocation,
    );
  }

  /// Parses metadata from an audio file with transparent language and genre mapping.
  static Future<Song> parseAudioFile(File file, String extension, String? contentHash) async {
    final fileName = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : file.path.split(Platform.pathSeparator).last;

    final fallbackTitle = cleanFileName(fileName);
    int fileSize = 0;
    try {
      fileSize = await file.length();
    } catch (_) {}

    String title = fallbackTitle;
    String artist = 'Unknown Artist';
    String album = 'Unknown Album';
    Duration duration = Duration.zero;
    int trackNumber = 1;
    Uint8List? artworkBytes;
    String? artworkPath;
    final List<String> genres = [];
    final List<String> moods = [];
    String? rawLanguageTag;

    try {
      final metadata = readMetadata(file, getImage: true);

      if (metadata.title != null && metadata.title!.trim().isNotEmpty) {
        title = metadata.title!.trim();
      }
      if (metadata.artist != null && metadata.artist!.trim().isNotEmpty) {
        artist = metadata.artist!.trim();
      }
      if (metadata.album != null && metadata.album!.trim().isNotEmpty) {
        album = metadata.album!.trim();
      }
      if (metadata.duration != null && metadata.duration! > Duration.zero) {
        duration = metadata.duration!;
      }
      if (metadata.trackNumber != null && metadata.trackNumber! > 0) {
        trackNumber = metadata.trackNumber!;
      }
      if (metadata.genres.isNotEmpty) {
        for (final g in metadata.genres) {
          if (g.trim().isNotEmpty) {
            genres.add(g.trim());
          }
        }
      }
      if (metadata.pictures.isNotEmpty) {
        final pic = metadata.pictures.first;
        if (ArtworkCacheService.isValidImageBytes(pic.bytes)) {
          artworkBytes = pic.bytes;
          artworkPath = await ArtworkCacheService.saveArtworkBytes(
            pic.bytes,
            artist: artist,
            album: album,
          );
        }
      }

      rawLanguageTag = metadata.language;
    } catch (_) {
      // Fallback preserves clean defaults
    }

    final classResult = LanguageClassificationService.classify(
      rawLanguageTag: rawLanguageTag,
      rawGenres: genres,
      title: title,
      album: album,
      artist: artist,
    );

    final id = 'local_${DateTime.now().microsecondsSinceEpoch}_${file.hashCode.abs()}';

    return Song(
      id: id,
      title: title,
      artist: artist,
      album: album,
      duration: duration,
      trackNumber: trackNumber,
      isDemo: false,
      filePath: file.path,
      artworkBytes: artworkBytes,
      artworkPath: artworkPath,
      fileFormat: extension.toUpperCase(),
      fileSizeBytes: fileSize,
      addedAt: DateTime.now(),
      genres: genres,
      moods: moods,
      language: classResult.language,
      languageVerified: classResult.isVerified,
      secondaryLanguages: classResult.secondaryLanguages,
      contentHash: contentHash,
      sourceType: 'LOCAL_FILE',
    );
  }

  static Song createFallbackSong(File file, String extension, String? contentHash) {
    final fileName = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : file.path.split(Platform.pathSeparator).last;
    final fallbackTitle = cleanFileName(fileName);
    final id = 'local_${DateTime.now().microsecondsSinceEpoch}_${file.hashCode.abs()}';

    return Song(
      id: id,
      title: fallbackTitle,
      artist: 'Unknown Artist',
      album: 'Unknown Album',
      duration: Duration.zero,
      trackNumber: 1,
      isDemo: false,
      filePath: file.path,
      artworkBytes: null,
      fileFormat: extension.toUpperCase(),
      addedAt: DateTime.now(),
      language: MusicLanguages.unknown,
      languageVerified: false,
      contentHash: contentHash,
      sourceType: 'LOCAL_FILE',
    );
  }

  /// Calculates a SHA-256 content hash of the first 64KB + file length for fast duplicate detection.
  static Future<String?> computeFastContentHash(File file) async {
    try {
      final length = await file.length();
      final stream = file.openRead(0, length > 65536 ? 65536 : length);
      final bytes = await stream.expand((b) => b).toList();
      final lengthBytes = utf8.encode(length.toString());
      final hashInput = Uint8List(bytes.length + lengthBytes.length);
      hashInput.setRange(0, bytes.length, bytes);
      hashInput.setRange(bytes.length, hashInput.length, lengthBytes);
      return sha256.convert(hashInput).toString();
    } catch (_) {
      return null;
    }
  }

  static String getFileExtension(String path) {
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex < path.length - 1) {
      return path.substring(dotIndex + 1).toLowerCase();
    }
    return '';
  }

  static String cleanFileName(String name) {
    final dotIndex = name.lastIndexOf('.');
    if (dotIndex > 0) {
      return name.substring(0, dotIndex);
    }
    return name;
  }

  /// Platform-aware path normalization:
  /// Handles Windows drive letters and slashes, Linux/Android standard paths.
  static String normalizePath(String path) {
    return path.toLowerCase().replaceAll('\\', '/');
  }
}
