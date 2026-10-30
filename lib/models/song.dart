import 'dart:typed_data';

/// Model representing a track in the music player.
/// Tracks can be temporary demonstration records ([isDemo] = true),
/// real local imported audio files ([filePath] != null), or restored from
/// the MySQL database ([dbId] != null).
class Song {
  final String id;
  final int? dbId;
  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final int trackNumber;
  final bool isDemo;
  final String? filePath;
  final Uint8List? artworkBytes;
  final String? artworkPath;
  final String fileFormat;
  final int? fileSizeBytes;
  final DateTime? addedAt;
  final bool isAvailable;
  final List<String> genres;
  final List<String> moods;
  final String? language;
  final bool languageVerified;
  final String? secondaryLanguages;
  final String? contentHash;
  final int playCount;
  final String sourceType;

  const Song({
    required this.id,
    this.dbId,
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.trackNumber,
    this.isDemo = false,
    this.filePath,
    this.artworkBytes,
    this.artworkPath,
    this.fileFormat = 'AUDIO',
    this.fileSizeBytes,
    this.addedAt,
    this.isAvailable = true,
    this.genres = const [],
    this.moods = const [],
    this.language,
    this.languageVerified = false,
    this.secondaryLanguages,
    this.contentHash,
    this.playCount = 0,
    this.sourceType = 'LOCAL_FILE',
  });

