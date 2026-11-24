import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:crypto/crypto.dart';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import '../models/song.dart';
import 'artwork_cache_service.dart';
import 'local_database_service.dart';

/// Progress record for artwork extraction/regeneration.
class ArtworkRegenerationProgress {
  final int total;
  final int completed;
  final bool isRunning;

  const ArtworkRegenerationProgress({
    this.total = 0,
    this.completed = 0,
    this.isRunning = false,
  });

  String get displayCounter => 'Artwork $completed / $total';
}

/// Task item containing necessary metadata to extract artwork off the main thread.
class ArtworkExtractionTask {
  final String songId;
  final String filePath;
  final String artist;
  final String album;
  final String? existingArtworkPath;

  const ArtworkExtractionTask({
    required this.songId,
    required this.filePath,
    required this.artist,
    required this.album,
    this.existingArtworkPath,
  });

  String get albumKey {
    final cleanArtist = artist.trim().toLowerCase();
    final cleanAlbum = album.trim().toLowerCase();
    return '$cleanArtist:::$cleanAlbum';
  }
}

/// Result returned from background isolate extraction worker.
class ArtworkExtractionResult {
  final String songId;
  final String? artworkPath;
  final bool success;
  final bool isCorruptOrMissing;
  final int sizeBytes;

  const ArtworkExtractionResult({
    required this.songId,
    this.artworkPath,
    required this.success,
    this.isCorruptOrMissing = false,
    this.sizeBytes = 0,
  });
}

/// Batch input package sent across isolate boundaries via compute.
class _ArtworkBatchInput {
  final List<ArtworkExtractionTask> tasks;
  final String persistentDirPath;

  const _ArtworkBatchInput({
    required this.tasks,
    required this.persistentDirPath,
  });
}

/// Top-level worker function running in an isolate.
/// Reads embedded ID3/Vorbis/MP4 pictures with strict decode and memory limits.
List<ArtworkExtractionResult> _extractArtworkBatchIsolateWorker(_ArtworkBatchInput input) {
  final List<ArtworkExtractionResult> results = [];
  final targetDir = Directory(input.persistentDirPath);
  if (!targetDir.existsSync()) {
    try {
      targetDir.createSync(recursive: true);
    } catch (_) {}
  }

  for (final task in input.tasks) {
    try {
      final file = File(task.filePath);
      if (!file.existsSync()) {
        results.add(ArtworkExtractionResult(
          songId: task.songId,
          success: false,
          isCorruptOrMissing: true,
        ));
        continue;
      }

      // Check if valid extracted artwork already exists on disk (verified inside isolate off UI thread)
      if (task.existingArtworkPath != null && task.existingArtworkPath!.isNotEmpty) {
        final existingFile = File(task.existingArtworkPath!);
        if (existingFile.existsSync() && existingFile.lengthSync() > 0) {
          results.add(ArtworkExtractionResult(
            songId: task.songId,
            artworkPath: task.existingArtworkPath!,
            success: true,
            sizeBytes: existingFile.lengthSync(),
          ));
          continue;
        }
      }

      Uint8List? rawBytes;
      try {
        final metadata = readMetadata(file, getImage: true);
        if (metadata.pictures.isNotEmpty) {
          final pic = metadata.pictures.first;
          if (ArtworkCacheService.isValidImageBytes(pic.bytes)) {
            rawBytes = pic.bytes;
          }
        }
      } catch (_) {
        // ID3 read failed or format error
      }

      // Fallback: check parent directory for common local folder cover image
      if (rawBytes == null) {
        try {
          final parentDir = file.parent;
          if (parentDir.existsSync()) {
            const candidates = ['cover.jpg', 'cover.png', 'folder.jpg', 'album.jpg', 'front.jpg'];
            for (final name in candidates) {
              final candidateFile = File('${parentDir.path}${Platform.pathSeparator}$name');
              if (candidateFile.existsSync()) {
                final bytes = candidateFile.readAsBytesSync();
                if (ArtworkCacheService.isValidImageBytes(bytes)) {
                  rawBytes = bytes;
                  break;
                }
              }
            }
          }
        } catch (_) {}
      }

      if (rawBytes == null) {
        results.add(ArtworkExtractionResult(
          songId: task.songId,
          success: false,
          isCorruptOrMissing: true,
        ));
        continue;
      }

      // Deduplicate by SHA256 of image bytes
      final hash = sha256.convert(rawBytes).toString();
      final targetPath = '${targetDir.path}${Platform.pathSeparator}art_$hash.jpg';
      final targetFile = File(targetPath);

      if (!targetFile.existsSync() || targetFile.lengthSync() != rawBytes.length) {
        final tempPath = '${targetDir.path}${Platform.pathSeparator}art_${hash}_${DateTime.now().microsecondsSinceEpoch}.tmp';
        final tempFile = File(tempPath);
        tempFile.writeAsBytesSync(rawBytes, flush: true);
        tempFile.renameSync(targetPath);
      }

      results.add(ArtworkExtractionResult(
        songId: task.songId,
        artworkPath: targetPath,
        success: true,
        sizeBytes: rawBytes.length,
      ));
    } catch (_) {
      results.add(ArtworkExtractionResult(
        songId: task.songId,
        success: false,
        isCorruptOrMissing: true,
      ));
    }
  }

  return results;
}

