import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import 'album_details_view.dart';

/// Full-featured luxury Artist Details experience with circular portrait,
/// artist discography / albums carousel, track list, Play All, and Shuffle.
class ArtistDetailsView extends StatelessWidget {
  final String artistName;
  final List<Song> songs;
  final String? artworkPath;

  const ArtistDetailsView({
    super.key,
    required this.artistName,
    required this.songs,
    this.artworkPath,
  });

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);

    // Group songs into albums by this artist
    final albumsByArtist = <String, List<Song>>{};
    for (final s in songs) {
      final alb = s.album.isNotEmpty ? s.album : 'Singles & EPs';
      albumsByArtist.putIfAbsent(alb, () => []).add(s);
    }

    final firstArt = artworkPath ?? (songs.isNotEmpty ? songs.first.artworkPath : null);

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.primaryText, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          artistName,
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                children: [
                  // 1. Circular Artist Portrait with Subtle Halo
                  Center(
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.subtleBorder, width: 2.0),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.background.withValues(alpha: 0.45),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: PremiumArtwork(
                          artworkPath: firstArt,
                          size: 140,
                          isCircular: true,
                          fallbackIcon: Icons.person_rounded,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Artist Identity
                  Text(
                    artistName,
                    style: AppTypography.screenHeading,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${songs.length} tracks • ${albumsByArtist.length} release${albumsByArtist.length == 1 ? '' : 's'}',
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),

                  // 3. Play & Shuffle
                  Row(
                    children: [
                      Expanded(
                        child: PremiumButton(
                          text: 'Play All',
                          icon: Icons.play_arrow_rounded,
                          onPressed: () => controller.playAll(songs),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PremiumButton(
                          text: 'Shuffle',
                          icon: Icons.shuffle_rounded,
                          isOutlined: true,
                          onPressed: () {
                            final shuffled = List<Song>.from(songs)..shuffle();
                            controller.playAll(shuffled);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 4. Albums / Releases Carousel (if albums exist)
                  if (albumsByArtist.isNotEmpty) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Releases (${albumsByArtist.length})',
                        style: AppTypography.sectionHeading,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 165,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: albumsByArtist.keys.length,
                        itemBuilder: (context, idx) {
                          final albName = albumsByArtist.keys.elementAt(idx);
                          final albSongs = albumsByArtist[albName]!;
                          final albArt = albSongs.first.artworkPath;

                          return PremiumAlbumCard(
                            title: albName,
                            artist: artistName,
                            artworkPath: albArt,
                            songCount: albSongs.length,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AlbumDetailsView(
                                    albumTitle: albName,
                                    artistName: artistName,
                                    artworkPath: albArt,
                                    songs: albSongs,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'All Songs (${songs.length})',
                      style: AppTypography.sectionHeading,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Divider(color: AppColors.divider, height: 1),
                ],
              ),
            ),
          ),

          // Track List
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, idx) {
                final song = songs[idx];
                final isCurrent = controller.currentSong?.id == song.id;
                final isPlaying = isCurrent && controller.isPlaying;

                return InkWell(
                  onTap: () => controller.playSong(song, queueContext: songs),
                  splashColor: AppColors.silver.withAlpha(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                    decoration: BoxDecoration(
                      color: isCurrent ? AppColors.elevatedSurface : Colors.transparent,
                      border: const Border(bottom: BorderSide(color: AppColors.subtleBorder, width: 0.5)),
                    ),
                    child: Row(
                      children: [
                        PremiumArtwork(
                          artworkPath: song.artworkPath,
                          size: 42,
                          borderRadius: 6,
                          fallbackIcon: Icons.music_note_rounded,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                song.title,
                                style: TextStyle(
                                  color: isCurrent ? AppColors.silver : AppColors.primaryText,
                                  fontSize: 14.5,
                                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                song.album.isNotEmpty ? song.album : 'Single',
                                style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                        if (isPlaying)
                          const Padding(
                            padding: EdgeInsets.only(right: 8),
                            child: Icon(Icons.volume_up_rounded, color: AppColors.silver, size: 18),
                          ),
                        Text(
                          _formatDuration(song.duration),
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 12,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: Icon(
                            controller.isFavorite(song.id)
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: controller.isFavorite(song.id) ? AppColors.silver : AppColors.mutedText,
                            size: 19,
                          ),
                          onPressed: () => controller.toggleFavorite(song.id),
                        ),
                      ],
                    ),
                  ),
                );
              },
              childCount: songs.length,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  static String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
