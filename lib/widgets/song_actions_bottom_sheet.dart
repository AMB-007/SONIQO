import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/song.dart';
import '../screens/song_tag_editor_view.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';
import 'create_playlist_dialog.dart';
import 'music_player_scope.dart';
import 'premium_components.dart';

/// Centralized song management sheet & confirmation dialogs.
/// Strictly distinguishes between:
/// 1. "Remove from Library" (leaves original file on device storage untouched)
/// 2. "Delete Audio File" (permanently deletes file from device storage with authorization)
class SongActionsBottomSheet {
  SongActionsBottomSheet._();

  /// Displays the modal bottom sheet containing all song operations.
  static void show(BuildContext context, Song song) {
    final controller = MusicPlayerScope.of(context);
    final isFavorite = controller.isFavorite(song.id);

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.primarySurface,
      elevation: 0,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppColors.subtleBorder, width: 0.8),
      ),
      builder: (ctx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag handle
                Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Header with track artwork & title
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      PremiumArtwork(
                        artworkPath: song.artworkPath,
                        artworkBytes: song.artworkBytes,
                        size: 48,
                        borderRadius: 8,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song.title,
                              style: const TextStyle(
                                color: AppColors.primaryText,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${song.artist} • ${song.album}',
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const Divider(color: AppColors.divider, height: 16),

                // Actions List
                _buildActionTile(
                  ctx,
                  icon: Icons.play_arrow_rounded,
                  label: 'Play Now',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    controller.playSong(song);
                  },
                ),
                _buildActionTile(
                  ctx,
                  icon: Icons.playlist_play_rounded,
                  label: 'Play Next',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    controller.playNext(song);
                  },
                ),
                _buildActionTile(
                  ctx,
                  icon: Icons.queue_music_rounded,
                  label: 'Add to Queue',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    controller.addToQueue(song);
                  },
                ),
                _buildActionTile(
                  ctx,
                  icon: Icons.playlist_add_rounded,
                  label: 'Add to Playlist',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _showAddToPlaylistDialog(context, song);
                  },
                ),
                _buildActionTile(
                  ctx,
                  icon: isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  iconColor: isFavorite ? AppColors.silver : AppColors.secondaryText,
                  label: isFavorite ? 'Remove from Favorites' : 'Add to Favorites',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    controller.toggleFavorite(song.id);
                  },
                ),
                _buildActionTile(
                  ctx,
                  icon: Icons.auto_awesome_rounded,
                  label: 'Assign Mood & Vibe',
                  subtitle: song.moods.isNotEmpty ? song.moods.join(', ') : 'Tag for smart mixes',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _showAssignMoodDialog(context, song);
                  },
                ),
                _buildActionTile(
                  ctx,
                  icon: Icons.info_outline_rounded,
                  label: 'Song Details',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _showSongDetailsDialog(context, song);
                  },
                ),
                _buildActionTile(
                  ctx,
                  icon: Icons.edit_note_rounded,
                  label: 'Edit Tags & Artwork',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SongTagEditorView(song: song),
                      ),
                    );
                  },
                ),

                const Divider(color: AppColors.divider, height: 16),

                // Destructive Section: Remove vs Delete
                _buildActionTile(
                  ctx,
                  icon: Icons.bookmark_remove_outlined,
                  iconColor: AppColors.secondaryText,
                  label: 'Remove from SONIQO Library',
                  subtitle: 'Keeps audio file on device storage',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    showRemoveFromLibraryDialog(context, song);
                  },
                ),
                _buildActionTile(
                  ctx,
                  icon: Icons.delete_forever_rounded,
                  iconColor: AppColors.error,
                  textColor: AppColors.error,
                  label: 'Delete Audio File',
                  subtitle: 'Permanently deletes original file from device',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    showDeleteAudioFileDialog(context, song);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    String? subtitle,
    Color? iconColor,
    Color? textColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
      leading: Icon(icon, color: iconColor ?? AppColors.secondaryText, size: 22),
      title: Text(
        label,
        style: TextStyle(
          color: textColor ?? AppColors.primaryText,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
            )
          : null,
      onTap: onTap,
    );
  }

  /// Dialog confirming safe removal from library without touching device file.
  static void showRemoveFromLibraryDialog(BuildContext context, Song song) {
    final controller = MusicPlayerScope.of(context);
    bool excludeFromRescan = true;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: AppColors.elevatedSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
                side: const BorderSide(color: AppColors.subtleBorder, width: 1),
              ),
              title: const Text(
                'Remove from SONIQO?',
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This removes "${song.title}" from your music library, playlists, and history.',
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 13.5, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.shield_outlined, color: AppColors.silver, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Your original audio file will remain safe on your device.',
                            style: TextStyle(color: AppColors.primaryText, fontSize: 11.5, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: excludeFromRescan,
                    activeColor: AppColors.silver,
                    checkColor: AppColors.primaryBackground,
                    title: const Text(
                      'Do not re-import during future scans',
                      style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5),
                    ),
                    onChanged: (val) {
                      setState(() => excludeFromRescan = val ?? true);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primarySurface,
                    foregroundColor: AppColors.primaryText,
                    side: const BorderSide(color: AppColors.subtleBorder),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    controller.removeSongFromLibrary(song, excludeFromFutureScans: excludeFromRescan);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Removed "${song.title}" from library.')),
                    );
                  },
                  child: const Text('Remove'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  /// Dialog confirming permanent deletion of the physical audio file from device storage.
  static void showDeleteAudioFileDialog(BuildContext context, Song song) {
    final controller = MusicPlayerScope.of(context);
    final filePath = song.filePath ?? 'Unknown path';

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.elevatedSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: const BorderSide(color: AppColors.error, width: 1.2),
          ),
          title: Row(
            children: [
              const Icon(Icons.warning_rounded, color: AppColors.error, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Delete "${song.title}"?',
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This permanently deletes the selected audio file from device storage:',
                style: const TextStyle(color: AppColors.secondaryText, fontSize: 13.5, height: 1.4),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      style: const TextStyle(color: AppColors.primaryText, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      filePath,
                      style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'This action cannot be undone. The file will be removed from your phone storage permanently.',
                style: TextStyle(color: AppColors.error, fontSize: 11.5, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.onAccent,
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                final ok = await controller.deleteAudioFile(song);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok
                          ? 'Permanently deleted "${song.title}".'
                          : 'Failed to delete file from storage.'),
                    ),
                  );
                }
              },
              child: const Text('Delete Permanently'),
            ),
          ],
        );
      },
    );
  }

  static void _showAddToPlaylistDialog(BuildContext context, Song song) {
    final controller = MusicPlayerScope.of(context);
    final playlists = controller.playlists;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.elevatedSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: const BorderSide(color: AppColors.subtleBorder, width: 1),
          ),
          title: const Text(
            'Add to Playlist',
            style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w700),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: playlists.isEmpty
                ? const Text(
                    'No playlists found. Create one first.',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    separatorBuilder: (_, _) => const Divider(color: AppColors.subtleBorder, height: 1),
                    itemBuilder: (c, i) {
                      final p = playlists[i];
                      final alreadyIn = p.songs.any((s) => s.id == song.id);
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.playlist_play_rounded, color: AppColors.silver),
                        title: Text(
                          p.name,
                          style: const TextStyle(color: AppColors.primaryText, fontSize: 14),
                        ),
                        subtitle: Text(
                          '${p.songs.length} track${p.songs.length == 1 ? '' : 's'}',
                          style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                        ),
                        trailing: alreadyIn
                            ? const Icon(Icons.check_rounded, color: AppColors.silver, size: 18)
                            : null,
                        onTap: () {
                          controller.addSongToPlaylist(p.id, song);
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Added to "${p.name}".')),
                          );
                        },
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                showDialog(
                  context: context,
                  builder: (_) => const CreatePlaylistDialog(),
                );
              },
              child: const Text('New Playlist', style: TextStyle(color: AppColors.silver)),
            ),
          ],
        );
      },
    );
  }

  static void _showSongDetailsDialog(BuildContext context, Song song) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.elevatedSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: const BorderSide(color: AppColors.subtleBorder, width: 1),
          ),
          title: const Text(
            'Track Details',
            style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('Title', song.title),
                _buildDetailRow('Artist', song.artist),
                _buildDetailRow('Album', song.album),
                _buildDetailRow('Duration', song.formattedDuration),
                _buildDetailRow('Format', song.fileFormat),
                if (song.fileSizeBytes != null)
                  _buildDetailRow('Size', '${(song.fileSizeBytes! / (1024 * 1024)).toStringAsFixed(2)} MB'),
                if (song.filePath != null)
                  _buildDetailRow('File Path', song.filePath!),
                if (song.language != null && song.language!.isNotEmpty)
                  _buildDetailRow('Language', song.displayLanguage),
                if (song.genres.isNotEmpty)
                  _buildDetailRow('Genres', song.genres.join(', ')),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close', style: TextStyle(color: AppColors.silver)),
            ),
          ],
        );
      },
    );
  }

  static Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(color: AppColors.mutedText, fontSize: 10, letterSpacing: 0.8),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(color: AppColors.primaryText, fontSize: 13),
          ),
        ],
      ),
    );
  }

  static void _showAssignMoodDialog(BuildContext context, Song song) {
    final controller = MusicPlayerScope.read(context);
    final selectedMoods = Set<String>.from(song.moods);
    const availableMoods = [
      'Chill',
      'Focus',
      'Night',
      'Energetic',
      'Romance',
      'Lo-Fi',
      'Dark',
      'Hacker',
      'Calm',
      'Jazz',
      'Study',
      'Drive',
      'Sleep',
    ];

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            final activeWorld = ThemeManager.instance.activeWorld;
            return AlertDialog(
              backgroundColor: activeWorld.surfaceRaised,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: activeWorld.border, width: 1),
              ),
              title: Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: activeWorld.accent, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'Assign Moods',
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tag "${song.title}" to fine-tune offline smart mixes & weighted shuffle.',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: availableMoods.map((mood) {
                        final isSel = selectedMoods.contains(mood);
                        return FilterChip(
                          label: Text(
                            mood,
                            style: TextStyle(
                              color: isSel ? AppColors.pureBlack : AppColors.primaryText,
                              fontSize: 12,
                              fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                          selected: isSel,
                          selectedColor: activeWorld.accent,
                          backgroundColor: activeWorld.surface,
                          checkmarkColor: AppColors.pureBlack,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: isSel ? activeWorld.accent : activeWorld.border,
                              width: 0.8,
                            ),
                          ),
                          onSelected: (val) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              if (val) {
                                selectedMoods.add(mood);
                              } else {
                                selectedMoods.remove(mood);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: activeWorld.accent,
                    foregroundColor: AppColors.pureBlack,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    controller.updateSongMetadata(song.id, moods: selectedMoods.toList());
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: activeWorld.surfaceRaised,
                        content: Text(
                          'Updated mood tags for "${song.title}"',
                          style: const TextStyle(color: AppColors.primaryText),
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