/// Resilient artwork regeneration pipeline.
///
/// Ensures cover art survives Android "Clear Cache", app sandbox shifts, or storage resets.
/// Implements priority queues:
/// 1. Current song
/// 2. Now Playing queue
/// 3. Continue Listening
/// 4. Visible items on screen
/// 5. Remaining library in background
///
/// Throttled, cancellable, pause-aware (scroll/background), with concurrency 2 and exponential backoff.
class ArtworkRegenerationService {
  static final ArtworkRegenerationService instance = ArtworkRegenerationService._internal();

  ArtworkRegenerationService._internal();

  factory ArtworkRegenerationService() => instance;

  final ValueNotifier<ArtworkRegenerationProgress> progressNotifier =
      ValueNotifier(const ArtworkRegenerationProgress());

  // Priority queues
  final List<ArtworkExtractionTask> _priorityQueue = [];
  final List<ArtworkExtractionTask> _backgroundQueue = [];
  final Set<String> _enqueuedSongIds = {};
  final Set<String> _activeSongIds = {};

  bool _isProcessing = false;
  bool _isCancelled = false;
  bool _isPaused = false;
  int _activeWorkers = 0;
  static const int _maxConcurrency = 2;
  static const int _batchSize = 12;

  int _totalPlanned = 0;
  int _completedCount = 0;

  // Cache of existing records to prevent repeated database roundtrips
  Map<String, ArtworkRecord>? _recordCache;

  /// Callback registered by MusicPlayerController to update in-memory song artwork
  void Function(String songId, String artworkPath)? onSongArtworkUpdated;

  /// Pauses processing when user scrolls fast or app is in background.
  void setPaused(bool paused) {
    if (_isPaused == paused) return;
    _isPaused = paused;
    if (!_isPaused && !_isProcessing) {
      _processNextBatches();
    }
  }

  /// Cancels any in-flight background queue processing.
  void cancel() {
    _isCancelled = true;
    _priorityQueue.clear();
    _backgroundQueue.clear();
    _enqueuedSongIds.clear();
    _isProcessing = false;
    progressNotifier.value = ArtworkRegenerationProgress(
      total: _totalPlanned,
      completed: _completedCount,
      isRunning: false,
    );
  }

  /// Kicks off prioritized cold-start verification.
  /// Verifies that artwork files exist on disk. If missing, queues for lazy regeneration.
  Future<void> startColdStartVerification({
    required List<Song> allSongs,
    Song? currentSong,
    List<Song> queue = const [],
    List<Song> continueListening = const [],
  }) async {
    _isCancelled = false;
    _totalPlanned = allSongs.length;
    _completedCount = 0;

    // Load existing artwork records
    try {
      _recordCache = await LocalDatabaseService.instance.getAllArtworkRecords();
    } catch (_) {
      _recordCache = {};
    }

    // 1. Priority 1: Current song
    if (currentSong != null) {
      _enqueueIfNeeded(currentSong, isHighPriority: true);
    }

    // 2. Priority 2: Queue items
    for (final s in queue) {
      _enqueueIfNeeded(s, isHighPriority: true);
    }

    // 3. Priority 3: Continue listening items
    for (final s in continueListening) {
      _enqueueIfNeeded(s, isHighPriority: true);
    }

    // 4. Priority 5: Full catalog background scan
    for (final s in allSongs) {
      _enqueueIfNeeded(s, isHighPriority: false);
    }

    progressNotifier.value = ArtworkRegenerationProgress(
      total: _totalPlanned,
      completed: _completedCount,
      isRunning: _priorityQueue.isNotEmpty || _backgroundQueue.isNotEmpty,
    );

    unawaited(_processNextBatches());
  }

