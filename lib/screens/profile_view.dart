import 'package:flutter/material.dart';
import '../services/local_database_service.dart';
import '../theme/app_theme.dart';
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

    // If local database had fewer songs than controller in-memory, update counts from controller
    final totalSongs = _stats['totalSongs'] > 0 ? _stats['totalSongs'] : controller.allSongs.length;
    final totalFavs = controller.favoriteIds.length;
    final totalPlaylists = controller.playlists.length;
    final totalArtists = controller.artistMap.keys.length;
    final totalAlbums = controller.albumMap.keys.length;
    final listeningMins = _stats['listeningTimeMinutes'] ?? 0;

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: PremiumAppBar(
        title: 'Profile',
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_rounded, color: AppColors.silver),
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
                    color: AppColors.elevatedSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                  ),
                  child: Row(
                    children: [
                      // Avatar with Silver Ring
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.silver, width: 1.5),
                          color: AppColors.secondarySurface,
                        ),
                        child: Icon(
                          Icons.person_rounded,
                          size: 32,
                          color: AppColors.porcelain,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _displayName,
                              style: const TextStyle(
                                color: AppColors.primaryText,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Local Offline Library',
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_rounded, color: AppColors.secondaryText, size: 20),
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
                    color: AppColors.elevatedSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                  ),
                  child: Column(
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: _buildStatCell('Tracks', '$totalSongs', Icons.music_note_rounded)),
                            const VerticalDivider(color: AppColors.subtleBorder, width: 1, thickness: 0.8),
                            Expanded(child: _buildStatCell('Favorites', '$totalFavs', Icons.favorite_rounded)),
                            const VerticalDivider(color: AppColors.subtleBorder, width: 1, thickness: 0.8),
                            Expanded(child: _buildStatCell('Playlists', '$totalPlaylists', Icons.queue_music_rounded)),
                          ],
                        ),
                      ),
                      const Divider(color: AppColors.subtleBorder, height: 1, thickness: 0.8),
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(child: _buildStatCell('Artists', '$totalArtists', Icons.person_rounded)),
                            const VerticalDivider(color: AppColors.subtleBorder, width: 1, thickness: 0.8),
                            Expanded(child: _buildStatCell('Albums', '$totalAlbums', Icons.album_rounded)),
                            const VerticalDivider(color: AppColors.subtleBorder, width: 1, thickness: 0.8),
                            Expanded(
                              child: _buildStatCell(
                                'Listened',
                                listeningMins > 60 ? '${(listeningMins / 60).toStringAsFixed(1)}h' : '${listeningMins}m',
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
                              borderRadius: BorderRadius.circular(12),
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
                                      style: const TextStyle(
                                        color: AppColors.primaryText,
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
                                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 10),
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
                          color: AppColors.elevatedSurface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.history_rounded,
                              size: 36,
                              color: AppColors.textDisabled,
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'No Listening History Yet',
                              style: TextStyle(
                                color: AppColors.primaryText,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Start playing tracks from your library to track your listening history and top songs.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextButton.icon(
                              onPressed: () => controller.setNavIndex(1),
                              icon: const Icon(Icons.library_music_rounded, size: 16, color: AppColors.accent),
                              label: const Text(
                                'Browse Library',
                                style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600),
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
                    color: AppColors.elevatedSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.equalizer_rounded, color: AppColors.silver),
                          title: const Text('Audio Equalizer', style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: const Text('Hardware DSP filter & presets', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
                          onTap: () => controller.setNavIndex(3),
                        ),
                        const Divider(color: AppColors.subtleBorder, height: 1),
                        ListTile(
                          leading: const Icon(Icons.folder_rounded, color: AppColors.silver),
                          title: const Text('Music Library & Folders', style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: const Text('Manage scanned storage locations', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
                          onTap: () => controller.setNavIndex(1),
                        ),
                        const Divider(color: AppColors.subtleBorder, height: 1),
                        ListTile(
                          leading: const Icon(Icons.settings_rounded, color: AppColors.silver),
                          title: const Text('Application Settings', style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w600, fontSize: 14)),
                          subtitle: const Text('Audio focus, cache, exclusions, reset', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                          trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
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
    );
  }

  Widget _buildStatCell(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: AppColors.silver),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.primaryText,
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  void _showEditNameDialog(BuildContext context) {
    final textController = TextEditingController(text: _displayName);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.elevatedSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.subtleBorder, width: 1),
          ),
          title: const Text(
            'Edit Profile Name',
            style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w700),
          ),
          content: TextField(
            controller: textController,
            autofocus: true,
            style: const TextStyle(color: AppColors.primaryText),
            decoration: const InputDecoration(
              hintText: 'Enter your listener name',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.porcelain,
                foregroundColor: AppColors.primaryBackground,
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