  String get formattedDuration {
    final minutes = duration.inMinutes;
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Recognized delimiters for splitting collaborating artists.
  /// Explicitly does NOT include '&' or 'and' to preserve artist names like 'Simon & Garfunkel'.
  static const List<String> artistSeparators = [
    ',',
    ';',
    ' feat. ',
    ' ft. ',
    ' featuring ',
  ];

  /// Returns the split individual artists from [artist].
  /// Trims whitespace, deduplicates case-insensitively, and retains the raw artist for track rows.
  List<String> get individualArtists {
    final raw = artist.trim();
    if (raw.isEmpty) return const ['Unknown Artist'];

    List<String> parts = [raw];
    for (final sep in artistSeparators) {
      final List<String> next = [];
      for (final p in parts) {
        if (sep.startsWith(' ') || sep.endsWith(' ')) {
          final regex = RegExp(RegExp.escape(sep), caseSensitive: false);
          next.addAll(p.split(regex));
        } else {
          next.addAll(p.split(sep));
        }
      }
      parts = next;
    }

    final Map<String, String> deduplicated = {};
    for (final part in parts) {
      final cleaned = part.trim();
      if (cleaned.isNotEmpty) {
        final lower = cleaned.toLowerCase();
        if (!deduplicated.containsKey(lower)) {
          deduplicated[lower] = cleaned;
        }
      }
    }

    return deduplicated.values.isEmpty ? [raw] : deduplicated.values.toList();
  }

  bool get hasFile => filePath != null && filePath!.isNotEmpty;

  /// Whether this song has any artwork available (in-memory bytes or persistent file path)
  bool get hasArtwork =>
      (artworkBytes != null && artworkBytes!.isNotEmpty) ||
      (artworkPath != null && artworkPath!.isNotEmpty);

  /// Display string for language tag
  String get displayLanguage => (language != null && language!.trim().isNotEmpty)
      ? language!.trim()
      : 'Unknown / Other';

  /// Creates a Song instance from a FastAPI JSON response dictionary.
  factory Song.fromJson(Map<String, dynamic> json, {Uint8List? artworkBytes, String? artworkPath}) {
    final int? parsedDbId = json['id'] is int
        ? json['id']
        : int.tryParse(json['id']?.toString() ?? '');
    final String title = json['title'] ?? 'Unknown Title';
    final String artist = json['artist_name'] ?? 'Unknown Artist';
    final String album = json['album_title'] ?? 'Unknown Album';
    final int durationMs = json['duration_ms'] ?? 0;
    final int trackNumber = json['track_number'] ?? 1;
    final String? filePath = json['file_path'];
    final String fileFormat = json['file_format'] ?? 'AUDIO';
    final int? fileSizeBytes = json['file_size_bytes'];
    final bool isAvailable = json['is_available'] ?? true;
    final DateTime? addedAt = json['date_added'] != null
        ? DateTime.tryParse(json['date_added'].toString())
        : null;

    final List<String> genres = (json['genres'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    final List<String> moods = (json['moods'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];

    final String? language = json['language'];
    final bool languageVerified = json['language_verified'] ?? false;
    final String? secondaryLanguages = json['secondary_languages'];
    final String? contentHash = json['content_hash'];
    final String? resolvedArtworkPath = json['artwork_path'] ?? json['artworkPath'] ?? artworkPath;
    final int playCount = json['play_count'] ?? 0;
    final String sourceType = json['source_type'] ?? 'LOCAL_FILE';

    return Song(
      id: parsedDbId != null ? 'db_$parsedDbId' : 'local_${filePath.hashCode.abs()}',
      dbId: parsedDbId,
      title: title,
      artist: artist,
      album: album,
      duration: Duration(milliseconds: durationMs),
      trackNumber: trackNumber,
      isDemo: false,
      filePath: filePath,
      artworkBytes: artworkBytes,
      artworkPath: resolvedArtworkPath,
      fileFormat: fileFormat,
      fileSizeBytes: fileSizeBytes,
      addedAt: addedAt,
      isAvailable: isAvailable,
      genres: genres,
      moods: moods,
      language: language,
      languageVerified: languageVerified,
      secondaryLanguages: secondaryLanguages,
      contentHash: contentHash,
      playCount: playCount,
      sourceType: sourceType,
    );
  }

  /// Converts model metadata into payload for POST /api/v1/songs.
  /// Does not send raw audio binary data.
  Map<String, dynamic> toCreatePayload() {
    String cleanFileName = 'track.$fileFormat';
    if (filePath != null && filePath!.isNotEmpty) {
      cleanFileName = filePath!.split(RegExp(r'[/\\]')).last;
    }
    return {
      'title': title,
      'file_path': filePath ?? '',
      'file_name': cleanFileName,
      'file_format': fileFormat,
      'file_size_bytes': fileSizeBytes,
      'duration_ms': duration.inMilliseconds,
      'track_number': trackNumber,
      'artist_name': artist != 'Unknown Artist' ? artist : null,
      'album_title': album != 'Unknown Album' ? album : null,
      'genres': genres,
      'moods': moods,
      'language': language,
      'language_verified': languageVerified,
      'secondary_languages': secondaryLanguages,
      'content_hash': contentHash,
      'artwork_path': artworkPath,
      'play_count': playCount,
      'source_type': sourceType,
    };
  }

  Song copyWith({
    String? id,
    int? dbId,
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    int? trackNumber,
    bool? isDemo,
    String? filePath,
    Uint8List? artworkBytes,
    String? artworkPath,
    String? fileFormat,
    int? fileSizeBytes,
    DateTime? addedAt,
    bool? isAvailable,
    List<String>? genres,
    List<String>? moods,
    String? language,
    bool? languageVerified,
    String? secondaryLanguages,
    String? contentHash,
    int? playCount,
    String? sourceType,
  }) {
    return Song(
      id: id ?? this.id,
      dbId: dbId ?? this.dbId,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      duration: duration ?? this.duration,
      trackNumber: trackNumber ?? this.trackNumber,
      isDemo: isDemo ?? this.isDemo,
      filePath: filePath ?? this.filePath,
      artworkBytes: artworkBytes ?? this.artworkBytes,
      artworkPath: artworkPath ?? this.artworkPath,
      fileFormat: fileFormat ?? this.fileFormat,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      addedAt: addedAt ?? this.addedAt,
      isAvailable: isAvailable ?? this.isAvailable,
      genres: genres ?? this.genres,
      moods: moods ?? this.moods,
      language: language ?? this.language,
      languageVerified: languageVerified ?? this.languageVerified,
      secondaryLanguages: secondaryLanguages ?? this.secondaryLanguages,
      contentHash: contentHash ?? this.contentHash,
      playCount: playCount ?? this.playCount,
      sourceType: sourceType ?? this.sourceType,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Song && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
