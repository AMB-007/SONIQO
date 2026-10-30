import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import 'artist_detail_view.dart';

/// Artists view displaying artists and track counts in a luxury grid.
class ArtistsView extends StatelessWidget {
  const ArtistsView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final artistMap = controller.artistMap;
    final artists = artistMap.keys.toList();

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: const PremiumAppBar(
        title: 'Artists',
      ),
      body: artists.isEmpty
          ? const Center(
              child: PremiumEmptyState(
                title: 'No Artists Found',
                message: 'Import audio files with metadata tags to browse by artist.',
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 16,
                childAspectRatio: 0.74,
              ),
              itemCount: artists.length,
              itemBuilder: (context, i) {
                final artistName = artists[i];
                final songs = artistMap[artistName] ?? [];
                final repArt = songs.firstWhere((s) => s.hasArtwork, orElse: () => songs.first).artworkPath;
                final repBytes = songs.firstWhere((s) => s.hasArtwork, orElse: () => songs.first).artworkBytes;

                return InkWell(
                  borderRadius: BorderRadius.circular(10),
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
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.subtleBorder, width: 1.5),
                        ),
                        child: PremiumArtwork(
                          size: 78,
                          isCircular: true,
                          artworkPath: repArt,
                          artworkBytes: repBytes,
                          fallbackIcon: Icons.person_rounded,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        artistName,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppStrings.tracks(songs.length),
                        style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
