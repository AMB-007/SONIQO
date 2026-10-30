import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'music_player_scope.dart';

/// Modal dialog facilitating native audio file import with format information.
class AddMusicDialog extends StatefulWidget {
  const AddMusicDialog({super.key});

  @override
  State<AddMusicDialog> createState() => _AddMusicDialogState();
}

class _AddMusicDialogState extends State<AddMusicDialog> {
  bool _isImporting = false;

  Future<void> _handleImport(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final controller = MusicPlayerScope.read(context);

    setState(() {
      _isImporting = true;
    });

    final result = await controller.importAudioFiles();

    if (!mounted) return;

    setState(() {
      _isImporting = false;
    });
    navigator.pop();

    if (result.hasImported) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Successfully imported ${result.importedSongs.length} track(s)${result.duplicateCount > 0 ? " (${result.duplicateCount} duplicate(s) skipped)" : ""}.',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } else if (result.duplicateCount > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${result.duplicateCount} duplicate file(s) already in library.',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.grey1A : AppColors.pureWhite;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;

    return Dialog(
      backgroundColor: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: borderColor, width: 1),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.grey24 : AppColors.greyF5,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: borderColor, width: 1),
                        ),
                        child: Icon(
                          Icons.library_music_outlined,
                          size: 20,
                          color: primaryTextColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Import Local Music',
                        style: TextStyle(
                          color: primaryTextColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    tooltip: 'Close',
                    color: secondaryTextColor,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Divider(color: borderColor, height: 1),
              const SizedBox(height: 16),
              Text(
                'Select audio tracks from your device storage to add to your library.',
                style: TextStyle(
                  color: primaryTextColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Supported audio formats: MP3, WAV, FLAC, M4A, AAC, and OGG. Metadata (title, artist, album, and embedded artwork) will be extracted automatically.',
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.grey24 : AppColors.greyF5,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: borderColor, width: 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: secondaryTextColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Files are accessed locally via system file picker without scanning your entire filesystem.',
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: TextStyle(color: secondaryTextColor),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.pureWhite
                          : AppColors.pureBlack,
                      foregroundColor: isDark
                          ? AppColors.pureBlack
                          : AppColors.pureWhite,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    onPressed: _isImporting
                        ? null
                        : () => _handleImport(context),
                    icon: _isImporting
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: isDark
                                  ? AppColors.pureBlack
                                  : AppColors.pureWhite,
                            ),
                          )
                        : const Icon(Icons.file_open_rounded, size: 16),
                    label: Text(
                      _isImporting ? 'Importing...' : 'Select Audio Files',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
