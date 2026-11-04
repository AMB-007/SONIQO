import '../widgets/themed_surface.dart';
import '../widgets/themed_icon.dart';
import '../widgets/themed_hero_scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../models/song.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';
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
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: theme.background,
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
                  const SoniqoWordmark(
                    fontSize: 16,
                    letterSpacing: 3.5,
                    fontWeight: FontWeight.w800,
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
                          borderRadius: BorderRadius.circular(10),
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
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                // Top Hero Atmospheric Scene
                if (theme.skinLevel.isFullWorld) ...[
                  ThemedHeroScene(
                    height: 120,
                    opacity: 0.75,
                  ),
                  const SizedBox(height: 8),
                ],
                // 1. Continue Listening Hero Card
                if (currentSong != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildContinueListeningCard(context, controller, currentSong),
                  ),
                  const SizedBox(height: 18),
                ],

                // 2. Mood & Vibe Smart Mixes
                _buildMoodPlayerSection(context, controller),
                const SizedBox(height: 20),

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

                // 3. Quick Favorites Preview
                if (favorites.isNotEmpty) ...[
                  PremiumSectionHeader(
                    title: context.soniqo.pack.copyOverrides.favoritesTitle,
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

                // 4. Playlists Carousel / Empty Prompt
                Builder(
                  builder: (context) {
                    final nonEmptyPlaylists = playlists.where((p) => p.songs.isNotEmpty).toList();
                    if (nonEmptyPlaylists.isNotEmpty) {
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
                              itemCount: nonEmptyPlaylists.length,
                              itemBuilder: (context, idx) {
                                final pl = nonEmptyPlaylists[idx];
                                final firstCover = pl.songs.first.artworkPath;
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
                    } else if (allSongs.isNotEmpty) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            PremiumSectionHeader(
                              title: 'Playlists',
                              actionText: 'Create',
                              onAction: () => controller.setNavIndex(2),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => controller.setNavIndex(2),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: theme.surfaceRaised,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: theme.border, width: 0.8),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: theme.surface,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Icon(Icons.playlist_add_rounded, color: theme.accent, size: 24),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Create your first playlist',
                                              style: TextStyle(
                                                color: theme.textPrimary,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Organize your favorite music into custom mixes',
                                              style: TextStyle(
                                                color: theme.textSecondary,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),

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
                            borderRadius: BorderRadius.circular(50),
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
              ],
            ),
      ),
    );
  }

  Widget _buildMoodPlayerSection(BuildContext context, MusicPlayerController controller) {
    final activePack = ThemeManager.instance.activePack;
    final moodChips = ['Surprise Me', ...activePack.moodChips];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    ThemedIcon(icon: SoniqoIcon.mood, size: 16, color: context.soniqo.accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Mood & Smart Mixes',
                        style: TextStyle(
                          color: context.soniqo.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Offline Rules',
                style: TextStyle(
                  color: context.soniqo.textDisabled,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: moodChips.length,
            separatorBuilder: (ctx, i) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final chip = moodChips[idx];
              final isSurprise = chip == 'Surprise Me';
              final isCurrentlyPlayingMood = controller.playbackSourceDescription.contains(chip);

              return InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  controller.playMoodMix(chip);
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 2),
                      backgroundColor: context.soniqo.surfaceRaised,
                      content: Row(
                        children: [
                          Icon(
                            isSurprise ? Icons.casino_rounded : Icons.bubble_chart_rounded,
                            size: 16,
                            color: context.soniqo.accent,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isSurprise ? 'Tuned to Surprise Mix' : 'Tuned to $chip Mix',
                            style: TextStyle(
                              color: context.soniqo.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: isCurrentlyPlayingMood
                        ? context.soniqo.accent.withValues(alpha: 0.20)
                        : (isSurprise
                            ? context.soniqo.accent.withValues(alpha: 0.12)
                            : context.soniqo.surfaceRaised),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isCurrentlyPlayingMood
                          ? context.soniqo.accent
                          : (isSurprise
                              ? context.soniqo.accent.withValues(alpha: 0.5)
                              : context.soniqo.border),
                      width: isCurrentlyPlayingMood ? 1.2 : 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isSurprise) ...[
                        Icon(Icons.auto_awesome_rounded, size: 14, color: context.soniqo.accent),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        chip,
                        style: TextStyle(
                          color: isCurrentlyPlayingMood
                              ? context.soniqo.accent
                              : (isSurprise ? context.soniqo.accent : context.soniqo.textPrimary),
                          fontSize: 12,
                          fontWeight: (isCurrentlyPlayingMood || isSurprise)
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildContinueListeningCard(
    BuildContext context,
    MusicPlayerController controller,
    Song song,
  ) {
    final isPlaying = controller.isPlaying;
    final pos = controller.currentPosition;
    final dur = controller.currentDuration > Duration.zero ? controller.currentDuration : song.duration;
    final theme = context.soniqo;
    final progress = dur.inMilliseconds > 0 ? (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0) : 0.0;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const NowPlayingView()),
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
                Icon(Icons.play_circle_outline_rounded, size: 14, color: theme.accent),
                const SizedBox(width: 6),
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
                  Text(
                    '${_formatDuration(pos)} / ${_formatDuration(dur)}',
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontSize: 11,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                PremiumArtwork(
                  artworkPath: song.artworkPath,
                  artworkBytes: song.artworkBytes,
                  size: 54,
                  borderRadius: 10,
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
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 2.5,
                backgroundColor: theme.surface,
                valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
              ),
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
    final world = ThemeManager.instance.activeWorld;
    if (world.id != ThemedWorlds.obsidianGold.id) {
      return world.greeting;
    }
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning • Obsidian Hi-Fi';
    if (hour < 17) return 'Good Afternoon • Obsidian Hi-Fi';
    return 'Good Evening • Obsidian Hi-Fi';
  }
}
