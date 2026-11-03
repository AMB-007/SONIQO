import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';

/// Full-featured luxury Album Details experience with high-res artwork,
/// track numbers, total duration, Play All, Shuffle, and individual track playback.
class AlbumDetailsView extends StatelessWidget {
  final String albumTitle;
  final String artistName;
  final String? artworkPath;
  final List<Song> songs;

  const AlbumDetailsView({
    super.key,
    required this.albumTitle,
    required this.artistName,
    this.artworkPath,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final totalDurationMs = songs.fold<int>(0, (sum, s) => sum + s.duration.inMilliseconds);
    final totalDurationStr = _formatTotalDuration(Duration(milliseconds: totalDurationMs));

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
          albumTitle,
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
                  // 1. Large Square Artwork
                  Center(
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.subtleBorder, width: 1.0),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.background.withValues(alpha: 0.45),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: PremiumArtwork(
                          artworkPath: artworkPath ?? (songs.isNotEmpty ? songs.first.artworkPath : null),
                          size: 190,
                          borderRadius: 15,
                          fallbackIcon: Icons.album_rounded,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 2. Title & Metadata
                  Text(
                    albumTitle,
                    style: AppTypography.screenHeading,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    artistName,
                    style: const TextStyle(
                      color: AppColors.silver,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${songs.length} tracks • $totalDurationStr',
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12.5,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),

                  // 3. Play & Shuffle Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: PremiumButton(
                          text: 'Play Album',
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
                  const SizedBox(height: 14),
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
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: isCurrent ? AppColors.elevatedSurface : Colors.transparent,
                      border: const Border(bottom: BorderSide(color: AppColors.subtleBorder, width: 0.5)),
                    ),
                    child: Row(
                      children: [
                        // Track Number or Active Wave
                        SizedBox(
                          width: 28,
                          child: isPlaying
                              ? const Icon(Icons.volume_up_rounded, color: AppColors.silver, size: 18)
                              : Text(
                                  '${idx + 1}',
                                  style: TextStyle(
                                    color: isCurrent ? AppColors.silver : AppColors.mutedText,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                        ),
                        const SizedBox(width: 8),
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
                                song.artist,
                                style: const TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                        // Duration
                        Text(
                          _formatDuration(song.duration),
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 12.5,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 8),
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

  static String _formatTotalDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m';
  }
}
