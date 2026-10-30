/// Centralized string constants, pluralization utilities, and localization helpers
/// for the SONIQO music player.
class AppStrings {
  const AppStrings._();

  // App Identity
  static const String appName = 'SONIQO';
  static const String appTagline = 'Offline Local Audio Architecture';

  // Navigation
  static const String navHome = 'Home';
  static const String navLibrary = 'Library';
  static const String navPlaylists = 'Playlists';
  static const String navEqualizer = 'Equalizer';
  static const String navProfile = 'Profile';

  // Library Tabs
  static const String tabSongs = 'Tracks';
  static const String tabAlbums = 'Albums';
  static const String tabArtists = 'Artists';
  static const String tabFolders = 'Folders';

  // Header / Source contexts
  static const String playingFromLibrary = 'Playing from Library';
  static const String playingFromFavorites = 'Playing from Favorites';
  static const String playingFromQueue = 'Playing from Queue';
  static String playingFromPlaylist(String name) => 'Playing from $name';
  static String playingFromAlbum(String name) => 'Playing from $name';
  static String playingFromArtist(String name) => 'Playing from $name';

  // Pluralization Utilities
  static String pluralize(int count, String singular, [String? plural]) {
    final p = plural ?? '${singular}s';
    return count == 1 ? '$count $singular' : '$count $p';
  }

  static String tracks(int count) => pluralize(count, 'track', 'tracks');
  static String songs(int count) => pluralize(count, 'song', 'songs');
  static String albums(int count) => pluralize(count, 'album', 'albums');
  static String artists(int count) => pluralize(count, 'artist', 'artists');
  static String playlists(int count) => pluralize(count, 'playlist', 'playlists');
  static String folders(int count) => pluralize(count, 'folder', 'folders');
  static String releases(int count) => pluralize(count, 'release', 'releases');

  // Common Dialogs & Actions
  static const String cancel = 'Cancel';
  static const String confirm = 'Confirm';
  static const String delete = 'Delete';
  static const String save = 'Save';
  static const String close = 'Close';
}
