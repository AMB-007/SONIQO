import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/playlist.dart';
import '../models/song.dart';

/// Configuration managing platform-appropriate base URLs.
class ApiConfig {
  static String? _overrideBaseUrl;

  /// Default host URL according to platform:
  /// - Windows Desktop: http://127.0.0.1:8000
  /// - Android Emulator: http://10.0.2.2:8000
  static String get baseUrl {
    if (_overrideBaseUrl != null && _overrideBaseUrl!.isNotEmpty) {
      return _overrideBaseUrl!;
    }
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static set baseUrl(String url) {
    _overrideBaseUrl = url;
  }

  static const Duration timeout = Duration(seconds: 4);
}

/// Custom exception for network, timeout, or HTTP errors.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic detail;

  ApiException(this.message, {this.statusCode, this.detail});

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// API client providing typed REST communication with the FastAPI backend.
class ApiClient {
  final http.Client _client;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  void dispose() {
    _client.close();
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Uri _uri(String path, [Map<String, dynamic>? queryParameters]) {
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$cleanPath').replace(queryParameters: queryParameters);
  }

  /// Verifies API server liveness.
  Future<bool> checkHealth() async {
    try {
      final res = await _client.get(_uri('/health')).timeout(ApiConfig.timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Verifies MySQL database connectivity via the backend probe.
  Future<bool> checkDbHealth() async {
    try {
      final res = await _client.get(_uri('/health/db')).timeout(ApiConfig.timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Fetches saved library tracks from the backend.
  Future<List<Song>> fetchSongs({
    int page = 1,
    int limit = 200,
    String? language,
    String? mood,
    String? genre,
    String? sortBy,
  }) async {
    try {
      final queryParams = <String, String>{
        'page': '$page',
        'limit': '$limit',
      };
      if (language != null && language.isNotEmpty) queryParams['language'] = language;
      if (mood != null && mood.isNotEmpty) queryParams['mood'] = mood;
      if (genre != null && genre.isNotEmpty) queryParams['genre'] = genre;
      if (sortBy != null && sortBy.isNotEmpty) queryParams['sort_by'] = sortBy;

      final res = await _client
          .get(_uri('/api/v1/songs', queryParams))
          .timeout(ApiConfig.timeout);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        return items
            .map((json) => Song.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw ApiException('Failed to fetch songs: ${res.statusCode}',
            statusCode: res.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error fetching songs: $e');
    }
  }

  /// Registers an imported track's metadata with the database.
  Future<Song?> createSong(Song song) async {
    if (song.isDemo) return null;

    try {
      final payload = song.toCreatePayload();
      final res = await _client
          .post(_uri('/api/v1/songs'),
              headers: _headers, body: jsonEncode(payload))
          .timeout(ApiConfig.timeout);

      if (res.statusCode == 201) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return Song.fromJson(data, artworkBytes: song.artworkBytes);
      } else if (res.statusCode == 409) {
        // Song already registered in MySQL
        return null;
      } else {
        throw ApiException('Failed to create song: ${res.statusCode}',
            statusCode: res.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error saving song: $e');
    }
  }

  /// Registers a batch of imported songs with the FastAPI backend in a single atomic request.
  /// Returns the saved songs populated with their database IDs and preserved local artwork.
  Future<List<Song>> bulkCreateSongs(List<Song> songs) async {
    final validSongs = songs.where((s) => !s.isDemo).toList();
    if (validSongs.isEmpty) return const [];

    try {
      final payloadList = validSongs.map((s) => s.toCreatePayload()).toList();
      final res = await _client
          .post(
            _uri('/api/v1/library/songs/bulk'),
            headers: _headers,
            body: jsonEncode({'songs': payloadList}),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 201) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final items = data['songs'] as List<dynamic>? ?? [];

        final Map<String, Song> localMap = {
          for (final s in validSongs)
            if (s.filePath != null)
              s.filePath!.toLowerCase().replaceAll('\\', '/'): s
        };

        return items.map((json) {
          final map = json as Map<String, dynamic>;
          final fp = (map['file_path'] as String?)?.toLowerCase().replaceAll('\\', '/');
          final localSong = fp != null ? localMap[fp] : null;
          return Song.fromJson(
            map,
            artworkBytes: localSong?.artworkBytes,
            artworkPath: localSong?.artworkPath,
          );
        }).toList();
      } else {
        throw ApiException('Failed to bulk create songs: ${res.statusCode}',
            statusCode: res.statusCode);
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error saving bulk songs: $e');
    }
  }

  /// Batch updates metadata (language, verification, moods, genres) for multiple tracks in MySQL.
  Future<bool> bulkUpdateSongs({
    required List<int> dbIds,
    String? language,
    bool? languageVerified,
    String? secondaryLanguages,
    List<String>? moods,
    List<String>? genres,
  }) async {
    if (dbIds.isEmpty) return true;
    try {
      final payload = <String, dynamic>{
        'song_ids': dbIds,
      };
      if (language != null) payload['language'] = language;
      if (languageVerified != null) payload['language_verified'] = languageVerified;
      if (secondaryLanguages != null) payload['secondary_languages'] = secondaryLanguages;
      if (moods != null) payload['moods'] = moods;
      if (genres != null) payload['genres'] = genres;

      final res = await _client
          .post(
            _uri('/api/v1/library/songs/bulk-update'),
            headers: _headers,
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));

      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Updates a song's availability status when files are missing/restored.
  Future<bool> updateSongAvailability(int dbId, bool isAvailable) async {
    try {
      final res = await _client
          .patch(_uri('/api/v1/songs/$dbId'),
              headers: _headers, body: jsonEncode({'is_available': isAvailable}))
          .timeout(ApiConfig.timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Fetches all playlists and their ordered tracks.
  Future<List<Playlist>> fetchPlaylists() async {
    try {
      final res = await _client
          .get(_uri('/api/v1/playlists', {'limit': '50'}))
          .timeout(ApiConfig.timeout);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        final List<Playlist> list = [];

        for (final item in items) {
          final pMap = item as Map<String, dynamic>;
          final pId = pMap['id'];
          // Retrieve playlist with tracks
          try {
            final detailRes = await _client
                .get(_uri('/api/v1/playlists/$pId'))
                .timeout(ApiConfig.timeout);
            if (detailRes.statusCode == 200) {
              list.add(Playlist.fromJson(jsonDecode(detailRes.body)));
              continue;
            }
          } catch (_) {}
          list.add(Playlist.fromJson(pMap));
        }
        return list;
      }
      return [];
    } catch (e) {
      throw ApiException('Network error fetching playlists: $e');
    }
  }

  /// Creates a new playlist container in MySQL.
  Future<Playlist?> createPlaylist(String name, {String? description}) async {
    try {
      final res = await _client
          .post(_uri('/api/v1/playlists'),
              headers: _headers,
              body: jsonEncode({'name': name, 'description': description}))
          .timeout(ApiConfig.timeout);

      if (res.statusCode == 201) {
        return Playlist.fromJson(jsonDecode(res.body));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Deletes a playlist in MySQL.
  Future<bool> deletePlaylist(int dbId) async {
    try {
      final res = await _client
          .delete(_uri('/api/v1/playlists/$dbId'))
          .timeout(ApiConfig.timeout);
      return res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// Adds a song to a playlist in MySQL.
  Future<bool> addSongToPlaylist(int playlistDbId, int songDbId,
      {int? position}) async {
    try {
      final payload = {'song_id': songDbId};
      if (position != null) payload['position'] = position;

      final res = await _client
          .post(_uri('/api/v1/playlists/$playlistDbId/songs'),
              headers: _headers, body: jsonEncode(payload))
          .timeout(ApiConfig.timeout);
      return res.statusCode == 201 || res.statusCode == 409;
    } catch (_) {
      return false;
    }
  }

  /// Removes a song from a playlist in MySQL.
  Future<bool> removeSongFromPlaylist(int playlistDbId, int songDbId) async {
    try {
      final res = await _client
          .delete(_uri('/api/v1/playlists/$playlistDbId/songs/$songDbId'))
          .timeout(ApiConfig.timeout);
      return res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// Fetches favorite song database IDs from MySQL.
  Future<Set<int>> fetchFavorites() async {
    try {
      final res = await _client
          .get(_uri('/api/v1/favorites', {'limit': '200'}))
          .timeout(ApiConfig.timeout);

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        return items
            .map((item) => (item['song_id'] as num).toInt())
            .toSet();
      }
      return {};
    } catch (e) {
      throw ApiException('Network error fetching favorites: $e');
    }
  }

  /// Marks a song as favorite in MySQL.
  Future<bool> addFavorite(int songDbId) async {
    try {
      final res = await _client
          .put(_uri('/api/v1/favorites/$songDbId'))
          .timeout(ApiConfig.timeout);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Removes a song from favorites in MySQL.
  Future<bool> removeFavorite(int songDbId) async {
    try {
      final res = await _client
          .delete(_uri('/api/v1/favorites/$songDbId'))
          .timeout(ApiConfig.timeout);
      return res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// Logs a playback event to MySQL.
  Future<bool> recordHistory(int songDbId, {int positionMs = 0}) async {
    try {
      final res = await _client
          .post(_uri('/api/v1/history'),
              headers: _headers,
              body: jsonEncode({
                'song_id': songDbId,
                'playback_position_ms': positionMs,
              }))
          .timeout(ApiConfig.timeout);
      return res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  // ===========================================================================
  // AI Music Analysis Subsystem Methods
  // ===========================================================================

  /// Checks AI analysis subsystem health.
  Future<Map<String, dynamic>?> checkAiHealth() async {
    try {
      final res = await _client.get(_uri('/api/ai/health')).timeout(ApiConfig.timeout);
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Retrieves AI capabilities, supported audio formats, and model status.
  Future<Map<String, dynamic>?> getAiCapabilities() async {
    try {
      final res = await _client.get(_uri('/api/ai/capabilities')).timeout(ApiConfig.timeout);
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Triggers synthetic dataset validation on the backend.
  Future<Map<String, dynamic>?> validateDataset() async {
    try {
      final res = await _client.post(_uri('/api/ai/validate-dataset')).timeout(ApiConfig.timeout * 2);
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Runs experimental multi-task prediction (genre, mood, language).
  Future<Map<String, dynamic>?> predictExperimental(Map<String, dynamic> features) async {
    try {
      final res = await _client
          .post(
            _uri('/api/ai/experimental/predict'),
            headers: _headers,
            body: jsonEncode(features),
          )
          .timeout(ApiConfig.timeout);
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ===========================================================================
  // Smart Library & Collections Subsystem Methods
  // ===========================================================================

  /// Fetches dynamic collection summaries (languages, moods, genres, artists, albums, stats).
  Future<Map<String, dynamic>?> fetchLibraryCollections() async {
    try {
      final res = await _client
          .get(_uri('/api/v1/library/collections'))
          .timeout(ApiConfig.timeout);
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Evaluates smart playlist rules dynamically on the backend.
  Future<List<Song>> evaluateSmartPlaylist(Map<String, dynamic> rulesPayload, {int page = 1, int limit = 100}) async {
    try {
      final res = await _client
          .post(
            _uri('/api/v1/library/smart-playlists/evaluate', {'page': '$page', 'limit': '$limit'}),
            headers: _headers,
            body: jsonEncode(rulesPayload),
          )
          .timeout(ApiConfig.timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        return items.map((j) => Song.fromJson(j as Map<String, dynamic>)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  /// Updates song metadata (e.g. language, verified status, moods, genres).
  Future<Song?> updateSongMetadata(int dbId, Map<String, dynamic> updateFields) async {
    try {
      final res = await _client
          .patch(
            _uri('/api/v1/songs/$dbId'),
            headers: _headers,
            body: jsonEncode(updateFields),
          )
          .timeout(ApiConfig.timeout);
      if (res.statusCode == 200) {
        return Song.fromJson(jsonDecode(res.body));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Registers an imported folder location with the backend.
  Future<bool> registerImportedLocation(String folderPath, {bool isRecursive = true, int songCount = 0}) async {
    try {
      final res = await _client
          .post(
            _uri('/api/v1/library/locations'),
            headers: _headers,
            body: jsonEncode({
              'folder_path': folderPath,
              'is_recursive': isRecursive,
              'song_count': songCount,
            }),
          )
          .timeout(ApiConfig.timeout);
      return res.statusCode == 201 || res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Fetches registered folder locations for rescanning.
  Future<List<Map<String, dynamic>>> fetchImportedLocations() async {
    try {
      final res = await _client
          .get(_uri('/api/v1/library/locations'))
          .timeout(ApiConfig.timeout);
      if (res.statusCode == 200) {
        final list = jsonDecode(res.body) as List<dynamic>;
        return list.map((e) => e as Map<String, dynamic>).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}
