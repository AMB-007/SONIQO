import 'dart:collection';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:audio_metadata_reader/audio_metadata_reader.dart';

/// Persistent local artwork caching engine.
///
/// Ensures embedded album artwork is extracted once, validated, atomically
/// cached to the local device storage, and referenced by canonical path.
/// Prevents UI freezes, eliminates repeated disk reads, and survives app restarts.
class ArtworkCacheService {
  static final ArtworkCacheService instance = ArtworkCacheService._internal();

  ArtworkCacheService._internal();

  factory ArtworkCacheService() => instance;

  static Directory? _cachedDirectory;
  static final Map<String, String> _albumArtworkIndex = {};
  static final LinkedHashMap<String, Uint8List> _memoryImageCache = LinkedHashMap();
  static const int _maxMemoryCacheEntries = 64;

  /// Returns the persistent directory designated for artwork storage.
  static Future<Directory> getCacheDirectory() async {
    if (_cachedDirectory != null && _cachedDirectory!.existsSync()) {
      return _cachedDirectory!;
    }

    Directory baseDir;
    try {
      baseDir = await getApplicationSupportDirectory();
    } catch (_) {
      // Fallback for desktop test harnesses or non-standard environments
      if (!kIsWeb && Platform.isWindows) {
        final localAppData = Platform.environment['LOCALAPPDATA'] ??
            Platform.environment['APPDATA'] ??
            Directory.systemTemp.path;
        baseDir = Directory('$localAppData${Platform.pathSeparator}SONIQO');
      } else {
        baseDir = Directory.systemTemp;
      }
    }

    final artworkDir = Directory('${baseDir.path}${Platform.pathSeparator}artwork_cache');
    if (!artworkDir.existsSync()) {
      artworkDir.createSync(recursive: true);
    }
    _cachedDirectory = artworkDir;
    return artworkDir;
  }

  /// Synchronous directory getter when directory is already prepared or falls back to system paths.
  static Directory getSyncCacheDirectory() {
    if (_cachedDirectory != null && _cachedDirectory!.existsSync()) {
      return _cachedDirectory!;
    }
    if (!kIsWeb && Platform.isWindows) {
      final localAppData = Platform.environment['LOCALAPPDATA'] ??
          Platform.environment['APPDATA'] ??
          Directory.systemTemp.path;
      final dir = Directory('$localAppData${Platform.pathSeparator}SONIQO${Platform.pathSeparator}artwork_cache');
      if (!dir.existsSync()) {
        try {
          dir.createSync(recursive: true);
        } catch (_) {}
      }
      _cachedDirectory = dir;
      return dir;
    }
    final tempDir = Directory('${Directory.systemTemp.path}${Platform.pathSeparator}soniqo_artwork_cache');
    if (!tempDir.existsSync()) {
      try {
        tempDir.createSync(recursive: true);
      } catch (_) {}
    }
    _cachedDirectory = tempDir;
    return tempDir;
  }

  /// Explicitly sets cache directory (useful for testing and custom storage paths).
  static void setExplicitCacheDirectory(String path) {
    _cachedDirectory = Directory(path);
  }

