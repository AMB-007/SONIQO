import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import 'album_detail_view.dart';

/// Albums screen displaying album collections in a responsive grid.
class AlbumsView extends StatelessWidget {
  const AlbumsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final albumMap = controller.albumMap;
    final albums = albumMap.keys.toList();

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: const PremiumAppBar(
        title: 'Albums',
      ),
      body: albums.isEmpty
          ? const Center(
              child: PremiumEmptyState(
                title: 'No Albums Found',
                message: 'Import audio files with metadata tags to browse by album.',
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 16,
                childAspectRatio: 0.82,
              ),
              itemCount: albums.length,
              itemBuilder: (context, i) {
                final albumName = albums[i];
                final songsInAlbum = albumMap[albumName] ?? [];
                final artistName = songsInAlbum.isNotEmpty ? songsInAlbum.first.artist : 'Unknown Artist';
                final repArt = songsInAlbum.firstWhere((s) => s.hasArtwork, orElse: () => songsInAlbum.first).artworkPath;
                final repBytes = songsInAlbum.firstWhere((s) => s.hasArtwork, orElse: () => songsInAlbum.first).artworkBytes;

                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AlbumDetailView(
                          albumName: albumName,
                          songs: songsInAlbum,
                        ),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: PremiumArtwork(
                          size: double.infinity,
                          borderRadius: 10,
                          artworkPath: repArt,
                          artworkBytes: repBytes,
                          fallbackIcon: Icons.album_rounded,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        albumName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        artistName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${songsInAlbum.length} track${songsInAlbum.length == 1 ? '' : 's'}',
                        style: const TextStyle(
                          color: AppColors.mutedText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
