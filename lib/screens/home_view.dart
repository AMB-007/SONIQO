import '../widgets/themed_surface.dart';
import '../widgets/themed_icon.dart';
import '../widgets/themed_liked_cover.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../models/song.dart';
import '../theme/theme_manager.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import '../widgets/import_music_dialog.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/soniqo_brand_assets.dart';
import 'album_detail_view.dart';
import 'artist_detail_view.dart';
import 'now_playing_view.dart';

/// SONIQO 2.0 Monochrome Home experience.
/// An intentional, personal listening space showcasing real local music data,
/// continue listening, recently played tracks, playlists, and album collections.
class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final greeting = _getGreeting();
    final currentSong = controller.currentSong;
    final recentlyPlayed = controller.recentlyPlayed;
    final favorites = controller.favoriteSongs;
    final playlists = controller.playlists;
    final allSongs = controller.allSongs;
    final albums = controller.albumMap;
    final artists = controller.artistMap;

    final theme = context.soniqo;

    return ThemedBackground(
      showAmbient: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 18,
        title: Row(
          children: [
            SoniqoEmblem(
              size: 24,
              color: theme.textPrimary,
              showOrbitalRing: true,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SoniqoWordmark(
                    fontSize: 16,
                    letterSpacing: 3.5,
                    fontWeight: FontWeight.w800,
                    color: theme.textPrimary,
                  ),
                  Text(
                    greeting,
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontSize: 11,
                      letterSpacing: 0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ThemedIconButton(
            icon: SoniqoIcon.search,
            color: theme.textPrimary,
            size: 22,
            tooltip: 'Search Library',
            onPressed: () => controller.setNavIndex(1),
          ),
          ThemedIconButton(
            icon: SoniqoIcon.importMusic,
            color: theme.accent,
            size: 22,
            tooltip: 'Import Music',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => const ImportMusicDialog(),
              );
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: allSongs.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SoniqoEmblem(
                      size: 68,
                      color: theme.accent,
                      showOrbitalRing: true,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Your Music Library is Quiet',
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'SONIQO operates 100% offline. Import your local MP3, FLAC, WAV, M4A, or AAC audio tracks to begin listening.',
                      style: TextStyle(
                        color: theme.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.surfaceRaised,
                        foregroundColor: theme.textPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                          side: BorderSide(color: theme.border, width: 1),
                        ),
                      ),
                      icon: Icon(Icons.drive_folder_upload_rounded, color: theme.accent, size: 18),
                      label: const Text('Import Music Folder', style: TextStyle(fontWeight: FontWeight.w600)),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => const ImportMusicDialog(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              children: [
                // 1. Continue Listening Hero Card
                if (currentSong != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildContinueListeningCard(context, controller, currentSong),
                  ),
                  const SizedBox(height: 18),
                ],

                // 2. Playlists Carousel (Liked Songs + User Playlists + Folder Playlists sorted A–Z)
                Builder(
                  builder: (context) {
                    final otherPlaylists = [
                      ...playlists,
                      ...controller.folderPlaylists,
                    ]..sort((a, b) => compareAlphabetical(a.name, b.name));
                    final allDisplayPlaylists = [
                      controller.likedSongsPlaylist,
                      ...otherPlaylists,
                    ];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PremiumSectionHeader(
                          title: 'Playlists',
                          actionText: 'Browse',
                          onAction: () => controller.setNavIndex(2),
                        ),
                        SizedBox(
                          height: 185,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: allDisplayPlaylists.length,
                            itemBuilder: (context, idx) {
                              final pl = allDisplayPlaylists[idx];
                              if (pl.isSystem) {
                                return PremiumPlaylistCard(
                                  title: pl.name,
                                  songCount: pl.songs.length,
                                  customArtwork: const ThemedLikedCover(size: 124, borderRadius: 0),
                                  onTap: () => controller.setNavIndex(2),
                                );
                              }
                              final firstCover = pl.songs.isNotEmpty ? pl.songs.first.artworkPath : null;
                              return PremiumPlaylistCard(
                                title: pl.name,
                                songCount: pl.songs.length,
                                artworkPath: firstCover,
                                onTap: () => controller.setNavIndex(2),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    );
                  },
                ),

                // 3. Recently Played Horizontal Carousel (smooth animated entrance to prevent layout jump)
                AnimatedSize(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeInOutCubic,
                  child: recentlyPlayed.isEmpty
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PremiumSectionHeader(
                              title: 'Recently Played',
                              actionText: 'See All',
                              onAction: () => controller.setNavIndex(1),
                            ),
                            SizedBox(
                              height: 185,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: recentlyPlayed.take(8).length,
                                itemBuilder: (context, idx) {
                                  final song = recentlyPlayed[idx];
                                  return PremiumAlbumCard(
                                    title: song.title,
                                    artist: song.artist,
                                    artworkPath: song.artworkPath,
                                    artworkBytes: song.artworkBytes,
                                    onTap: () => controller.playSong(
                                      song,
                                      queueContext: recentlyPlayed,
                                      sourceContext: 'Playing from Recently Played',
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 20),
                          ],
                        ),
                ),

                // 4. Quick Favorites Preview
                if (favorites.isNotEmpty) ...[
                  PremiumSectionHeader(
                    title: 'LIKED SONGS',
                    actionText: AppStrings.songs(favorites.length),
                    onAction: () => controller.setNavIndex(1),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: favorites.take(4).map((song) {
                        final isCur = controller.currentSong?.id == song.id && controller.isPlaying;
                        return PremiumSongTile(
                          song: song,
                          isPlaying: isCur,
                          isFavorite: true,
                          onTap: () => controller.playSong(
                            song,
                            queueContext: favorites,
                            sourceContext: 'Playing from Favorites',
                          ),
                          onFavoriteToggle: () => controller.toggleFavorite(song.id),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // 5. Featured Albums
                if (albums.isNotEmpty) ...[
                  PremiumSectionHeader(
                    title: 'Albums',
                    actionText: AppStrings.albums(albums.length),
                    onAction: () {
                      controller.setNavIndex(1);
                    },
                  ),
                  SizedBox(
                    height: 185,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: albums.keys.take(8).length,
                      itemBuilder: (context, idx) {
                        final albumName = albums.keys.elementAt(idx);
                        final albumSongs = albums[albumName]!;
                        final coverPath = albumSongs.firstWhere((s) => s.hasArtwork, orElse: () => albumSongs.first).artworkPath;
                        return PremiumAlbumCard(
                          title: albumName,
                          artist: albumSongs.first.artist,
                          songCount: albumSongs.length,
                          artworkPath: coverPath,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AlbumDetailView(
                                  albumName: albumName,
                                  songs: albumSongs,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // 6. Featured Artists
                if (artists.isNotEmpty) ...[
                  PremiumSectionHeader(
                    title: 'Artists',
                    actionText: AppStrings.artists(artists.length),
                    onAction: () => controller.setNavIndex(1),
                  ),
                  SizedBox(
                    height: 145,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: artists.keys.take(8).length,
                      itemBuilder: (context, idx) {
                        final artistName = artists.keys.elementAt(idx);
                        final artistSongs = artists[artistName]!;
                        return Padding(
                          padding: const EdgeInsets.only(right: 14),
                          child: InkWell(
                            borderRadius: BorderRadius.zero,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ArtistDetailView(
                                    artistName: artistName,
                                    songs: artistSongs,
                                  ),
                                ),
                              );
                            },
                            child: Column(
                              children: [
                                ArtistAvatar(
                                  name: artistName,
                                  size: 82,
                                  artworkPath: artistSongs.firstWhere((s) => s.hasArtwork, orElse: () => artistSongs.first).artworkPath,
                                  artworkBytes: artistSongs.firstWhere((s) => s.hasArtwork, orElse: () => artistSongs.first).artworkBytes,
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: 88,
                                  child: Text(
                                    artistName,
                                    style: TextStyle(
                                      color: theme.textPrimary,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 7. Shuffle All Hero Action Button
                _buildShuffleAllButton(context, controller),
                const SizedBox(height: 16),
              ],
            ),
      ),
    );
  }

  Widget _buildShuffleAllButton(BuildContext context, MusicPlayerController controller) {
    final theme = context.soniqo;
    final allSongs = controller.allSongs;
    if (allSongs.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ThemedSurface(
        variant: ThemedSurfaceVariant.card,
        onTap: () {
          HapticFeedback.mediumImpact();
          controller.shufflePlay(allSongs);
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
              backgroundColor: theme.surfaceRaised,
              content: Row(
                children: [
                  ThemedIcon(icon: SoniqoIcon.shuffle, size: 16, color: theme.accent),
                  const SizedBox(width: 10),
                  Text(
                    'Shuffling all ${allSongs.length} songs',
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: theme.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.zero,
              ),
              child: Center(
                child: ThemedIcon(
                  icon: SoniqoIcon.shuffle,
                  size: 20,
                  color: theme.accent,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Shuffle All',
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Play entire library in random order (${allSongs.length} tracks)',
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            ThemedIcon(
              icon: SoniqoIcon.play,
              size: 16,
              color: theme.accent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContinueListeningCard(
    BuildContext context,
    MusicPlayerController controller,
    Song song,
  ) {
    final isPlaying = controller.isPlaying;
    final dur = controller.currentDuration > Duration.zero ? controller.currentDuration : song.duration;
    final theme = context.soniqo;

    return InkWell(
      borderRadius: BorderRadius.zero,
      onTap: () {
        Navigator.of(context).push(
          PageRouteBuilder(
            opaque: true,
            transitionDuration: const Duration(milliseconds: 280),
            reverseTransitionDuration: const Duration(milliseconds: 240),
            pageBuilder: (ctx, anim, secAnim) => const NowPlayingView(),
            transitionsBuilder: (ctx, anim, secAnim, child) {
              final slide = Tween<Offset>(
                begin: const Offset(0.0, 1.0),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
              final fade = Tween<double>(
                begin: 0.0,
                end: 1.0,
              ).animate(CurvedAnimation(parent: anim, curve: const Interval(0.0, 0.65, curve: Curves.easeOut)));
              return SlideTransition(
                position: slide,
                child: FadeTransition(opacity: fade, child: child),
              );
            },
          ),
        );
      },
      child: ThemedSurface(
        variant: ThemedSurfaceVariant.cardRaised,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ThemedIcon(icon: SoniqoIcon.play, size: 12, color: theme.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'CONTINUE LISTENING',
                    style: TextStyle(
                      color: theme.accent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (dur > Duration.zero)
                  ValueListenableBuilder<Duration>(
                    valueListenable: controller.positionNotifier,
                    builder: (context, livePos, _) {
                      return Text(
                        '${_formatDuration(livePos)} / ${_formatDuration(dur)}',
                        style: TextStyle(
                          color: theme.textSecondary,
                          fontSize: 11,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.border, width: 1.0),
                    borderRadius: BorderRadius.zero,
                  ),
                  child: PremiumArtwork(
                    artworkPath: song.artworkPath,
                    artworkBytes: song.artworkBytes,
                    size: 54,
                    borderRadius: 0,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${song.artist} • ${song.album}',
                        style: TextStyle(
                          color: theme.textSecondary,
                          fontSize: 12.5,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                ThemedIconButton(
                  icon: isPlaying ? SoniqoIcon.pauseCircle : SoniqoIcon.playCircle,
                  color: theme.accent,
                  size: 40,
                  tooltip: isPlaying ? 'Pause' : 'Play',
                  onPressed: () => controller.togglePlayPause(),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ValueListenableBuilder<Duration>(
              valueListenable: controller.positionNotifier,
              builder: (context, livePos, _) {
                final liveProg = dur.inMilliseconds > 0
                    ? (livePos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0)
                    : 0.0;
                return ClipRRect(
                  borderRadius: BorderRadius.zero,
                  child: LinearProgressIndicator(
                    value: liveProg,
                    minHeight: 2.5,
                    backgroundColor: theme.surface,
                    valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  static String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning • SONIQO';
    if (hour < 17) return 'Good Afternoon • SONIQO';
    return 'Good Evening • SONIQO';
  }
}
