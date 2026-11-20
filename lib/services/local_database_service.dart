import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/playlist.dart';
import '../models/song.dart';

/// Embedded local SQLite database engine for SONIQO.
/// Completely eliminates remote FastAPI/MySQL requirements, enabling 100% offline playback.
class LocalDatabaseService {
  static final LocalDatabaseService instance = LocalDatabaseService._internal();

  LocalDatabaseService._internal();

  factory LocalDatabaseService() => instance;

  Database? _db;
  Future<Database>? _initDbFuture;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _initDbFuture ??= _initDatabase();
    try {
      _db = await _initDbFuture!;
      return _db!;
    } catch (_) {
      _initDbFuture = null;
      rethrow;
    }
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
    _initDbFuture = null;
  }

  @visibleForTesting
  void setDatabaseForTesting(Database? db) {
    _db = db;
    _initDbFuture = db != null ? Future.value(db) : null;
  }

  Future<Database> _initDatabase() async {
    String dbPath;
    try {
      final appDir = await getApplicationDocumentsDirectory();
      dbPath = p.join(appDir.path, 'soniqo_local.db');
    } catch (_) {
      final dbFolder = await getDatabasesPath();
      dbPath = p.join(dbFolder, 'soniqo_local.db');
    }

    final dir = Directory(p.dirname(dbPath));
    if (!dir.existsSync()) {
      try {
        dir.createSync(recursive: true);
      } catch (_) {}
    }

    return await openDatabase(
      dbPath,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS excluded_songs (
            normalized_path TEXT PRIMARY KEY,
            content_hash TEXT,
            excluded_at INTEGER NOT NULL
          );
        ''');
        await db.execute('''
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
        await db.execute('CREATE INDEX IF NOT EXISTS idx_art_state ON artwork_records (state);');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_songs_title ON songs (title COLLATE NOCASE);');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_songs_artist ON songs (artist COLLATE NOCASE);');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_songs_album ON songs (album COLLATE NOCASE);');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_songs_date_added ON songs (date_added DESC);');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_songs_play_count ON songs (play_count DESC);');
        await db.execute('CREATE INDEX IF NOT EXISTS idx_songs_norm_path ON songs (normalized_path);');
        await _purgeDemoRecords(db);
        await _purgeLegacyThemeSettings(db);
      },
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS excluded_songs (
          normalized_path TEXT PRIMARY KEY,
          content_hash TEXT,
          excluded_at INTEGER NOT NULL
        );
      ''');
    }
    if (oldVersion < 3) {
      await db.execute('''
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
      await db.execute('CREATE INDEX IF NOT EXISTS idx_art_state ON artwork_records (state);');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    // 1. Songs table
    batch.execute('''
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
    batch.execute('CREATE INDEX IF NOT EXISTS idx_songs_title ON songs (title COLLATE NOCASE);');
    batch.execute('CREATE INDEX IF NOT EXISTS idx_songs_artist ON songs (artist COLLATE NOCASE);');
    batch.execute('CREATE INDEX IF NOT EXISTS idx_songs_album ON songs (album COLLATE NOCASE);');
    batch.execute('CREATE INDEX IF NOT EXISTS idx_songs_date_added ON songs (date_added DESC);');
    batch.execute('CREATE INDEX IF NOT EXISTS idx_songs_play_count ON songs (play_count DESC);');
    batch.execute('CREATE INDEX IF NOT EXISTS idx_songs_norm_path ON songs (normalized_path);');
    batch.execute('CREATE INDEX IF NOT EXISTS idx_songs_fav ON songs (is_favorite);');
    batch.execute('CREATE INDEX IF NOT EXISTS idx_songs_lang ON songs (language);');

    // 2. Playlists table
    batch.execute('''
      CREATE TABLE IF NOT EXISTS playlists (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        created_at INTEGER NOT NULL
      );
    ''');

    // 3. Playlist Songs Junction
    batch.execute('''
      CREATE TABLE IF NOT EXISTS playlist_songs (
        playlist_id TEXT NOT NULL,
        song_id TEXT NOT NULL,
        position INTEGER NOT NULL,
        PRIMARY KEY (playlist_id, song_id),
        FOREIGN KEY (playlist_id) REFERENCES playlists (id) ON DELETE CASCADE,
        FOREIGN KEY (song_id) REFERENCES songs (id) ON DELETE CASCADE
      );
    ''');
    batch.execute('CREATE INDEX IF NOT EXISTS idx_pl_songs_pos ON playlist_songs (playlist_id, position);');

    // 4. Playback History
    batch.execute('''
      CREATE TABLE IF NOT EXISTS playback_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        song_id TEXT NOT NULL,
        played_at INTEGER NOT NULL,
        duration_listened_ms INTEGER NOT NULL,
        FOREIGN KEY (song_id) REFERENCES songs (id) ON DELETE CASCADE
      );
    ''');
    batch.execute('CREATE INDEX IF NOT EXISTS idx_history_time ON playback_history (played_at DESC);');

    // 5. EQ Presets
    batch.execute('''
      CREATE TABLE IF NOT EXISTS eq_presets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        is_built_in INTEGER NOT NULL DEFAULT 0,
        band_levels_json TEXT NOT NULL,
        bass_boost INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      );
    ''');

    // 6. Key-Value Settings & Profile
    batch.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');

    batch.execute('''
      CREATE TABLE IF NOT EXISTS profile_info (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');

    // 7. Persistent Artwork Records
    batch.execute('''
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
    batch.execute('CREATE INDEX IF NOT EXISTS idx_art_state ON artwork_records (state);');

    await batch.commit(noResult: true);
  }

  /// Purges sample/demo records from songs, playback history, and playlists.
  static Future<void> _purgeDemoRecords(Database db) async {
    try {
      await db.delete('songs', where: "source_type = 'DEMO' OR id LIKE 'demo_%'");
      await db.delete('playback_history', where: "song_id LIKE 'demo_%'");
      await db.delete('playlist_songs', where: "song_id LIKE 'demo_%'");
      await db.delete('app_settings', where: "key = 'last_played_song_id' AND value LIKE 'demo_%'");
    } catch (e) {
      debugPrint('[LocalDB] _purgeDemoRecords notice: $e');
    }
  }

  /// Purges legacy multi-theme preference keys and cached hero/shader settings.
  static Future<void> _purgeLegacyThemeSettings(Database db) async {
    try {
      await db.delete('app_settings',
          where: "key LIKE 'soniqo_%theme%' OR key LIKE 'soniqo_%skin%' OR key LIKE 'soniqo_%effects%' OR key LIKE 'soniqo_%icon%' OR key LIKE 'soniqo_%night%'");
    } catch (e) {
      debugPrint('[LocalDB] _purgeLegacyThemeSettings notice: $e');
    }
  }

  /// Public entry point to ensure legacy theme keys are purged from user databases.
  Future<void> purgeLegacyThemeSettings() async {
    try {
      final db = await database;
      await _purgeLegacyThemeSettings(db);
    } catch (e) {
      debugPrint('[LocalDB] purgeLegacyThemeSettings notice: $e');
    }
  }

  // ===========================================================================
  // SONG OPERATIONS
  // ===========================================================================

  Future<List<Song>> getAllSongs() async {
    try {
      final db = await database;
      final rows = await db.query('songs', orderBy: 'date_added DESC');
      return rows.map(_songFromRow).toList();
    } catch (e) {
      debugPrint('[LocalDB] getAllSongs error: $e');
      return [];
    }
  }

  Future<void> insertSongsBatch(List<Song> songs) async {
    if (songs.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      final now = DateTime.now().millisecondsSinceEpoch;

      for (final s in songs) {
        batch.insert(
          'songs',
          {
            'id': s.id,
            'title': s.title,
            'artist': s.artist,
            'album': s.album,
            'file_path': s.filePath ?? '',
            'normalized_path': s.filePath?.toLowerCase() ?? s.id,
            'file_name': s.filePath != null ? p.basename(s.filePath!) : s.title,
            'file_format': s.fileFormat,
            'file_size_bytes': s.fileSizeBytes,
            'duration_ms': s.duration.inMilliseconds,
            'track_number': s.trackNumber,
            'date_added': s.addedAt?.millisecondsSinceEpoch ?? now,
            'is_favorite': 0,
            'is_available': s.isAvailable ? 1 : 0,
            'artwork_path': s.artworkPath,
            'language': s.language,
            'language_verified': s.languageVerified ? 1 : 0,
            'secondary_languages': s.secondaryLanguages,
            'content_hash': s.contentHash,
            'play_count': s.playCount,
            'source_type': s.sourceType,
            'genres_csv': s.genres.join(','),
            'moods_csv': s.moods.join(','),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> updateSong(Song s) async {
    final db = await database;
    await db.update(
      'songs',
      {
        'title': s.title,
        'artist': s.artist,
        'album': s.album,
        'artwork_path': s.artworkPath,
        'language': s.language,
        'language_verified': s.languageVerified ? 1 : 0,
        'secondary_languages': s.secondaryLanguages,
        'play_count': s.playCount,
        'genres_csv': s.genres.join(','),
        'moods_csv': s.moods.join(','),
      },
      where: 'id = ?',
      whereArgs: [s.id],
    );
  }

  Future<void> setFavorite(String songId, bool isFavorite) async {
    final db = await database;
    await db.update(
      'songs',
      {'is_favorite': isFavorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [songId],
    );
  }

  Future<Set<String>> getFavoriteSongIds() async {
    try {
      final db = await database;
      final rows = await db.query('songs', columns: ['id'], where: 'is_favorite = 1');
      return rows.map((r) => r['id'].toString()).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> recordPlay(String songId, {int durationMs = 0}) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE songs SET play_count = play_count + 1, last_played_at = ? WHERE id = ?',
        [now, songId],
      );
      await txn.insert('playback_history', {
        'song_id': songId,
        'played_at': now,
        'duration_listened_ms': durationMs,
      });
    });
  }

  Future<void> recordPlaybackStart(String songId) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      'songs',
      {'last_played_at': now},
      where: 'id = ?',
      whereArgs: [songId],
    );
  }

  Future<void> bulkUpdateLanguage(
    List<String> songIds,
    String language, {
    bool verified = true,
    String? secondaryLanguages,
  }) async {
    if (songIds.isEmpty) return;
    final db = await database;
    final placeholders = List.filled(songIds.length, '?').join(',');

    await db.rawUpdate(
      '''
      UPDATE songs 
      SET language = ?, language_verified = ?, secondary_languages = COALESCE(?, secondary_languages)
      WHERE id IN ($placeholders)
      ''',
      [language, verified ? 1 : 0, secondaryLanguages, ...songIds],
    );
  }

  // ===========================================================================
  // PLAYLIST OPERATIONS
  // ===========================================================================

  Future<List<Playlist>> getAllPlaylists() async {
    try {
      final db = await database;
      final plRows = await db.query('playlists', orderBy: 'created_at ASC');
      final List<Playlist> results = [];

      for (final pl in plRows) {
        final plId = pl['id'].toString();
        final songRows = await db.rawQuery('''
          SELECT s.* FROM songs s
          INNER JOIN playlist_songs ps ON s.id = ps.song_id
          WHERE ps.playlist_id = ?
          ORDER BY ps.position ASC
        ''', [plId]);

        final songs = songRows.map(_songFromRow).toList();
        // Silently remove legacy empty seed playlists or empty auto-created custom playlists (fix P8)
        final plName = pl['name']?.toString() ?? '';
        if (songs.isEmpty && (plId == 'pl_soniqo_1' || plId == 'pl_soniqo_2' || plName.contains('(Custom)'))) {
          await db.delete('playlists', where: 'id = ?', whereArgs: [plId]);
          continue;
        }
        results.add(
          Playlist(
            id: plId,
            name: pl['name']?.toString() ?? 'Playlist',
            description: pl['description']?.toString(),
            songs: songs,
            createdAt: pl['created_at'] != null
                ? DateTime.fromMillisecondsSinceEpoch(pl['created_at'] as int)
                : DateTime.now(),
          ),
        );
      }
      return results;
    } catch (e) {
      debugPrint('[LocalDB] getAllPlaylists error: $e');
      return [];
    }
  }

  Future<Playlist> createPlaylist(String name, {String? description}) async {
    final db = await database;
    final id = 'pl_${DateTime.now().millisecondsSinceEpoch}';
    final now = DateTime.now().millisecondsSinceEpoch;

    await db.insert('playlists', {
      'id': id,
      'name': name,
      'description': description,
      'created_at': now,
    });

    return Playlist(id: id, name: name, description: description, songs: []);
  }

  Future<void> addSongToPlaylist(String playlistId, String songId) async {
    final db = await database;
    final countRes = await db.rawQuery(
      'SELECT COUNT(*) as cnt FROM playlist_songs WHERE playlist_id = ?',
      [playlistId],
    );
    final pos = Sqflite.firstIntValue(countRes) ?? 0;

    await db.insert(
      'playlist_songs',
      {
        'playlist_id': playlistId,
        'song_id': songId,
        'position': pos,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> removeSongFromPlaylist(String playlistId, String songId) async {
    final db = await database;
    await db.delete(
      'playlist_songs',
      where: 'playlist_id = ? AND song_id = ?',
      whereArgs: [playlistId, songId],
    );
  }

  Future<void> deletePlaylist(String playlistId) async {
    final db = await database;
    await db.delete('playlists', where: 'id = ?', whereArgs: [playlistId]);
  }

  Future<void> renamePlaylist(String playlistId, String newName) async {
    final db = await database;
    await db.update(
      'playlists',
      {'name': newName},
      where: 'id = ?',
      whereArgs: [playlistId],
    );
  }

  Future<void> reorderPlaylistSongs(String playlistId, List<String> songIds) async {
    final db = await database;
    final batch = db.batch();
    for (int i = 0; i < songIds.length; i++) {
      batch.update(
        'playlist_songs',
        {'position': i},
        where: 'playlist_id = ? AND song_id = ?',
        whereArgs: [playlistId, songIds[i]],
      );
    }
    await batch.commit(noResult: true);
  }

  // ===========================================================================
  // SETTINGS & PROFILE
  // ===========================================================================

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query('app_settings', where: 'key = ?', whereArgs: [key]);
    if (rows.isNotEmpty) return rows.first['value']?.toString();
    return null;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Persists full playback state (queue, track, position, modes, speed) atomically.
  Future<void> savePlaybackState(SavedPlaybackState state) async {
    final jsonStr = jsonEncode(state.toMap());
    await setSetting('persisted_playback_state', jsonStr);
  }

  /// Loads the persisted playback state on cold startup.
  Future<SavedPlaybackState?> loadPlaybackState() async {
    final jsonStr = await getSetting('persisted_playback_state');
    if (jsonStr == null || jsonStr.trim().isEmpty) return null;
    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return SavedPlaybackState.fromMap(map);
    } catch (e) {
      debugPrint('[LocalDatabaseService] loadPlaybackState parse notice: $e');
      return null;
    }
  }

  /// Clears saved playback state if user resets or disables auto-resume.
  Future<void> clearPlaybackState() async {
    final db = await database;
    await db.delete('app_settings', where: 'key = ?', whereArgs: ['persisted_playback_state']);
  }

  /// Accumulates real active listening time (in milliseconds) into persistent storage.
  Future<void> addListeningTimeMs(int deltaMs) async {
    if (deltaMs <= 0) return;
    final currentStr = await getSetting('cumulative_listening_ms');
    final currentMs = int.tryParse(currentStr ?? '') ?? 0;
    final newMs = currentMs + deltaMs;
    await setSetting('cumulative_listening_ms', newMs.toString());
  }

  Future<Map<String, dynamic>> getProfileStats() async {
    final db = await database;
    final songsCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM songs')) ?? 0;
    final favCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM songs WHERE is_favorite = 1')) ?? 0;
    final plCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM playlists')) ?? 0;
    final artistsCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(DISTINCT artist) FROM songs')) ?? 0;
    final albumsCount = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(DISTINCT album) FROM songs')) ?? 0;
    final historyMs = Sqflite.firstIntValue(await db.rawQuery('SELECT SUM(duration_listened_ms) FROM playback_history')) ?? 0;
    final accumulatedMsStr = await getSetting('cumulative_listening_ms');
    final accumulatedMs = int.tryParse(accumulatedMsStr ?? '') ?? 0;
    final totalMs = historyMs + accumulatedMs;

    return {
      'totalSongs': songsCount,
      'favorites': favCount,
      'playlists': plCount,
      'artists': artistsCount,
      'albums': albumsCount,
      'listeningTimeMinutes': (totalMs / 60000).round(),
    };
  }

  Future<void> clearSongs() async {
    final db = await database;
    await db.delete('songs');
    await db.delete('playlist_songs');
  }

  Future<void> clearHistory() async {
    final db = await database;
    await db.delete('playback_history');
  }

  /// Permanently removes a song from SONIQO's local library database and playlist associations,
  /// preserving historical listening records where meaningful, and recording an exclusion so it
  /// is not re-imported on future library rescans.
  Future<void> removeSongFromLibrary(String songId, {bool excludeFromFutureScans = true}) async {
    final db = await database;
    await db.transaction((txn) async {
      if (excludeFromFutureScans) {
        final songRows = await txn.query('songs', where: 'id = ?', whereArgs: [songId]);
        if (songRows.isNotEmpty) {
          final sRow = songRows.first;
          final normPath = sRow['normalized_path']?.toString();
          final hash = sRow['content_hash']?.toString();
          if (normPath != null && normPath.isNotEmpty) {
            await txn.insert(
              'excluded_songs',
              {
                'normalized_path': normPath,
                'content_hash': hash,
                'excluded_at': DateTime.now().millisecondsSinceEpoch,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      }
      await txn.delete('playlist_songs', where: 'song_id = ?', whereArgs: [songId]);
      await txn.delete('songs', where: 'id = ?', whereArgs: [songId]);
    });
  }

  /// Batch removes multiple songs from SONIQO's local library.
  Future<void> removeSongsFromLibraryBatch(List<String> songIds, {bool excludeFromFutureScans = true}) async {
    if (songIds.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final songId in songIds) {
        if (excludeFromFutureScans) {
          final songRows = await txn.query('songs', where: 'id = ?', whereArgs: [songId]);
          if (songRows.isNotEmpty) {
            final sRow = songRows.first;
            final normPath = sRow['normalized_path']?.toString();
            final hash = sRow['content_hash']?.toString();
            if (normPath != null && normPath.isNotEmpty) {
              await txn.insert(
                'excluded_songs',
                {
                  'normalized_path': normPath,
                  'content_hash': hash,
                  'excluded_at': DateTime.now().millisecondsSinceEpoch,
                },
                conflictAlgorithm: ConflictAlgorithm.replace,
              );
            }
          }
        }
        await txn.delete('playlist_songs', where: 'song_id = ?', whereArgs: [songId]);
        await txn.delete('songs', where: 'id = ?', whereArgs: [songId]);
      }
    });
  }

  /// Fetches all excluded normalized paths to prevent re-importing on directory rescans.
  Future<Set<String>> getExcludedNormalizedPaths() async {
    try {
      final db = await database;
      final rows = await db.query('excluded_songs', columns: ['normalized_path']);
      return rows.map((r) => r['normalized_path'].toString().toLowerCase()).toSet();
    } catch (_) {
      return {};
    }
  }

  /// Clears all library exclusions so all files can be scanned again if requested.
  Future<void> clearExclusions() async {
    final db = await database;
    await db.delete('excluded_songs');
  }

  // ===========================================================================
  // HELPER DESERIALIZER
  // ===========================================================================

  static Song _songFromRow(Map<String, dynamic> row) {
    final genresCsv = row['genres_csv']?.toString() ?? '';
    final moodsCsv = row['moods_csv']?.toString() ?? '';

    return Song(
      id: row['id'].toString(),
      title: row['title']?.toString() ?? 'Unknown Title',
      artist: row['artist']?.toString() ?? 'Unknown Artist',
      album: row['album']?.toString() ?? 'Unknown Album',
      filePath: row['file_path']?.toString(),
      duration: Duration(milliseconds: row['duration_ms'] as int? ?? 0),
      trackNumber: row['track_number'] as int? ?? 1,
      isDemo: row['source_type'] == 'DEMO',
      fileFormat: row['file_format']?.toString() ?? 'AUDIO',
      fileSizeBytes: row['file_size_bytes'] as int?,
      addedAt: row['date_added'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['date_added'] as int)
          : null,
      isAvailable: (row['is_available'] as int? ?? 1) == 1,
      artworkPath: row['artwork_path']?.toString(),
      language: row['language']?.toString(),
      languageVerified: (row['language_verified'] as int? ?? 0) == 1,
      secondaryLanguages: row['secondary_languages']?.toString(),
      contentHash: row['content_hash']?.toString(),
      playCount: row['play_count'] as int? ?? 0,
      sourceType: row['source_type']?.toString() ?? 'LOCAL_FILE',
      genres: genresCsv.isNotEmpty ? genresCsv.split(',').map((s) => s.trim()).toList() : [],
      moods: moodsCsv.isNotEmpty ? moodsCsv.split(',').map((s) => s.trim()).toList() : [],
    );
  }

  // ===========================================================================
  // ARTWORK RECORDS
  // ===========================================================================

  Future<ArtworkRecord?> getArtworkRecord(String artKey) async {
    try {
      final db = await database;
      final rows = await db.query(
        'artwork_records',
        where: 'art_key = ?',
        whereArgs: [artKey],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        return ArtworkRecord.fromMap(rows.first);
      }
    } catch (e) {
      debugPrint('[LocalDB] getArtworkRecord error: $e');
    }
    return null;
  }

  Future<void> upsertArtworkRecord(ArtworkRecord record) async {
    try {
      final db = await database;
      await db.insert(
        'artwork_records',
        record.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('[LocalDB] upsertArtworkRecord error: $e');
    }
  }

  Future<void> bulkUpsertArtworkRecords(List<ArtworkRecord> records) async {
    if (records.isEmpty) return;
    try {
      final db = await database;
      final batch = db.batch();
      for (final r in records) {
        batch.insert(
          'artwork_records',
          r.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    } catch (e) {
      debugPrint('[LocalDB] bulkUpsertArtworkRecords error: $e');
    }
  }

  Future<Map<String, ArtworkRecord>> getAllArtworkRecords() async {
    final Map<String, ArtworkRecord> result = {};
    try {
      final db = await database;
      final rows = await db.query('artwork_records');
      for (final row in rows) {
        final rec = ArtworkRecord.fromMap(row);
        result[rec.artKey] = rec;
      }
    } catch (e) {
      debugPrint('[LocalDB] getAllArtworkRecords error: $e');
    }
    return result;
  }

  Future<void> updateSongArtworkPath(String songId, String artworkPath) async {
    try {
      final db = await database;
      await db.update(
        'songs',
        {'artwork_path': artworkPath},
        where: 'id = ?',
        whereArgs: [songId],
      );
    } catch (e) {
      debugPrint('[LocalDB] updateSongArtworkPath error: $e');
    }
  }

  Future<void> clearAllArtworkRecords() async {
    try {
      final db = await database;
      await db.delete('artwork_records');
    } catch (e) {
      debugPrint('[LocalDB] clearAllArtworkRecords error: $e');
    }
  }
}

/// Structured container holding full playback queue, index, position, and audio modes
/// for seamless persistent resume across app restarts, swipe-away, or device reboots.
class SavedPlaybackState {
  final List<String> queueTrackIds;
  final List<String> originalQueueTrackIds;
  final int queueIndex;
  final String? currentTrackId;
  final int positionMs;
  final int durationMs;
  final bool isShuffleEnabled;
  final String repeatMode;
  final double playbackSpeed;
  final String sourceDescription;
  final String sourceType;
  final String? sourceId;
  final DateTime timestamp;
  final Map<String, dynamic>? shuffleSessionData;

  const SavedPlaybackState({
    required this.queueTrackIds,
    this.originalQueueTrackIds = const [],
    required this.queueIndex,
    this.currentTrackId,
    required this.positionMs,
    required this.durationMs,
    required this.isShuffleEnabled,
    required this.repeatMode,
    required this.playbackSpeed,
    required this.sourceDescription,
    this.sourceType = 'library',
    this.sourceId,
    required this.timestamp,
    this.shuffleSessionData,
  });

  Map<String, dynamic> toMap() => {
    'queueTrackIds': queueTrackIds,
    'originalQueueTrackIds': originalQueueTrackIds,
    'queueIndex': queueIndex,
    'currentTrackId': currentTrackId,
    'positionMs': positionMs,
    'durationMs': durationMs,
    'isShuffleEnabled': isShuffleEnabled,
    'repeatMode': repeatMode,
    'playbackSpeed': playbackSpeed,
    'sourceDescription': sourceDescription,
    'sourceType': sourceType,
    'sourceId': sourceId,
    'timestamp': timestamp.millisecondsSinceEpoch,
    'shuffleSessionData': shuffleSessionData,
  };

  factory SavedPlaybackState.fromMap(Map<String, dynamic> map) {
    return SavedPlaybackState(
      queueTrackIds: (map['queueTrackIds'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      originalQueueTrackIds: (map['originalQueueTrackIds'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      queueIndex: map['queueIndex'] as int? ?? 0,
      currentTrackId: map['currentTrackId'] as String?,
      positionMs: map['positionMs'] as int? ?? 0,
      durationMs: map['durationMs'] as int? ?? 0,
      isShuffleEnabled: map['isShuffleEnabled'] as bool? ?? false,
      repeatMode: map['repeatMode'] as String? ?? 'off',
      playbackSpeed: (map['playbackSpeed'] as num?)?.toDouble() ?? 1.0,
      sourceDescription: map['sourceDescription'] as String? ?? 'Playing from Library',
      sourceType: map['sourceType'] as String? ?? 'library',
      sourceId: map['sourceId'] as String?,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int? ?? 0),
      shuffleSessionData: map['shuffleSessionData'] != null ? Map<String, dynamic>.from(map['shuffleSessionData'] as Map) : null,
    );
  }
}

/// Persistent metadata record for album or track cover artwork.
class ArtworkRecord {
  final String artKey;
  final String state; // 'none', 'extracted', 'failed'
  final String? filePath;
  final int sizeBytes;
  final int lastCheckedAt;
  final int retryCount;
  final int nextRetryAt;

  const ArtworkRecord({
    required this.artKey,
    required this.state,
    this.filePath,
    this.sizeBytes = 0,
    this.lastCheckedAt = 0,
    this.retryCount = 0,
    this.nextRetryAt = 0,
  });

  factory ArtworkRecord.fromMap(Map<String, dynamic> map) {
    return ArtworkRecord(
      artKey: map['art_key'] as String,
      state: map['state'] as String? ?? 'none',
      filePath: map['file_path'] as String?,
      sizeBytes: (map['size_bytes'] as num?)?.toInt() ?? 0,
      lastCheckedAt: (map['last_checked_at'] as num?)?.toInt() ?? 0,
      retryCount: (map['retry_count'] as num?)?.toInt() ?? 0,
      nextRetryAt: (map['next_retry_at'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'art_key': artKey,
      'state': state,
      'file_path': filePath,
      'size_bytes': sizeBytes,
      'last_checked_at': lastCheckedAt,
      'retry_count': retryCount,
      'next_retry_at': nextRetryAt,
    };
  }

  ArtworkRecord copyWith({
    String? artKey,
    String? state,
    String? filePath,
    int? sizeBytes,
    int? lastCheckedAt,
    int? retryCount,
    int? nextRetryAt,
  }) {
    return ArtworkRecord(
      artKey: artKey ?? this.artKey,
      state: state ?? this.state,
      filePath: filePath ?? this.filePath,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      retryCount: retryCount ?? this.retryCount,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
    );
  }
}
