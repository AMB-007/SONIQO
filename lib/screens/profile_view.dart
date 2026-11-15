import '../widgets/themed_surface.dart';
import 'package:flutter/material.dart';
import '../services/local_database_service.dart';
import '../theme/theme_manager.dart';
import '../utils/app_strings.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import 'artist_detail_view.dart';
import 'settings_view.dart';

/// Minimalist local-only Profile view displaying genuine music listening statistics,
/// listening history, and local preferences without cloud authentication.
/// Styled in pure monochrome obsidian & silver.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  String _displayName = 'Audiophile';
  Map<String, dynamic> _stats = {
    'totalSongs': 0,
    'favorites': 0,
    'playlists': 0,
    'artists': 0,
    'albums': 0,
    'listeningTimeMinutes': 0,
  };
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    try {
      final name = await LocalDatabaseService.instance.getSetting('profile_name');
      final stats = await LocalDatabaseService.instance.getProfileStats();
      if (mounted) {
        setState(() {
          if (name != null && name.isNotEmpty) {
            _displayName = name;
          }
          _stats = stats;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);

    final totalSongs = controller.totalSongsCount;
    final totalFavs = controller.totalFavoritesCount;
    final totalPlaylists = controller.totalPlaylistsCount;
    final totalArtists = controller.totalArtistsCount;
    final totalAlbums = controller.totalAlbumsCount;
    final listeningMins = _stats['listeningTimeMinutes'] ?? 0;

    final theme = context.soniqo;
    return ThemedBackground(
      showAmbient: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: PremiumAppBar(
        title: 'Profile',
        actions: [
          IconButton(
            icon: Icon(Icons.settings_rounded, color: theme.accent),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsView()),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _isLoading
          ? const PremiumLoadingState(message: 'Loading statistics...')
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              children: [
                // 1. Profile Header
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.surfaceRaised,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(color: theme.border, width: 0.8),
                  ),
                  child: Row(
                    children: [
                      // Square Monogram Avatar
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.zero,
                          border: Border.all(color: theme.border, width: 1.0),
                          color: theme.surface,
                        ),
                        child: Center(
                          child: Text(
                            AppColors.initials(_displayName),
                            style: TextStyle(
                              fontFamily: AppTypography.monoFont,
                              color: theme.textPrimary,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _displayName,
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Local Offline Library',
                              style: TextStyle(
                                color: theme.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.edit_rounded, color: theme.textSecondary, size: 20),
                        tooltip: 'Edit Name',
                        onPressed: () => _showEditNameDialog(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 2. Real Listening Statistics (Unified Luxury Grid)
                const PremiumSectionHeader(title: 'Listening Statistics'),
                Container(
                  decoration: BoxDecoration(
                    color: theme.surfaceRaised,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(color: theme.border, width: 0.8),
                  ),
                  child: Column(
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: _buildStatCell(theme, 'Tracks', '$totalSongs', Icons.music_note_rounded, onTap: () => controller.setNavIndex(1))),
                            VerticalDivider(color: theme.border, width: 1, thickness: 0.8),
                            Expanded(child: _buildStatCell(theme, 'Liked Songs', '$totalFavs', Icons.favorite_rounded, onTap: () => controller.setNavIndex(2))),
                            VerticalDivider(color: theme.border, width: 1, thickness: 0.8),
                            Expanded(child: _buildStatCell(theme, 'Playlists', '$totalPlaylists', Icons.queue_music_rounded, onTap: () => controller.setNavIndex(2))),
                          ],
                        ),
                      ),
                      Divider(color: theme.border, height: 1, thickness: 0.8),
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: _buildStatCell(theme, 'Artists', '$totalArtists', Icons.person_rounded, onTap: () => controller.setNavIndex(1))),
                            VerticalDivider(color: theme.border, width: 1, thickness: 0.8),
                            Expanded(child: _buildStatCell(theme, 'Albums', '$totalAlbums', Icons.album_rounded, onTap: () => controller.setNavIndex(1))),
                            VerticalDivider(color: theme.border, width: 1, thickness: 0.8),
                            Expanded(
                              child: _buildStatCell(
                                theme,
                                'Listened',
                                listeningMins >= 60 ? '${(listeningMins / 60).toStringAsFixed(1)}h' : '${listeningMins}m',
                                Icons.timer_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 3. Top Artists Breakdown
                if (controller.artistMap.isNotEmpty) ...[
                  PremiumSectionHeader(
                    title: 'Top Artists',
                    actionText: 'View All',
                    onAction: () => controller.setNavIndex(1),
                  ),
                  SizedBox(
                    height: 120,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: () {
                        final sortedArtists = controller.artistMap.entries.toList()
                          ..sort((a, b) => b.value.length.compareTo(a.value.length));
                        return sortedArtists.take(6).map((entry) {
                          final artistName = entry.key;
                          final songs = entry.value;
                          final repArt = songs.firstWhere((s) => s.hasArtwork, orElse: () => songs.first).artworkPath;
                          final repBytes = songs.firstWhere((s) => s.hasArtwork, orElse: () => songs.first).artworkBytes;
                          return Padding(
                            padding: const EdgeInsets.only(right: 14),
                            child: InkWell(
                              borderRadius: BorderRadius.zero,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => ArtistDetailView(
                                      artistName: artistName,
                                      songs: songs,
                                    ),
                                  ),
                                );
                              },
                              child: Column(
                                children: [
                                  ArtistAvatar(
                                    name: artistName,
                                    size: 64,
                                    artworkPath: repArt,
                                    artworkBytes: repBytes,
                                  ),
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    width: 76,
                                    child: Text(
                                      artistName,
                                      style: TextStyle(
                                        color: theme.textPrimary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  Text(
                                    AppStrings.tracks(songs.length),
                                    style: TextStyle(color: theme.textSecondary, fontSize: 10),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList();
                      }(),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                // 4. Most Played Tracks or Empty Listening History State
                () {
                  final mostPlayed = controller.allSongs.where((s) => s.playCount > 0).toList()
                    ..sort((a, b) => b.playCount.compareTo(a.playCount));

                  if (mostPlayed.isEmpty && controller.recentlyPlayed.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                        decoration: BoxDecoration(
                          color: theme.surfaceRaised,
                          borderRadius: BorderRadius.zero,
                          border: Border.all(color: theme.border, width: 0.8),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.history_rounded,
                              size: 36,
                              color: theme.textDisabled,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No Listening History Yet',
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Start playing tracks from your library to track your listening history and top songs.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: theme.textSecondary,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextButton.icon(
                              onPressed: () => controller.setNavIndex(1),
                              icon: Icon(Icons.library_music_rounded, size: 16, color: theme.accent),
                              label: Text(
                                'Browse Library',
                                style: TextStyle(color: theme.accent, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  if (mostPlayed.isEmpty) return const SizedBox.shrink();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PremiumSectionHeader(
                        title: 'Most Played',
                        actionText: 'View All',
                        onAction: () => controller.setNavIndex(1),
                      ),
                      ...mostPlayed.take(4).map((song) {
                        final isPlaying = controller.currentSong?.id == song.id && controller.isPlaying;
                        return PremiumSongTile(
                          song: song,
                          isPlaying: isPlaying,
                          isFavorite: controller.isFavorite(song.id),
                          onTap: () => controller.playSong(
                            song,
                            queueContext: mostPlayed,
                            sourceContext: 'Playing from Profile',
                          ),
                          onFavoriteToggle: () => controller.toggleFavorite(song.id),
                        );
                      }),
                      const SizedBox(height: 18),
                    ],
                  );
                }(),

                // 5. Recently Played Tracks
                if (controller.recentlyPlayed.isNotEmpty) ...[
                  PremiumSectionHeader(
                    title: 'Recently Listened',
                    actionText: 'View All',
                    onAction: () {
                      controller.setNavIndex(1); // switch to library
                    },
                  ),
                  ...controller.recentlyPlayed.take(4).map((song) {
                    final isPlaying = controller.currentSong?.id == song.id && controller.isPlaying;
                    return PremiumSongTile(
                      song: song,
                      isPlaying: isPlaying,
                      isFavorite: controller.isFavorite(song.id),
                      onTap: () => controller.playSong(
                        song,
                        queueContext: controller.recentlyPlayed,
                        sourceContext: 'Playing from Recently Listened',
                      ),
                      onFavoriteToggle: () => controller.toggleFavorite(song.id),
                    );
                  }),
                  const SizedBox(height: 18),
                ],

                // 6. Quick Actions & Preferences
                const PremiumSectionHeader(title: 'Preferences'),
                Container(
                  decoration: BoxDecoration(
                    color: theme.surfaceRaised,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(color: theme.border, width: 0.8),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(Icons.equalizer_rounded, color: theme.accent),
                          title: Text('Audio Equalizer', style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: Text('Hardware DSP filter & presets', style: TextStyle(color: theme.textSecondary, fontSize: 12)),
                          trailing: Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                          onTap: () => controller.setNavIndex(3),
                        ),
                        Divider(color: theme.border, height: 1),
                        ListTile(
                          leading: Icon(Icons.folder_rounded, color: theme.accent),
                          title: Text('Music Library & Folders', style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: Text('Manage scanned storage locations', style: TextStyle(color: theme.textSecondary, fontSize: 12)),
                          trailing: Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                          onTap: () => controller.setNavIndex(1),
                        ),
                        Divider(color: theme.border, height: 1),
                        ListTile(
                          leading: Icon(Icons.settings_rounded, color: theme.accent),
                          title: Text('Application Settings', style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: Text('Audio focus, cache, exclusions, reset', style: TextStyle(color: theme.textSecondary, fontSize: 12)),
                          trailing: Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const SettingsView()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
      ),
    );
  }

  Widget _buildStatCell(SoniqoTheme theme, String label, String value, IconData icon, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: theme.accent),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void _showEditNameDialog(BuildContext context) {
    final theme = context.soniqo;
    final textController = TextEditingController(text: _displayName);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: theme.surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.zero,
            side: BorderSide(color: theme.border, width: 1),
          ),
          title: Text(
            'Edit Profile Name',
            style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700),
          ),
          content: TextField(
            controller: textController,
            autofocus: true,
            style: TextStyle(color: theme.textPrimary),
            decoration: InputDecoration(
              hintText: 'Enter your listener name',
              hintStyle: TextStyle(color: theme.textDisabled),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel', style: TextStyle(color: theme.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.accent,
                foregroundColor: theme.onAccent,
              ),
              onPressed: () async {
                final newName = textController.text.trim();
                if (newName.isNotEmpty) {
                  await LocalDatabaseService.instance.setSetting('profile_name', newName);
                  setState(() => _displayName = newName);
                }
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }
}
