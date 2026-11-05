import 'song.dart';

/// Playlist model supporting both in-memory and MySQL-backed persistence.
class Playlist {
  final String id;
  final int? dbId;
  final String name;
  final String? description;
  final List<Song> songs;
  final DateTime createdAt;
  final bool isPinned;
  final bool isSystem;
  final bool isFolder;

  Playlist({
    required this.id,
    this.dbId,
    required this.name,
    this.description,
    List<Song>? songs,
    DateTime? createdAt,
    this.isPinned = false,
    this.isSystem = false,
    this.isFolder = false,
  })  : songs = songs ?? [],
        createdAt = createdAt ?? DateTime.now();

  factory Playlist.fromJson(Map<String, dynamic> json, {List<Song>? songs}) {
    final int? parsedDbId = json['id'] is int
        ? json['id']
        : int.tryParse(json['id']?.toString() ?? '');
    final String name = json['name'] ?? 'Untitled Playlist';
    final String? description = json['description'];
    final DateTime? createdAt = json['created_at'] != null
        ? DateTime.tryParse(json['created_at'].toString())
        : null;

    final List<Song> loadedSongs = [];
    if (songs != null) {
      loadedSongs.addAll(songs);
    } else if (json['songs'] is List) {
      for (final item in json['songs']) {
        if (item is Map<String, dynamic> && item['song'] is Map<String, dynamic>) {
          loadedSongs.add(Song.fromJson(item['song']));
        }
      }
    }

    return Playlist(
      id: parsedDbId != null ? 'pl_db_$parsedDbId' : 'pl_${DateTime.now().millisecondsSinceEpoch}',
      dbId: parsedDbId,
      name: name,
      description: description,
      songs: loadedSongs,
      createdAt: createdAt,
    );
  }

  Playlist copyWith({
    String? id,
    int? dbId,
    String? name,
    String? description,
    List<Song>? songs,
    DateTime? createdAt,
    bool? isPinned,
    bool? isSystem,
    bool? isFolder,
  }) {
    return Playlist(
      id: id ?? this.id,
      dbId: dbId ?? this.dbId,
      name: name ?? this.name,
      description: description ?? this.description,
      songs: songs != null ? List<Song>.from(songs) : List<Song>.from(this.songs),
      createdAt: createdAt ?? this.createdAt,
      isPinned: isPinned ?? this.isPinned,
      isSystem: isSystem ?? this.isSystem,
      isFolder: isFolder ?? this.isFolder,
    );
  }
}
