import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import 'album_detail_view.dart';

/// Detailed view for a specific artist, displaying artist identity,
/// associated albums, and all tracks by the artist.
/// Styled in pure monochrome obsidian & silver.
class ArtistDetailView extends StatelessWidget {
  final String artistName;
  final List<Song> songs;

  const ArtistDetailView({
    super.key,
    required this.artistName,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final sortedSongs = List<Song>.from(songs);

    // Group songs into albums
    final albumMap = <String, List<Song>>{};
    for (final s in sortedSongs) {
      albumMap.putIfAbsent(s.album, () => []).add(s);
    }

    final firstArt = sortedSongs.firstWhere((s) => s.hasArtwork, orElse: () => sortedSongs.first).artworkPath;
    final firstBytes = sortedSongs.firstWhere((s) => s.hasArtwork, orElse: () => sortedSongs.first).artworkBytes;

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: PremiumAppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primaryText),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: artistName,
        subtitle: '${AppStrings.tracks(sortedSongs.length)} • ${AppStrings.albums(albumMap.length)}',
        actions: [
          IconButton(
            icon: const Icon(Icons.shuffle_rounded, color: AppColors.silver),
            tooltip: 'Shuffle Artist',
            onPressed: sortedSongs.isNotEmpty ? () => controller.shufflePlay(sortedSongs) : null,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          // Artist Header Profile
          Center(
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.subtleBorder, width: 2),
                  ),
                  child: PremiumArtwork(
                    artworkPath: firstArt,
                    artworkBytes: firstBytes,
                    size: 96,
                    isCircular: true,
                    fallbackIcon: Icons.person_rounded,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  artistName,
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  '${AppStrings.tracks(sortedSongs.length)} • ${AppStrings.albums(albumMap.length)}',
                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Play All'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.porcelain,
                        foregroundColor: AppColors.primaryBackground,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        elevation: 0,
                      ),
                      onPressed: () {
                        controller.setPlaybackSourceDescription('Playing from $artistName');
                        controller.playAll(sortedSongs);
                      },
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.shuffle_rounded, size: 16, color: AppColors.silver),
                      label: const Text('Shuffle', style: TextStyle(color: AppColors.silver, fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.silver, width: 1),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () {
                        controller.setPlaybackSourceDescription('Playing from $artistName');
                        controller.shufflePlay(sortedSongs);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Albums Section if more than 0
          if (albumMap.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'ALBUMS',
                style: TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 180,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: albumMap.length,
                itemBuilder: (context, idx) {
                  final albName = albumMap.keys.elementAt(idx);
                  final albSongs = albumMap[albName]!;
                  final albArt = albSongs.firstWhere((s) => s.hasArtwork, orElse: () => albSongs.first).artworkPath;
                  final albBytes = albSongs.firstWhere((s) => s.hasArtwork, orElse: () => albSongs.first).artworkBytes;

                  return PremiumAlbumCard(
                    title: albName,
                    artist: artistName,
                    artworkPath: albArt,
                    artworkBytes: albBytes,
                    songCount: albSongs.length,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AlbumDetailView(
                            albumName: albName,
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

          const Divider(color: AppColors.subtleBorder, height: 1),

          // Songs Section
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Text(
              'ALL TRACKS',
              style: TextStyle(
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
                sourceContext: 'Playing from $artistName',
              ),
              onFavoriteToggle: () => controller.toggleFavorite(song.id),
            );
          }),
        ],
      ),
    );
  }
}
