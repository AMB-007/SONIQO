import 'dart:io';
import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';

/// Group of duplicate tracks sharing the same content hash or title + artist + duration.
class DuplicateGroup {
  final Song primary;
  final List<Song> duplicates;

  DuplicateGroup({
    required this.primary,
    required this.duplicates,
  });

  int get totalSizeExtraBytes {
    int bytes = 0;
    for (final d in duplicates) {
      bytes += d.fileSizeBytes ?? 0;
    }
    return bytes;
  }
}

/// Advanced offline duplicates detection and resolution tool.
/// Allows users to detect identical or matching tracks, exclude them from library,
/// or permanently delete physical storage files with explicit confirmation dialogs.
class DuplicatesToolView extends StatefulWidget {
  const DuplicatesToolView({super.key});

  @override
  State<DuplicatesToolView> createState() => _DuplicatesToolViewState();
}

class _DuplicatesToolViewState extends State<DuplicatesToolView> {
  bool _isScanning = true;
  List<DuplicateGroup> _duplicateGroups = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scanDuplicates());
  }

  void _scanDuplicates() {
    final controller = MusicPlayerScope.of(context);
    final songs = controller.allSongs;
    final groups = <DuplicateGroup>[];
    final processedIds = <String>{};

    for (int i = 0; i < songs.length; i++) {
      final s1 = songs[i];
      if (processedIds.contains(s1.id)) continue;

      final matching = <Song>[];
      for (int j = i + 1; j < songs.length; j++) {
        final s2 = songs[j];
        if (processedIds.contains(s2.id)) continue;

        // Check condition 1: Identical content hash
        final hashMatch = s1.contentHash != null &&
            s1.contentHash!.isNotEmpty &&
            s1.contentHash == s2.contentHash;

        // Check condition 2: Same title + artist + similar duration (within 3 seconds)
        final titleMatch = s1.title.trim().toLowerCase() == s2.title.trim().toLowerCase();
        final artistMatch = s1.artist.trim().toLowerCase() == s2.artist.trim().toLowerCase();
        final durDiff = (s1.duration.inSeconds - s2.duration.inSeconds).abs();
        final metadataMatch = titleMatch && artistMatch && durDiff <= 3;

        if (hashMatch || metadataMatch) {
          matching.add(s2);
          processedIds.add(s2.id);
        }
      }

      if (matching.isNotEmpty) {
        processedIds.add(s1.id);
        groups.add(DuplicateGroup(primary: s1, duplicates: matching));
      }
    }

    if (mounted) {
      setState(() {
        _duplicateGroups = groups;
        _isScanning = false;
      });
    }
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _excludeSong(BuildContext context, MusicPlayerController controller, Song song) async {
    await controller.removeSongFromLibrary(song, excludeFromFutureScans: true);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Excluded "${song.title}" from library.'),
          backgroundColor: AppColors.elevatedSurface,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _scanDuplicates();
    }
  }

  Future<void> _confirmAndDeleteSong(BuildContext context, MusicPlayerController controller, Song song) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.elevatedSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.subtleBorder, width: 1),
        ),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 24),
            SizedBox(width: 8),
            Text('Delete File?', style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w700)),
          ],
        ),
        content: Text(
          'Are you sure you want to permanently delete "${song.title}"?\n\nFile:\n${song.filePath ?? 'Unknown location'}\n\nThis action cannot be undone.',
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 13.5, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onAccent,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Permanently'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final success = await controller.deleteAudioFile(song);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'Deleted "${song.title}" file from storage.' : 'Could not delete file.'),
            backgroundColor: AppColors.elevatedSurface,
            behavior: SnackBarBehavior.floating,
          ),
        );
        _scanDuplicates();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);

    int totalExtraBytes = 0;
    int totalExtraCopies = 0;
    for (final g in _duplicateGroups) {
      totalExtraBytes += g.totalSizeExtraBytes;
      totalExtraCopies += g.duplicates.length;
    }

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: PremiumAppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primaryText),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: 'Duplicates Tool',
        subtitle: 'Detect & Clean Duplicate Copies',
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.silver),
            tooltip: 'Rescan',
            onPressed: () {
              setState(() => _isScanning = true);
              _scanDuplicates();
            },
          ),
        ],
      ),
      body: _isScanning
          ? const Center(child: CircularProgressIndicator(color: AppColors.porcelain))
          : _duplicateGroups.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.secondarySurface,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check_circle_outline_rounded, size: 54, color: AppColors.silver),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'No Duplicates Found',
                          style: TextStyle(color: AppColors.primaryText, fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Your local music library is clean and unique. No matching content hashes or track titles were detected.',
                          style: TextStyle(color: AppColors.secondaryText, fontSize: 13, height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  children: [
                    // Summary Banner
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.elevatedSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.secondarySurface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.copy_rounded, color: AppColors.porcelain, size: 24),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$totalExtraCopies Extra ${totalExtraCopies == 1 ? "Copy" : "Copies"} Found',
                                  style: const TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Wasted storage: ${_formatBytes(totalExtraBytes)} across ${_duplicateGroups.length} groups',
                                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Duplicate Groups
                    ..._duplicateGroups.map((group) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.elevatedSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          group.primary.title,
                                          style: const TextStyle(
                                            color: AppColors.primaryText,
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          group.primary.artist,
                                          style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.secondarySurface,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '${group.duplicates.length + 1} tracks',
                                      style: const TextStyle(color: AppColors.silver, fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(color: AppColors.subtleBorder, height: 1),

                            // Primary Track (Original to keep)
                            ListTile(
                              leading: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.porcelain.withAlpha(40),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'KEEP',
                                  style: TextStyle(color: AppColors.porcelain, fontSize: 10, fontWeight: FontWeight.w800),
                                ),
                              ),
                              title: Text(
                                group.primary.filePath != null ? File(group.primary.filePath!).path.split(Platform.pathSeparator).last : 'Original Copy',
                                style: const TextStyle(color: AppColors.primaryText, fontSize: 12.5, fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${group.primary.fileFormat} • ${_formatBytes(group.primary.fileSizeBytes ?? 0)}',
                                style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                              ),
                              dense: true,
                            ),

                            // Duplicates list
                            ...group.duplicates.map((dup) {
                              return Container(
                                decoration: const BoxDecoration(
                                  border: Border(top: BorderSide(color: AppColors.subtleBorder, width: 0.5)),
                                ),
                                child: ListTile(
                                  leading: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.secondarySurface,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'COPY',
                                      style: TextStyle(color: AppColors.mutedText, fontSize: 10, fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                  title: Text(
                                    dup.filePath != null ? File(dup.filePath!).path.split(Platform.pathSeparator).last : 'Duplicate Copy',
                                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12.5),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    '${dup.fileFormat} • ${_formatBytes(dup.fileSizeBytes ?? 0)}',
                                    style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.visibility_off_rounded, size: 18, color: AppColors.silver),
                                        tooltip: 'Exclude from Library',
                                        onPressed: () => _excludeSong(context, controller, dup),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                                        tooltip: 'Delete File',
                                        onPressed: () => _confirmAndDeleteSong(context, controller, dup),
                                      ),
                                    ],
                                  ),
                                  dense: true,
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
    );
  }
}