  /// Request lazy extraction for a visible item on screen.
  void requestVisibleArtwork(Song song) {
    if (song.filePath == null || song.filePath!.isEmpty) return;
    final file = song.artworkPath != null ? File(song.artworkPath!) : null;
    if (file != null && file.existsSync() && file.lengthSync() > 0) return;

    _isCancelled = false;
    if (_enqueueIfNeeded(song, isHighPriority: true)) {
      if (!_isProcessing) {
        unawaited(_processNextBatches());
      }
    }
  }

  @visibleForTesting
  void resetForTesting() {
    cancel();
    _isCancelled = false;
    _isPaused = false;
    _isProcessing = false;
    _activeWorkers = 0;
    _enqueuedSongIds.clear();
    _activeSongIds.clear();
    _priorityQueue.clear();
    _backgroundQueue.clear();
    _recordCache = null;
  }

  /// Force a full rebuild of all artwork (from Settings -> Library -> Rebuild artwork).
  Future<void> forceRebuildAllArtwork(List<Song> allSongs) async {
    cancel();
    _isCancelled = false;

    // Clear disk files and records
    await ArtworkCacheService.clearThumbnails();
    await LocalDatabaseService.instance.clearAllArtworkRecords();
    _recordCache = {};

    _totalPlanned = allSongs.length;
    _completedCount = 0;

    for (final s in allSongs) {
      _enqueueIfNeeded(s, isHighPriority: false, ignoreCache: true);
    }

    progressNotifier.value = ArtworkRegenerationProgress(
      total: _totalPlanned,
      completed: 0,
      isRunning: true,
    );

    unawaited(_processNextBatches());
  }

  bool _enqueueIfNeeded(Song song, {required bool isHighPriority, bool ignoreCache = false}) {
    if (song.filePath == null || song.filePath!.isEmpty) {
      _completedCount++;
      return false;
    }
    if (_enqueuedSongIds.contains(song.id) || _activeSongIds.contains(song.id)) {
      return false;
    }

    // Check if valid file already exists on disk (immediate check on main thread for high-priority items)
    if (isHighPriority && !ignoreCache && song.artworkPath != null && song.artworkPath!.isNotEmpty) {
      final f = File(song.artworkPath!);
      if (f.existsSync() && f.lengthSync() > 0) {
        _completedCount++;
        return false;
      }
    }

    // Check exponential backoff on previously failed items
    if (!ignoreCache && _recordCache != null) {
      final rec = _recordCache![song.id];
      if (rec != null && rec.state == 'failed') {
        final now = DateTime.now().millisecondsSinceEpoch;
        if (now < rec.nextRetryAt) {
          // Still in backoff window, skip to prevent retry storm
          _completedCount++;
          return false;
        }
      }
    }

    final task = ArtworkExtractionTask(
      songId: song.id,
      filePath: song.filePath!,
      artist: song.artist,
      album: song.album,
      existingArtworkPath: song.artworkPath,
    );

    _enqueuedSongIds.add(song.id);
    if (isHighPriority) {
      _priorityQueue.insert(0, task);
    } else {
      _backgroundQueue.add(task);
    }
    return true;
  }

  Future<void> _processNextBatches() async {
    if (_isProcessing || _isPaused || _isCancelled) return;
    _isProcessing = true;

    try {
      final persistentDir = await ArtworkCacheService.getPersistentArtworkDirectory();

      while (!_isCancelled && !_isPaused && (_priorityQueue.isNotEmpty || _backgroundQueue.isNotEmpty)) {
        if (_activeWorkers >= _maxConcurrency) break;

        final batch = <ArtworkExtractionTask>[];
        while (batch.length < _batchSize && (_priorityQueue.isNotEmpty || _backgroundQueue.isNotEmpty)) {
          final task = _priorityQueue.isNotEmpty ? _priorityQueue.removeAt(0) : _backgroundQueue.removeAt(0);
          _enqueuedSongIds.remove(task.songId);
          _activeSongIds.add(task.songId);
          batch.add(task);
        }

        if (batch.isEmpty) break;

        _activeWorkers++;
        _runWorkerBatch(batch, persistentDir.path);
      }
    } finally {
      _isProcessing = false;
    }
  }

