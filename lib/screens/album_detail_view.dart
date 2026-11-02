import 'package:flutter/material.dart';
import '../models/song.dart';
import 'song_tag_editor_view.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';

/// Detailed view for a specific album, displaying high-res cover art, metadata,
/// play & shuffle actions, and track listing.
/// Styled in pure monochrome obsidian & silver.
class AlbumDetailView extends StatelessWidget {
  final String albumName;
  final List<Song> songs;

  const AlbumDetailView({
    super.key,
    required this.albumName,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final sortedSongs = List<Song>.from(songs);
    // Sort by track number if available, else preserve order
    if (sortedSongs.any((s) => s.trackNumber > 0)) {
      sortedSongs.sort((a, b) => a.trackNumber.compareTo(b.trackNumber));
    }

    final firstSong = sortedSongs.isNotEmpty ? sortedSongs.first : null;
    final artistName = firstSong?.artist ?? 'Unknown Artist';
    final totalDuration = sortedSongs.fold(
      Duration.zero,
      (acc, s) => acc + s.duration,
    );
    final durationStr = _formatDuration(totalDuration);
    final repArt = sortedSongs.firstWhere((s) => s.hasArtwork, orElse: () => sortedSongs.first).artworkPath;
    final repBytes = sortedSongs.firstWhere((s) => s.hasArtwork, orElse: () => sortedSongs.first).artworkBytes;

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: PremiumAppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primaryText),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: albumName,
        subtitle: artistName,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded, color: AppColors.silver),
            tooltip: 'Batch Edit Album Tags',
            onPressed: sortedSongs.isNotEmpty
                ? () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SongTagEditorView(
                        song: sortedSongs.first,
                        batchSongs: sortedSongs,
                      ),
                    ),
                  )
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.shuffle_rounded, color: AppColors.silver),
            tooltip: 'Shuffle Album',
            onPressed: sortedSongs.isNotEmpty ? () => controller.shufflePlay(sortedSongs) : null,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          // Album Header Card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Square Album Artwork
                PremiumArtwork(
                  artworkPath: repArt,
                  artworkBytes: repBytes,
                  size: 110,
                  borderRadius: 14,
                  fallbackIcon: Icons.album_rounded,
                ),
                const SizedBox(width: 18),

                // Metadata & Actions
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        albumName,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        artistName,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${AppStrings.tracks(sortedSongs.length)}${durationStr.isNotEmpty ? ' • $durationStr' : ''}',
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            icon: const Icon(Icons.play_arrow_rounded, size: 18),
                            label: const Text('Play'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.porcelain,
                              foregroundColor: AppColors.primaryBackground,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              elevation: 0,
                            ),
                            onPressed: () {
                              controller.setPlaybackSourceDescription('Playing from $albumName');
                              controller.playAll(sortedSongs);
                            },
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.shuffle_rounded, size: 16, color: AppColors.silver),
                            label: const Text('Shuffle', style: TextStyle(color: AppColors.silver, fontSize: 13)),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.silver, width: 1),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              controller.setPlaybackSourceDescription('Playing from $albumName');
                              controller.shufflePlay(sortedSongs);
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.subtleBorder, height: 1),

          // Track List
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Text(
              'TRACKS',
              style: const TextStyle(
                color: AppColors.mutedText,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
          ),

          ...sortedSongs.map((song) {
            final isPlaying = controller.currentSong?.id == song.id && controller.isPlaying;
            final isFav = controller.isFavorite(song.id);

            return PremiumSongTile(
              song: song,
              isPlaying: isPlaying,
              isFavorite: isFav,
              onTap: () => controller.playSong(
                song,
                queueContext: sortedSongs,
                sourceContext: 'Playing from $albumName',
              ),
              onFavoriteToggle: () => controller.toggleFavorite(song.id),
            );
          }),
        ],
      ),
    );
  }

  static String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    if (m >= 60) {
      final h = m ~/ 60;
      final remM = m % 60;
      return '${h}h ${remM}m';
    }
    return '$m min ${s > 0 ? '$s sec' : ''}';
  }
}
