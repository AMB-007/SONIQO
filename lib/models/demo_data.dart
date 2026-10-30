import 'song.dart';

/// Demonstration records bundled with SONIQO for initial preview.
/// Connected directly to the bundled audio asset so playback works immediately on first launch.
class DemoData {
  DemoData._();

  static const List<Song> initialSongs = [
    Song(
      id: 'demo_1',
      title: 'Midnight Drive',
      artist: 'SONIQO Studio',
      album: 'Night Sessions',
      duration: Duration(minutes: 0, seconds: 12),
      trackNumber: 1,
      isDemo: true,
      filePath: 'assets/audio/soniqo_demo.mp3',
      fileFormat: 'MP3',
      genres: ['Ambient', 'Electronic'],
      moods: ['Night', 'Calm'],
    ),
    Song(
      id: 'demo_2',
      title: 'Monochrome Pulse',
      artist: 'SONIQO Studio',
      album: 'Night Sessions',
      duration: Duration(minutes: 0, seconds: 12),
      trackNumber: 2,
      isDemo: true,
      filePath: 'assets/audio/soniqo_demo.mp3',
      fileFormat: 'MP3',
      genres: ['Minimal', 'Instrumental'],
      moods: ['Focus'],
    ),
    Song(
      id: 'demo_3',
      title: 'Silver Architecture',
      artist: 'Minimal Sound',
      album: 'Acoustic Notes',
      duration: Duration(minutes: 0, seconds: 12),
      trackNumber: 1,
      isDemo: true,
      filePath: 'assets/audio/soniqo_demo.mp3',
      fileFormat: 'MP3',
      genres: ['Acoustic', 'Clean'],
      moods: ['Deep'],
    ),
    Song(
      id: 'demo_4',
      title: 'Quiet Horizon',
      artist: 'Minimal Sound',
      album: 'Acoustic Notes',
      duration: Duration(minutes: 0, seconds: 12),
      trackNumber: 2,
      isDemo: true,
      filePath: 'assets/audio/soniqo_demo.mp3',
      fileFormat: 'MP3',
      genres: ['Ambient'],
      moods: ['Peaceful'],
    ),
  ];
}
