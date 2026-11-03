import 'dart:io';
import 'package:flutter/material.dart';
import '../models/song.dart';
import 'song_tag_editor_view.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';

/// Clean folder inspection screen for browsing local files inside an imported directory.
class FolderDetailsView extends StatelessWidget {
  final String folderPath;
  final List<Song> songs;

  const FolderDetailsView({
    super.key,
    required this.folderPath,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final folderName = folderPath.split(Platform.pathSeparator).where((s) => s.isNotEmpty).lastOrNull ?? folderPath;

    final theme = context.soniqo;
    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.textPrimary, size: 20),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          folderName,
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.edit_note_rounded, color: theme.accent),
            tooltip: 'Batch Edit Folder Tags',
            onPressed: songs.isNotEmpty
                ? () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SongTagEditorView(
                        song: songs.first,
                        batchSongs: songs,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // Folder Info Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.surfaceRaised,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.border, width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.surface,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.folder_rounded, color: theme.accent, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            folderName,
                            style: AppTypography.sectionHeading.copyWith(color: theme.textPrimary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${songs.length} audio file${songs.length == 1 ? '' : 's'}',
                            style: TextStyle(color: theme.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  folderPath,
                  style: TextStyle(
                    color: theme.textDisabled,
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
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
              ],
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Files in Directory',
            style: AppTypography.sectionHeading,
          ),
          const SizedBox(height: 8),

          // File List
          ...songs.map((song) {
            final isCur = controller.currentSong?.id == song.id;
            return PremiumSongTile(
              song: song,
              isPlaying: isCur && controller.isPlaying,
              isFavorite: controller.isFavorite(song.id),
              onTap: () => controller.playSong(song, queueContext: songs),
              onFavoriteToggle: () => controller.toggleFavorite(song.id),
            );
          }),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
