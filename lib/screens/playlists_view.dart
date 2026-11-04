import '../widgets/themed_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../models/playlist.dart';
import '../theme/theme_manager.dart';
import '../utils/app_strings.dart';
import '../widgets/create_playlist_dialog.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';

/// Playlists management screen supporting local persistence, creation, renaming,
/// deletion, track reordering, and instant playback.
/// Styled in pure monochrome obsidian & silver.
class PlaylistsView extends StatefulWidget {
  const PlaylistsView({super.key});

  @override
  State<PlaylistsView> createState() => _PlaylistsViewState();
}

class _PlaylistsViewState extends State<PlaylistsView> {
  String? _selectedPlaylistId;

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final playlists = controller.playlists;

    // If a playlist is selected for detail view, show its detail view
    if (_selectedPlaylistId != null) {
      final selected = playlists.firstWhere(
        (p) => p.id == _selectedPlaylistId,
        orElse: () => Playlist(id: '', name: '', songs: []),
      );
      if (selected.id.isNotEmpty) {
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            setState(() => _selectedPlaylistId = null);
          },
          child: _buildPlaylistDetailView(context, controller, selected),
        );
      }
    }

    final theme = context.soniqo;
    return ThemedBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: PremiumAppBar(
        title: 'Playlists',
        subtitle: AppStrings.playlists(playlists.length),
        actions: [
          IconButton(
            icon: Icon(Icons.file_download_outlined, color: theme.accent, size: 22),
            tooltip: 'Import M3U Playlist',
            onPressed: () => _showImportM3uDialog(context, controller),
          ),
          IconButton(
            icon: Icon(Icons.add_rounded, color: theme.accent, size: 26),
            tooltip: 'Create Playlist',
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => const CreatePlaylistDialog(),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: playlists.isEmpty
          ? Center(
              child: PremiumEmptyState(
                icon: Icons.queue_music_rounded,
                title: 'No Playlists Yet',
                message: 'Create your first custom playlist to curate your favorite tracks.',
                buttonText: 'Create Playlist',
                onButtonPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => const CreatePlaylistDialog(),
                  );
                },
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              physics: const BouncingScrollPhysics(),
              itemCount: playlists.length,
              itemBuilder: (context, idx) {
                final pl = playlists[idx];
                final totalDuration = pl.songs.fold(
                  Duration.zero,
                  (acc, s) => acc + s.duration,
                );
                final durationStr = _formatTotalDuration(totalDuration);
                final firstSong = pl.songs.isNotEmpty ? pl.songs.first : null;
                final firstArtwork = firstSong?.artworkPath;
                final firstBytes = firstSong?.artworkBytes;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  color: theme.surfaceRaised,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: theme.border, width: 0.8),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    leading: PremiumArtwork(
                      artworkPath: firstArtwork,
                      artworkBytes: firstBytes,
                      size: 50,
                      borderRadius: 8,
                      fallbackIcon: Icons.queue_music_rounded,
                    ),
                    title: Text(
                      pl.name,
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${AppStrings.songs(pl.songs.length)}${durationStr.isNotEmpty ? ' • $durationStr' : ''}',
                      style: TextStyle(color: theme.textSecondary, fontSize: 12),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (pl.songs.isNotEmpty)
                          IconButton(
                            icon: Icon(Icons.play_circle_filled_rounded, color: theme.accent, size: 28),
                            tooltip: 'Play Playlist',
                            onPressed: () => controller.playAll(pl.songs),
                          ),
                        IconButton(
                          icon: Icon(Icons.more_vert_rounded, color: theme.textSecondary, size: 20),
                          tooltip: 'Options',
                          onPressed: () => _showPlaylistOptions(context, controller, pl),
                        ),
                      ],
                    ),
                    onTap: () {
                      setState(() => _selectedPlaylistId = pl.id);
                    },
                  ),
                );
              },
              ),
      ),
    );
  }

  Widget _buildPlaylistDetailView(
    BuildContext context,
    MusicPlayerController controller,
    Playlist playlist,
  ) {
    final theme = context.soniqo;
    final firstSong = playlist.songs.isNotEmpty ? playlist.songs.first : null;
    final firstArtwork = firstSong?.artworkPath;
    final firstBytes = firstSong?.artworkBytes;
    final totalDuration = playlist.songs.fold(
      Duration.zero,
      (acc, s) => acc + s.duration,
    );

    return ThemedBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: PremiumAppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: theme.textPrimary),
          tooltip: 'Back to Playlists',
          onPressed: () => setState(() => _selectedPlaylistId = null),
        ),
        title: playlist.name,
        subtitle: AppStrings.songs(playlist.songs.length),
        actions: [
          IconButton(
            icon: Icon(Icons.shuffle_rounded, color: theme.accent),
            tooltip: 'Shuffle Play',
            onPressed: playlist.songs.isNotEmpty ? () => controller.shufflePlay(playlist.songs) : null,
          ),
          IconButton(
            icon: Icon(Icons.more_vert_rounded, color: theme.textSecondary),
            tooltip: 'Options',
            onPressed: () => _showPlaylistOptions(context, controller, playlist),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: playlist.songs.isEmpty
          ? Center(
              child: PremiumEmptyState(
                icon: Icons.music_off_rounded,
                title: 'Playlist is Empty',
                message: 'Add songs from your library by tapping "..." on any track.',
                buttonText: 'Browse Library',
                onButtonPressed: () {
                  setState(() => _selectedPlaylistId = null);
                  controller.setNavIndex(1); // switch to library
                },
              ),
            )
          : Column(
              children: [
                // Header card
                Container(
                  padding: const EdgeInsets.all(16),
                  color: theme.surface,
                  child: Row(
                    children: [
                      PremiumArtwork(
                        artworkPath: firstArtwork,
                        artworkBytes: firstBytes,
                        size: 72,
                        borderRadius: 12,
                        fallbackIcon: Icons.queue_music_rounded,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              playlist.name,
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${AppStrings.songs(playlist.songs.length)} • ${_formatTotalDuration(totalDuration)}',
                              style: TextStyle(color: theme.textSecondary, fontSize: 12),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                ElevatedButton.icon(
                                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                  label: const Text('Play'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: theme.accent,
                                    foregroundColor: theme.onAccent,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                                    elevation: 0,
                                  ),
                                  onPressed: () {
                                    controller.setPlaybackSourceDescription('Playing from ${playlist.name}');
                                    controller.playAll(playlist.songs);
                                  },
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  icon: Icon(Icons.shuffle_rounded, size: 16, color: theme.accent),
                                  label: Text('Shuffle', style: TextStyle(color: theme.accent, fontSize: 13)),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: theme.accent),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  ),
                                  onPressed: () {
                                    controller.setPlaybackSourceDescription('Playing from ${playlist.name}');
                                    controller.shufflePlay(playlist.songs);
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
                Divider(color: theme.border, height: 1),

                // Reorderable list of tracks
                Expanded(
                  child: ReorderableListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: playlist.songs.length,
                    onReorderItem: (oldIndex, newIndex) {
                      controller.reorderPlaylistSongs(playlist.id, oldIndex, newIndex);
                    },
                    itemBuilder: (context, idx) {
                      final song = playlist.songs[idx];
                      final isPlaying = controller.currentSong?.id == song.id && controller.isPlaying;
                      final isFav = controller.isFavorite(song.id);

                      return PremiumSongTile(
                        key: ValueKey('pl_song_${song.id}_$idx'),
                        song: song,
                        isPlaying: isPlaying,
                        isFavorite: isFav,
                        onTap: () => controller.playSong(
                          song,
                          queueContext: playlist.songs,
                          sourceContext: 'Playing from ${playlist.name}',
                        ),
                        onFavoriteToggle: () => controller.toggleFavorite(song.id),
                        trailing: IconButton(
                          icon: Icon(Icons.remove_circle_outline_rounded, color: theme.textDisabled, size: 20),
                          tooltip: 'Remove from playlist',
                          onPressed: () {
                            controller.removeSongFromPlaylist(playlist.id, song.id);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      ),
    );
  }

  void _showPlaylistOptions(
    BuildContext context,
    MusicPlayerController controller,
    Playlist playlist,
  ) {
    final theme = context.soniqo;
    showPremiumBottomSheet(
      context: context,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.queue_music_rounded, color: theme.accent),
              title: Text(playlist.name, style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700)),
              subtitle: Text(AppStrings.tracks(playlist.songs.length), style: TextStyle(color: theme.textSecondary)),
            ),
            Divider(color: theme.border),
            ListTile(
              leading: Icon(Icons.play_circle_filled_rounded, color: theme.accent),
              title: Text('Play All', style: TextStyle(color: theme.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                controller.setPlaybackSourceDescription('Playing from ${playlist.name}');
                controller.playAll(playlist.songs);
              },
            ),
            ListTile(
              leading: Icon(Icons.shuffle_rounded, color: theme.accent),
              title: Text('Shuffle Play', style: TextStyle(color: theme.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                controller.setPlaybackSourceDescription('Playing from ${playlist.name}');
                controller.shufflePlay(playlist.songs);
              },
            ),
            ListTile(
              leading: Icon(Icons.add_to_photos_rounded, color: theme.textPrimary),
              title: Text('Add to Queue', style: TextStyle(color: theme.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                controller.addSongsToQueue(playlist.songs);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Added ${AppStrings.tracks(playlist.songs.length)} to queue.')),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.edit_rounded, color: theme.accent),
              title: Text('Rename Playlist', style: TextStyle(color: theme.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                _showRenamePlaylistDialog(context, controller, playlist);
              },
            ),
            ListTile(
              leading: Icon(Icons.file_upload_outlined, color: theme.accent),
              title: Text('Export as M3U', style: TextStyle(color: theme.textPrimary)),
              onTap: () {
                Navigator.of(context).pop();
                _showExportM3uDialog(context, controller, playlist);
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded, color: theme.accentDeep),
              title: Text('Delete Playlist', style: TextStyle(color: theme.accentDeep)),
              onTap: () {
                Navigator.of(context).pop();
                _showDeletePlaylistDialog(context, controller, playlist);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showRenamePlaylistDialog(
    BuildContext context,
    MusicPlayerController controller,
    Playlist playlist,
  ) {
    final theme = context.soniqo;
    final textController = TextEditingController(text: playlist.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surfaceRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Rename Playlist', style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: textController,
          autofocus: true,
          style: TextStyle(color: theme.textPrimary),
          decoration: InputDecoration(
            hintText: 'Enter new playlist name',
            hintStyle: TextStyle(color: theme.textDisabled),
            filled: true,
            fillColor: theme.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: theme.accent, width: 1.2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel', style: TextStyle(color: theme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              final newName = textController.text.trim();
              if (newName.isNotEmpty) {
                controller.renamePlaylist(playlist.id, newName);
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showDeletePlaylistDialog(
    BuildContext context,
    MusicPlayerController controller,
    Playlist playlist,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        return PremiumConfirmationDialog(
          title: 'Delete Playlist',
          message: 'Are you sure you want to delete "${playlist.name}"? Audio files will remain safely in your library.',
          confirmText: 'Delete',
          isDestructive: true,
          onConfirm: () {
            controller.deletePlaylist(playlist.id);
            if (_selectedPlaylistId == playlist.id) {
              setState(() => _selectedPlaylistId = null);
            }
          },
        );
      },
    );
  }

  void _showExportM3uDialog(BuildContext context, MusicPlayerController controller, Playlist playlist) {
    final theme = context.soniqo;
    final m3uContent = controller.exportPlaylistToM3u(playlist.id);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: theme.surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.border, width: 1),
          ),
          title: Row(
            children: [
              Icon(Icons.file_upload_outlined, color: theme.accent, size: 20),
              const SizedBox(width: 8),
              Text(
                'Export ${playlist.name}',
                style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Standard M3U playlist format containing ${playlist.songs.length} track(s):',
                style: TextStyle(color: theme.textSecondary, fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              Container(
                height: 140,
                width: double.maxFinite,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: theme.border, width: 0.8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    m3uContent,
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontFamily: 'monospace',
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Close', style: TextStyle(color: theme.textSecondary)),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.accent,
                foregroundColor: theme.onAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: const Text('Copy M3U'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: m3uContent));
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('M3U playlist copied to clipboard'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  void _showImportM3uDialog(BuildContext context, MusicPlayerController controller) {
    final theme = context.soniqo;
    final nameController = TextEditingController(text: 'Imported Playlist');
    final m3uController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: theme.surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.border, width: 1),
          ),
          title: Row(
            children: [
              Icon(Icons.file_download_outlined, color: theme.accent, size: 20),
              const SizedBox(width: 8),
              Text(
                'Import M3U Playlist',
                style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paste M3U content or track file paths below:',
                  style: TextStyle(color: theme.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameController,
                  style: TextStyle(color: theme.textPrimary, fontSize: 13),
                  decoration: InputDecoration(
                    labelText: 'Playlist Name',
                    labelStyle: TextStyle(color: theme.textDisabled),
                    filled: true,
                    fillColor: theme.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: m3uController,
                  maxLines: 6,
                  style: TextStyle(color: theme.textPrimary, fontFamily: 'monospace', fontSize: 11),
                  decoration: InputDecoration(
                    hintText: '#EXTM3U\n#EXTINF:180,Artist - Song\n/path/to/song.mp3',
                    hintStyle: TextStyle(color: theme.textDisabled),
                    filled: true,
                    fillColor: theme.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel', style: TextStyle(color: theme.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.accent,
                foregroundColor: theme.onAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                final name = nameController.text.trim();
                final content = m3uController.text.trim();
                if (name.isNotEmpty && content.isNotEmpty) {
                  final count = controller.importPlaylistFromM3u(name, content);
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(count > 0
                          ? 'Imported playlist "$name" with $count track(s)'
                          : 'Created playlist "$name" (no local files matched)'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              },
              child: const Text('Import'),
            ),
          ],
        );
      },
    );
  }

  static String _formatTotalDuration(Duration d) {
    if (d.inSeconds <= 0) return '';
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) {
      return '${h}h ${m}m';
    }
    if (d.inMinutes > 0) {
      return '${d.inMinutes}m';
    }
    return '< 1m';
  }
}