  /// Detects image file extension from magic bytes, returning null for non-image or corrupt bytes.
  static String? detectImageExtension(Uint8List? bytes) {
    if (bytes == null || bytes.length < 4) return null;
    // JPEG: FF D8 FF
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) return '.jpg';
    // PNG: 89 50 4E 47
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) return '.png';
    // WebP: RIFF ... WEBP
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x46 &&
        bytes[8] == 0x57 && bytes[9] == 0x45 && bytes[10] == 0x42 && bytes[11] == 0x50) {
      return '.webp';
    }
    // GIF: GIF87a or GIF89a
    if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x38) return '.gif';
    return null;
  }

  /// Validates raw image header to prevent caching corrupted or invalid bytes.
  static bool isValidImageBytes(Uint8List? bytes) {
    if (bytes == null || bytes.length < 4) return false;
    // Limit to reasonable 15MB image ceiling
    if (bytes.length > 15 * 1024 * 1024) return false;
    return detectImageExtension(bytes) != null;
  }

  /// Atomically writes validated artwork bytes to disk using a SHA256 key.
  /// Deduplicates tracks with identical embedded artwork.
  static Future<String?> saveArtworkBytes(
    Uint8List? bytes, {
    String? artist,
    String? album,
  }) async {
    if (!isValidImageBytes(bytes)) return null;

    final hash = sha256.convert(bytes!).toString();
    final dir = await getCacheDirectory();
    final targetFile = File('${dir.path}${Platform.pathSeparator}art_$hash.jpg');

    if (targetFile.existsSync() && targetFile.lengthSync() == bytes.length) {
      _indexAlbum(artist, album, targetFile.path);
      return targetFile.path;
    }

    try {
      // Safe atomic write strategy via temporary file
      final tempFile = File('${dir.path}${Platform.pathSeparator}art_${hash}_${DateTime.now().microsecondsSinceEpoch}.tmp');
      await tempFile.writeAsBytes(bytes, flush: true);
      await tempFile.rename(targetFile.path);

      _indexAlbum(artist, album, targetFile.path);
      _putMemoryCache(targetFile.path, bytes);
      return targetFile.path;
    } catch (e) {
      debugPrint('[ArtworkCache] Failed to save artwork file: $e');
      return null;
    }
  }

  /// Synchronous version for background isolate workers.
  static String? saveArtworkBytesSync(
    Uint8List? bytes, {
    String? artist,
    String? album,
    Directory? customDir,
  }) {
    if (!isValidImageBytes(bytes)) return null;

    final hash = sha256.convert(bytes!).toString();
    final dir = customDir ?? getSyncCacheDirectory();
    final targetPath = '${dir.path}${Platform.pathSeparator}art_$hash.jpg';
    final targetFile = File(targetPath);

    if (targetFile.existsSync() && targetFile.lengthSync() == bytes.length) {
      _indexAlbum(artist, album, targetPath);
      return targetPath;
    }

    try {
      final tempFile = File('${dir.path}${Platform.pathSeparator}art_${hash}_${DateTime.now().microsecondsSinceEpoch}.tmp');
      tempFile.writeAsBytesSync(bytes, flush: true);
      tempFile.renameSync(targetPath);

      _indexAlbum(artist, album, targetPath);
      return targetPath;
    } catch (e) {
      debugPrint('[ArtworkCache] Sync save artwork error: $e');
      return null;
    }
  }

  /// Resolves an existing valid artwork file path for a track.
  static String? resolveArtworkPath({
    String? artworkPath,
    String? contentHash,
    String? artist,
    String? album,
  }) {
    // 1. Direct path check
    if (artworkPath != null && artworkPath.isNotEmpty) {
      final f = File(artworkPath);
      if (f.existsSync() && f.lengthSync() > 0) {
        return artworkPath;
      }
      // Check if basename exists in our cache directory (in case path root shifted)
      final baseName = artworkPath.split(RegExp(r'[/\\]')).last;
      final cachedFile = File('${getSyncCacheDirectory().path}${Platform.pathSeparator}$baseName');
      if (cachedFile.existsSync() && cachedFile.lengthSync() > 0) {
        return cachedFile.path;
      }
    }

    // 2. Content hash lookup
    if (contentHash != null && contentHash.isNotEmpty) {
      final cachedFile = File('${getSyncCacheDirectory().path}${Platform.pathSeparator}art_$contentHash.jpg');
      if (cachedFile.existsSync() && cachedFile.lengthSync() > 0) {
        return cachedFile.path;
      }
    }

    // 3. Shared album artwork fallback
    if (album != null && album.isNotEmpty && album != 'Unknown Album') {
      final key = _makeAlbumKey(artist, album);
      final albumPath = _albumArtworkIndex[key];
      if (albumPath != null && File(albumPath).existsSync()) {
        return albumPath;
      }
    }

    return null;
  }

  /// On-demand extraction and persistent caching directly from an audio file when cache was cleared on update.
  static String? extractAndCacheArtworkSync(String audioFilePath, {String? artist, String? album}) {
    try {
      final file = File(audioFilePath);
      if (!file.existsSync() || file.lengthSync() == 0) return null;

      final metadata = readMetadata(file, getImage: true);
      if (metadata.pictures.isNotEmpty) {
        final pic = metadata.pictures.first;
        if (isValidImageBytes(pic.bytes)) {
          return saveArtworkBytesSync(
            pic.bytes,
            artist: artist,
            album: album,
          );
        }
      }
    } catch (_) {
      // Audio read error fallback
    }
    return null;
  }

  /// Associates an album with an artwork path for track fallback.
  static void registerAlbumArtwork(String? artist, String? album, String artworkPath) {
    _indexAlbum(artist, album, artworkPath);
  }

  static void _indexAlbum(String? artist, String? album, String path) {
    if (album == null || album.isEmpty || album == 'Unknown Album') return;
    final key = _makeAlbumKey(artist, album);
    _albumArtworkIndex[key] = path;
  }

  static String _makeAlbumKey(String? artist, String album) {
    final cleanArtist = (artist ?? '').trim().toLowerCase();
    final cleanAlbum = album.trim().toLowerCase();
    return '$cleanArtist:::$cleanAlbum';
  }

  /// Retrieves cached bytes from memory LRU or reads from disk.
  static Uint8List? getBytes(String path) {
    if (_memoryImageCache.containsKey(path)) {
      return _memoryImageCache[path];
    }
    try {
      final file = File(path);
      if (file.existsSync()) {
        final bytes = file.readAsBytesSync();
        _putMemoryCache(path, bytes);
        return bytes;
      }
    } catch (_) {}
    return null;
  }

  static void _putMemoryCache(String path, Uint8List bytes) {
    if (_memoryImageCache.length >= _maxMemoryCacheEntries) {
      _memoryImageCache.remove(_memoryImageCache.keys.first);
    }
    _memoryImageCache[path] = bytes;
  }

  /// Clears in-memory caches.
  static void clearMemoryCache() {
    _memoryImageCache.clear();
  }

  /// Clears persistent disk artwork cache and in-memory caches.
  static Future<void> clearCache() async {
    clearMemoryCache();
    try {
      final dir = await getCacheDirectory();
      if (dir.existsSync()) {
        for (final entity in dir.listSync()) {
          try {
            entity.deleteSync(recursive: true);
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  /// Ensures a fallback cover image exists on disk for media session notifications.
  static Future<String?> ensureDefaultArtworkFile() async {
    try {
      final dir = await getCacheDirectory();
      final defaultFile = File('${dir.path}${Platform.pathSeparator}default_cover.png');
      if (defaultFile.existsSync() && defaultFile.lengthSync() > 0) {
        return defaultFile.path;
      }
      final byteData = await rootBundle.load('assets/icons/app_icon.png');
      final bytes = byteData.buffer.asUint8List();
      await defaultFile.writeAsBytes(bytes, flush: true);
      return defaultFile.path;
    } catch (e) {
      debugPrint('[ArtworkCache] Default artwork notice: $e');
      return null;
    }
  }

  /// Synchronous retrieval of default artwork file path if already saved on disk.
  static String? getDefaultArtworkPathSync() {
    try {
      final dir = getSyncCacheDirectory();
      final defaultFile = File('${dir.path}${Platform.pathSeparator}default_cover.png');
      if (defaultFile.existsSync() && defaultFile.lengthSync() > 0) {
        return defaultFile.path;
      }
    } catch (_) {}
    return null;
  }
}
