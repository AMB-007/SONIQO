import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'music_player_scope.dart';

/// Modal dialog providing options to import folders (with recursive toggle)
/// or audio files, showing a live progress bar, statistics, and cancellation.
class ImportMusicDialog extends StatefulWidget {
  const ImportMusicDialog({super.key});

  @override
  State<ImportMusicDialog> createState() => _ImportMusicDialogState();
}

class _ImportMusicDialogState extends State<ImportMusicDialog> {
  bool _recursive = true;

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.grey1A : AppColors.pureWhite;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;

    final isImporting = controller.isImporting;
    final progress = controller.importProgress;

    return Dialog(
      backgroundColor: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: borderColor, width: 1),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 680),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.grey24 : AppColors.greyF5,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: borderColor, width: 1),
                          ),
                          child: Icon(
                            Icons.drive_folder_upload_rounded,
                            size: 20,
                            color: primaryTextColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Import Music Library',
                                style: TextStyle(
                                  color: primaryTextColor,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                'Auto-organize by language, mood & genre',
                                style: TextStyle(
                                  color: secondaryTextColor,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isImporting)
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

              if (!isImporting) ...[
                // Folder Scanning Options
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.grey24 : AppColors.greyF5,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.folder_open_rounded, size: 22, color: primaryTextColor),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Import Music Folder',
                                  style: TextStyle(
                                    color: primaryTextColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Select a directory containing your audio library',
                                  style: TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // Recursive toggle checkbox
                      InkWell(
                        onTap: () {
                          setState(() {
                            _recursive = !_recursive;
                          });
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: _recursive,
                                activeColor: primaryTextColor,
                                checkColor: bgColor,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                onChanged: (val) {
                                  setState(() {
                                    _recursive = val ?? true;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Scan subfolders recursively (recommended)',
                                style: TextStyle(
                                  color: secondaryTextColor,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 42,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                            foregroundColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.folder_rounded, size: 18),
                          label: const Text(
                            'Select Folder',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          onPressed: () async {
                            final nav = Navigator.of(context);
                            final res = await controller.importFolder(recursive: _recursive);
                            if (mounted && res.hasImported) {
                              nav.pop();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Individual Files Option
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.grey24 : AppColors.greyF5,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.audio_file_outlined, size: 22, color: primaryTextColor),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Select Audio Files',
                                  style: TextStyle(
                                    color: primaryTextColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Pick individual or multiple songs (MP3, WAV, FLAC, M4A, AAC, OGG)',
                                  style: TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 42,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primaryTextColor,
                            side: BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.file_open_rounded, size: 18),
                          label: const Text(
                            'Pick Files',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          onPressed: () async {
                            final nav = Navigator.of(context);
                            final res = await controller.importAudioFiles();
                            if (mounted && res.hasImported) {
                              nav.pop();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Rescan Option
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.grey24 : AppColors.greyF5,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.sync_rounded, size: 22, color: primaryTextColor),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rescan Imported Locations',
                                  style: TextStyle(
                                    color: primaryTextColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Check previously added folders for new tracks',
                                  style: TextStyle(
                                    color: secondaryTextColor,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 42,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primaryTextColor,
                            side: BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text(
                            'Rescan Now',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          onPressed: () async {
                            final nav = Navigator.of(context);
                            await controller.rescanLibrary();
                            if (mounted) nav.pop();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // ACTIVE SCANNING / IMPORT PROGRESS VIEW
                Text(
                  progress?.currentStatus ?? 'Processing audio files...',
                  style: TextStyle(
                    color: primaryTextColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress?.percentage ?? 0.0,
                  backgroundColor: isDark ? AppColors.grey24 : AppColors.greyD9,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isDark ? AppColors.pureWhite : AppColors.pureBlack,
                  ),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 16),
                // Detailed Stats Grid
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.grey24 : AppColors.greyF5,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Column(
                    children: [
                      _ProgressStatRow(
                        label: 'Source',
                        value: progress?.sourceName ?? 'Selected folder',
                        textColor: primaryTextColor,
                      ),
                      const SizedBox(height: 8),
                      _ProgressStatRow(
                        label: 'Files Discovered',
                        value: '${progress?.filesDiscovered ?? 0}',
                        textColor: secondaryTextColor,
                      ),
                      const SizedBox(height: 8),
                      _ProgressStatRow(
                        label: 'Supported Audio Files',
                        value: '${progress?.supportedFiles ?? 0}',
                        textColor: secondaryTextColor,
                      ),
                      const SizedBox(height: 8),
                      _ProgressStatRow(
                        label: 'Successfully Imported',
                        value: '${progress?.successfullyImported ?? 0}',
                        textColor: primaryTextColor,
                        isBold: true,
                      ),
                      const SizedBox(height: 8),
                      _ProgressStatRow(
                        label: 'Duplicates Skipped',
                        value: '${progress?.duplicatesSkipped ?? 0}',
                        textColor: secondaryTextColor,
                      ),
                      const SizedBox(height: 8),
                      _ProgressStatRow(
                        label: 'Failed Imports',
                        value: '${progress?.failedImports ?? 0}',
                        textColor: secondaryTextColor,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: secondaryTextColor,
                        side: BorderSide(color: borderColor),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      icon: const Icon(Icons.cancel_outlined, size: 16),
                      label: const Text('Cancel Scan'),
                      onPressed: () => controller.cancelImport(),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressStatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;
  final bool isBold;

  const _ProgressStatRow({
    required this.label,
    required this.value,
    required this.textColor,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