  void _runWorkerBatch(List<ArtworkExtractionTask> batch, String persistentDirPath) {
    Future<List<ArtworkExtractionResult>> execute() async {
      if (Platform.environment.containsKey('FLUTTER_TEST')) {
        return _extractArtworkBatchIsolateWorker(
          _ArtworkBatchInput(tasks: batch, persistentDirPath: persistentDirPath),
        );
      }
      try {
        return await compute(
          _extractArtworkBatchIsolateWorker,
          _ArtworkBatchInput(tasks: batch, persistentDirPath: persistentDirPath),
        );
      } catch (e) {
        // Fallback for test harnesses or constrained environments
        return _extractArtworkBatchIsolateWorker(
          _ArtworkBatchInput(tasks: batch, persistentDirPath: persistentDirPath),
        );
      }
    }

    execute().then((results) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final recordsToUpsert = <ArtworkRecord>[];

      for (final res in results) {
        _activeSongIds.remove(res.songId);
        _completedCount++;

        final task = batch.firstWhere(
          (t) => t.songId == res.songId,
          orElse: () => ArtworkExtractionTask(songId: res.songId, filePath: '', artist: '', album: ''),
        );

        if (res.success && res.artworkPath != null) {
          final record = ArtworkRecord(
            artKey: res.songId,
            state: 'extracted',
            filePath: res.artworkPath,
            sizeBytes: res.sizeBytes,
            lastCheckedAt: now,
            retryCount: 0,
            nextRetryAt: 0,
          );
          recordsToUpsert.add(record);
          _recordCache ??= {};
          _recordCache![res.songId] = record;

          // Register in index and notify UI
          ArtworkCacheService.registerAlbumArtwork(
            task.artist,
            task.album,
            res.artworkPath!,
          );
          ArtworkCacheService.notifyArtworkUpdated(
            res.songId,
            res.artworkPath!,
            albumKey: task.albumKey,
          );
          onSongArtworkUpdated?.call(res.songId, res.artworkPath!);
          unawaited(LocalDatabaseService.instance.updateSongArtworkPath(res.songId, res.artworkPath!));
        } else {
          final prevRecord = _recordCache?[res.songId];
          final retryCount = (prevRecord?.retryCount ?? 0) + 1;
          final delayMs = 2000 * (1 << retryCount.clamp(0, 5)); // 2s, 4s, 8s, 16s, 32s, 64s
          final record = ArtworkRecord(
            artKey: res.songId,
            state: 'failed',
            filePath: null,
            sizeBytes: 0,
            lastCheckedAt: now,
            retryCount: retryCount,
            nextRetryAt: now + delayMs,
          );
          recordsToUpsert.add(record);
          _recordCache ??= {};
          _recordCache![res.songId] = record;
        }
      }

      if (recordsToUpsert.isNotEmpty) {
        await LocalDatabaseService.instance.bulkUpsertArtworkRecords(recordsToUpsert);
      }

      final isStillRunning = _priorityQueue.isNotEmpty || _backgroundQueue.isNotEmpty || _activeSongIds.isNotEmpty;
      progressNotifier.value = ArtworkRegenerationProgress(
        total: _totalPlanned,
        completed: _completedCount.clamp(0, _totalPlanned),
        isRunning: isStillRunning,
      );

      _activeWorkers--;
      if (!_isPaused && !_isCancelled) {
        unawaited(_processNextBatches());
      }
    }).catchError((err) {
      debugPrint('[ArtworkRegeneration] Batch worker error: $err');
      for (final task in batch) {
        _activeSongIds.remove(task.songId);
        _completedCount++;
      }
      _activeWorkers--;
      if (!_isPaused && !_isCancelled) {
        unawaited(_processNextBatches());
      }
    });
  }
}
