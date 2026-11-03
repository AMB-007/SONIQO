import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';
import '../theme/theme_pack.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/tilt_sheen_layer.dart';
import 'album_detail_view.dart';

enum AlbumDisplayMode { grid, list, crate }

/// Albums view featuring 3 distinct browsing perspectives:
/// 1. Grid (standard 2-column visual grid)
/// 2. List (high-density list with track count and duration)
/// 3. Crate (physical vinyl record sleeve flip-through with 3D tilt)
class AlbumsView extends StatefulWidget {
  const AlbumsView({super.key});

  @override
  State<AlbumsView> createState() => _AlbumsViewState();
}

class _AlbumsViewState extends State<AlbumsView> {
  AlbumDisplayMode _displayMode = AlbumDisplayMode.grid;
  late final PageController _cratePageController;
  int _currentCrateIndex = 0;

  @override
  void initState() {
    super.initState();
    _cratePageController = PageController(viewportFraction: 0.75);
  }

  @override
  void dispose() {
    _cratePageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final theme = context.soniqo;
    final albumMap = controller.albumMap;
    final albums = albumMap.keys.toList();

    return Scaffold(
      backgroundColor: theme.background,
      appBar: PremiumAppBar(
        title: 'Albums',
        subtitle: '${albums.length} collections',
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: theme.surfaceRaised,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.border, width: 0.8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildModeButton(AlbumDisplayMode.grid, Icons.grid_view_rounded, 'Grid', theme),
                _buildModeButton(AlbumDisplayMode.list, Icons.view_list_rounded, 'List', theme),
                _buildModeButton(AlbumDisplayMode.crate, Icons.album_rounded, 'Crate', theme),
              ],
            ),
          ),
        ],
      ),
      body: albums.isEmpty
          ? const Center(
              child: PremiumEmptyState(
                title: 'No Albums Found',
                message: 'Import audio files with metadata tags to browse by album.',
              ),
            )
          : _buildActiveView(albums, albumMap, controller, theme),
    );
  }

  Widget _buildModeButton(AlbumDisplayMode mode, IconData icon, String tooltip, SoniqoTheme theme) {
    final isSelected = _displayMode == mode;
    return IconButton(
      icon: Icon(
        icon,
        size: 18,
        color: isSelected ? theme.accent : theme.textSecondary,
      ),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      onPressed: () {
        HapticFeedback.selectionClick();
        setState(() => _displayMode = mode);
      },
    );
  }

  Widget _buildActiveView(
    List<String> albums,
    Map<String, List<Song>> albumMap,
    dynamic controller,
    SoniqoTheme theme,
  ) {
    switch (_displayMode) {
      case AlbumDisplayMode.grid:
        return _buildGridView(albums, albumMap, theme);
      case AlbumDisplayMode.list:
        return _buildListView(albums, albumMap, theme);
      case AlbumDisplayMode.crate:
        return _buildCrateView(albums, albumMap, controller, theme);
    }
  }

  Widget _buildGridView(List<String> albums, Map<String, List<Song>> albumMap, SoniqoTheme theme) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 16,
        childAspectRatio: 0.80,
      ),
      itemCount: albums.length,
      itemBuilder: (context, i) {
        final albumName = albums[i];
        final songsInAlbum = albumMap[albumName] ?? [];
        final artistName = songsInAlbum.isNotEmpty ? songsInAlbum.first.artist : 'Unknown Artist';
        final repSong = songsInAlbum.firstWhere((s) => s.hasArtwork, orElse: () => songsInAlbum.first);

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openAlbum(albumName, songsInAlbum),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TiltSheenLayer(
                  borderRadius: BorderRadius.circular(12),
                  child: PremiumArtwork(
                    size: double.infinity,
                    borderRadius: 12,
                    artworkPath: repSong.artworkPath,
                    artworkBytes: repSong.artworkBytes,
                    fallbackIcon: Icons.album_rounded,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                albumName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                artistName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.textSecondary,
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${songsInAlbum.length} track${songsInAlbum.length == 1 ? '' : 's'}',
                style: TextStyle(
                  color: theme.textDisabled,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildListView(List<String> albums, Map<String, List<Song>> albumMap, SoniqoTheme theme) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      physics: const BouncingScrollPhysics(),
      itemCount: albums.length,
      separatorBuilder: (_, _) => Divider(color: theme.border, height: 1),
      itemBuilder: (context, i) {
        final albumName = albums[i];
        final songsInAlbum = albumMap[albumName] ?? [];
        final artistName = songsInAlbum.isNotEmpty ? songsInAlbum.first.artist : 'Unknown Artist';
        final repSong = songsInAlbum.firstWhere((s) => s.hasArtwork, orElse: () => songsInAlbum.first);

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          leading: PremiumArtwork(
            size: 50,
            borderRadius: 8,
            artworkPath: repSong.artworkPath,
            artworkBytes: repSong.artworkBytes,
            fallbackIcon: Icons.album_rounded,
          ),
          title: Text(
            albumName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            '$artistName • ${songsInAlbum.length} tracks',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.textSecondary,
              fontSize: 12,
            ),
          ),
          trailing: Icon(Icons.chevron_right_rounded, color: theme.textDisabled, size: 20),
          onTap: () => _openAlbum(albumName, songsInAlbum),
        );
      },
    );
  }

  Widget _buildCrateView(
    List<String> albums,
    Map<String, List<Song>> albumMap,
    dynamic controller,
    SoniqoTheme theme,
  ) {
    return Column(
      children: [
        const SizedBox(height: 16),
        Text(
          'RECORD CRATE',
          style: TextStyle(
            color: theme.accent,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Flip through physical vinyl sleeves',
          style: TextStyle(
            color: theme.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 20),

        // 3D Perspective Record Sleeve Carousel
        Expanded(
          child: PageView.builder(
            controller: _cratePageController,
            itemCount: albums.length,
            onPageChanged: (idx) {
              setState(() => _currentCrateIndex = idx);
              HapticFeedback.selectionClick();
            },
            itemBuilder: (context, i) {
              final albumName = albums[i];
              final songsInAlbum = albumMap[albumName] ?? [];
              final artistName = songsInAlbum.isNotEmpty ? songsInAlbum.first.artist : 'Unknown Artist';
              final repSong = songsInAlbum.firstWhere((s) => s.hasArtwork, orElse: () => songsInAlbum.first);

              return AnimatedBuilder(
                animation: _cratePageController,
                builder: (context, child) {
                  double value = 0.0;
                  if (_cratePageController.position.haveDimensions) {
                    value = (i - (_cratePageController.page ?? 0.0));
                  } else {
                    value = (i - _currentCrateIndex).toDouble();
                  }

                  // 3D sleeve perspective rotation
                  final rotateY = (value * 0.28).clamp(-0.45, 0.45);
                  final scale = (1.0 - (value.abs() * 0.12)).clamp(0.85, 1.0);

                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0016)
                      ..rotateY(rotateY)
                      ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
                    child: GestureDetector(
                      onTap: () => _openAlbum(albumName, songsInAlbum),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Vinyl Record Sleeve Stack (Record peeking out from sleeve)
                            Expanded(
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  // Vinyl disc peeking out to the right
                                  Positioned(
                                    right: 6,
                                    child: Container(
                                      width: 190,
                                      height: 190,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: theme.surfaceRaised,
                                        border: Border.all(color: theme.accent.withValues(alpha: 0.4), width: 1.5),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.pureBlack.withValues(alpha: 0.4),
                                            blurRadius: 14,
                                            offset: const Offset(4, 4),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: Container(
                                          width: 60,
                                          height: 60,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: theme.accent,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  // Front Sleeve Jacket with Beveled Spine
                                  Container(
                                    width: 250,
                                    height: 250,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(14),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.pureBlack.withValues(alpha: 0.5),
                                          blurRadius: 22,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Stack(
                                      children: [
                                        Positioned.fill(
                                          child: TiltSheenLayer(
                                            borderRadius: BorderRadius.circular(14),
                                            child: PremiumArtwork(
                                              size: 250,
                                              borderRadius: 14,
                                              artworkPath: repSong.artworkPath,
                                              artworkBytes: repSong.artworkBytes,
                                              fallbackIcon: Icons.album_rounded,
                                            ),
                                          ),
                                        ),
                                        // Left Spine Bevel Highlight
                                        Positioned(
                                          left: 0,
                                          top: 0,
                                          bottom: 0,
                                          width: 8,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  AppColors.pureWhite.withValues(alpha: 0.25),
                                                  Colors.transparent,
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Sleeve Label Meta
                            Text(
                              albumName,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              artistName,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Action Pills
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: theme.textPrimary,
                                    side: BorderSide(color: theme.border, width: 0.8),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  icon: const Icon(Icons.shuffle_rounded, size: 16),
                                  label: const Text('Shuffle', style: TextStyle(fontSize: 12)),
                                  onPressed: () {
                                    controller.shufflePlay(songsInAlbum);
                                  },
                                ),
                                const SizedBox(width: 10),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: theme.accent,
                                    foregroundColor: theme.onAccent,
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    elevation: 0,
                                  ),
                                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                  label: const Text('Play Album', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                                  onPressed: () {
                                    controller.playSong(songsInAlbum.first, newQueue: songsInAlbum);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _openAlbum(String albumName, List<Song> songsInAlbum) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AlbumDetailView(
          albumName: albumName,
          songs: songsInAlbum,
        ),
      ),
    );
  }
}
