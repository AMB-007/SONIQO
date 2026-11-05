import 'package:music_player/models/song.dart';

/// Test fixtures for unit tests requiring mock song objects.
/// Never used in production or user-facing library code.
class DemoData {
  DemoData._();

  static const List<Song> initialSongs = [
    Song(
      id: 'demo_1',
      title: 'Midnight Drive',
      artist: 'SONIQO Studio',
      album: 'Night Sessions',
      duration: Duration(seconds: 12),
      trackNumber: 1,
      filePath: 'assets/audio/soniqo_demo.mp3',
      fileFormat: 'MP3',
      language: 'English',
      isAvailable: true,
      genres: ['Ambient', 'Electronic'],
    ),
    Song(
      id: 'demo_2',
      title: 'Monochrome Pulse',
      artist: 'Minimal Sound',
      album: 'Obsidian Textures',
      duration: Duration(seconds: 12),
      trackNumber: 2,
      filePath: 'assets/audio/soniqo_demo.mp3',
      fileFormat: 'MP3',
      language: 'Instrumental',
      isAvailable: true,
      genres: ['Minimal', 'Focus'],
    ),
    Song(
      id: 'demo_3',
      title: 'Silver Architecture',
      artist: 'SONIQO Studio',
      album: 'Night Sessions',
      duration: Duration(seconds: 12),
      trackNumber: 3,
      filePath: 'assets/audio/soniqo_demo.mp3',
      fileFormat: 'MP3',
      language: 'English',
      isAvailable: true,
      genres: ['Soundtrack'],
    ),
  ];
}
