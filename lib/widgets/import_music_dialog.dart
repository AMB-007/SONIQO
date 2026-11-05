import 'dart:io';
import 'package:flutter/material.dart';
import '../services/permission_service.dart';
import '../theme/app_theme.dart';
import 'music_player_scope.dart';

/// Modal dialog providing options to scan common device music folders,
/// import custom directories (with recursive toggle), or pick individual audio files.
/// Displays live progress bar, statistics, inline permission guidance, and error alerts.
class ImportMusicDialog extends StatefulWidget {
  const ImportMusicDialog({super.key});

  @override
  State<ImportMusicDialog> createState() => _ImportMusicDialogState();
}

class _ImportMusicDialogState extends State<ImportMusicDialog> {
  bool _recursive = true;
  String? _errorMessage;
  String? _noticeMessage;
  bool _hasPermission = true;
  bool _isPermanentlyDenied = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    if (!Platform.isAndroid) return;
    final hasPerm = await PermissionService.hasAudioPermission();
    final permDenied = await PermissionService.isStoragePermissionPermanentlyDenied();
    if (mounted) {
      setState(() {
        _hasPermission = hasPerm;
        _isPermanentlyDenied = permDenied;
      });
    }
  }

  Future<void> _requestPermission() async {
    final granted = await PermissionService.requestStorageAndAudioPermissions();
    if (!granted) {
      // Also attempt manageExternalStorage on Android 11+
      await PermissionService.requestManageExternalStoragePermission();
    }
    await _checkPermissions();
  }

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
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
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
                                'Auto-organize by language & genre',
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

              // Storage Permission Warning Banner (if permission is missing)
              if (!_hasPermission && Platform.isAndroid) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.4), width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.security_update_warning_rounded, color: AppColors.warning, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _isPermanentlyDenied
                              ? 'Storage permission blocked. Please enable file/audio access in Android Settings.'
                              : 'Storage permission is required to read audio tracks from your device.',
                          style: TextStyle(
                            color: primaryTextColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _isPermanentlyDenied
                            ? () => PermissionService.openAppSettingsPage()
                            : _requestPermission,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.warning,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          _isPermanentlyDenied ? 'Settings' : 'Grant',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Inline Error Message Banner
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.35), width: 1),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: primaryTextColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (_errorMessage!.contains('permission') || _errorMessage!.contains('Permission') || _errorMessage!.contains('Settings'))
                        TextButton(
                          onPressed: () => PermissionService.openAppSettingsPage(),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.error,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Inline Notice Banner
              if (_noticeMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: (isDark ? AppColors.grey24 : AppColors.greyF5),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: secondaryTextColor, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _noticeMessage!,
                          style: TextStyle(
                            color: primaryTextColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              if (!isImporting) ...[
                // OPTION 1: QUICK SCAN DEVICE MUSIC (RECOMMENDED FOR ANDROID)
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
                          Icon(Icons.auto_awesome_rounded, size: 22, color: primaryTextColor),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Quick Scan Device Music',
                                  style: TextStyle(
                                    color: primaryTextColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Auto-scans standard folders (Music, Downloads, SD card)',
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
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                            foregroundColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.flash_on_rounded, size: 18),
                          label: const Text(
                            'Scan Device Music',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          onPressed: () async {
                            setState(() {
                              _errorMessage = null;
                              _noticeMessage = null;
                            });
                            final scaffold = ScaffoldMessenger.of(context);
                            final nav = Navigator.of(context);
                            final res = await controller.scanCommonMusicFolders(recursive: _recursive);
                            if (!mounted) return;
                            if (res.hasImported) {
                              scaffold.showSnackBar(
                                SnackBar(
                                  content: Text('Imported ${res.importedSongs.length} track(s) into your library!'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              nav.pop();
                            } else {
                              setState(() {
                                if (res.errorMessage != null) {
                                  _errorMessage = res.errorMessage;
                                } else if (res.duplicateCount > 0) {
                                  _noticeMessage = '${res.duplicateCount} duplicate track(s) already in library.';
                                } else if (!res.wasCancelled) {
                                  _errorMessage = 'No supported audio files found on device.';
                                }
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // OPTION 2: SELECT SPECIFIC FOLDER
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
                                  'Select Music Folder',
                                  style: TextStyle(
                                    color: primaryTextColor,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Choose a specific directory to import',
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
                      const SizedBox(height: 10),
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
                                'Scan subfolders recursively',
                                style: TextStyle(
                                  color: secondaryTextColor,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 42,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: primaryTextColor,
                            side: BorderSide(color: borderColor),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          icon: const Icon(Icons.folder_rounded, size: 18),
                          label: const Text(
                            'Choose Folder',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          onPressed: () async {
                            setState(() {
                              _errorMessage = null;
                              _noticeMessage = null;
                            });
                            final scaffold = ScaffoldMessenger.of(context);
                            final nav = Navigator.of(context);
                            final res = await controller.importFolder(recursive: _recursive);
                            if (!mounted) return;
                            if (res.hasImported) {
                              scaffold.showSnackBar(
                                SnackBar(
                                  content: Text('Imported ${res.importedSongs.length} track(s) from ${res.scannedLocation ?? 'selected folder'}!'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              nav.pop();
                            } else {
                              setState(() {
                                if (res.errorMessage != null) {
                                  _errorMessage = res.errorMessage;
                                } else if (res.duplicateCount > 0) {
                                  _noticeMessage = '${res.duplicateCount} duplicate file(s) skipped (already in library).';
                                } else if (!res.wasCancelled) {
                                  _errorMessage = 'No supported audio files found in chosen folder.';
                                }
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // OPTION 3: SELECT AUDIO FILES DIRECTLY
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
                                  'Pick individual or multiple tracks (MP3, WAV, FLAC, M4A, AAC, OGG, OPUS)',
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
                            setState(() {
                              _errorMessage = null;
                              _noticeMessage = null;
                            });
                            final scaffold = ScaffoldMessenger.of(context);
                            final nav = Navigator.of(context);
                            final res = await controller.importAudioFiles();
                            if (!mounted) return;
                            if (res.hasImported) {
                              scaffold.showSnackBar(
                                SnackBar(
                                  content: Text('Imported ${res.importedSongs.length} audio file(s) into your library!'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              nav.pop();
                            } else {
                              setState(() {
                                if (res.errorMessage != null) {
                                  _errorMessage = res.errorMessage;
                                } else if (res.duplicateCount > 0) {
                                  _noticeMessage = '${res.duplicateCount} file(s) already in library.';
                                } else if (!res.wasCancelled) {
                                  _noticeMessage = 'No files selected.';
                                }
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // OPTION 4: RESCAN PREVIOUS LOCATIONS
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
                      const SizedBox(height: 12),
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
