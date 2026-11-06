import 'dart:io';
import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../services/music_import_service.dart';
import '../services/permission_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';
import '../widgets/themed_icon.dart';
import '../widgets/themed_surface.dart';
import 'music_player_scope.dart';

/// Themed modal sheet and dialog providing options to scan common device music folders,
/// import custom directories (with recursive toggle), or pick individual audio files.
/// Displays live progress bar, statistics, permission guidance, and a completion result sheet.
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
  ImportResult? _lastResult;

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
      await PermissionService.requestManageExternalStoragePermission();
    }
    await _checkPermissions();
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final theme = context.soniqo;
    final isImporting = controller.isImporting;
    final progress = controller.importProgress;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 720),
        child: ThemedSurface(
          variant: ThemedSurfaceVariant.dialog,
          padding: const EdgeInsets.all(20.0),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header (Safe from clipping at all font sizes)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.accentContainer,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.accent.withAlpha(80), width: 1),
                      ),
                      child: ThemedIcon(
                        icon: SoniqoIcon.importMusic,
                        size: 22,
                        color: theme.accent,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Import Music Library',
                            style: TextStyle(
                              color: theme.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Local offline audio scanner',
                            style: TextStyle(
                              color: theme.textSecondary,
                              fontSize: 12.5,
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isImporting)
                      IconButton(
                        icon: Icon(Icons.close_rounded, size: 20, color: theme.textSecondary),
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(color: theme.border, height: 1),
                const SizedBox(height: 16),

                // Permission Guidance Card
                if (!_hasPermission && Platform.isAndroid) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.accentContainer,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.accent.withAlpha(90), width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.shield_outlined, color: theme.accent, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Storage Access Permission Required',
                                style: TextStyle(
                                  color: theme.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Android requires permission to index your local audio files. SONIQO operates 100% offline and never uploads or tracks your data.',
                          style: TextStyle(color: theme.textSecondary, fontSize: 11.5, height: 1.3),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.accent,
                              foregroundColor: theme.onAccent,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: _isPermanentlyDenied
                                ? () => PermissionService.openAppSettingsPage()
                                : _requestPermission,
                            child: Text(
                              _isPermanentlyDenied ? 'Open Settings' : 'Grant Permission',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Error Banner
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withAlpha(25),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.error.withAlpha(80), width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: TextStyle(color: theme.textPrimary, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Notice Banner
                if (_noticeMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.border, width: 1),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: theme.accent, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _noticeMessage!,
                            style: TextStyle(color: theme.textPrimary, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Result Card (when an import was completed)
                if (_lastResult != null && !isImporting) ...[
                  _buildResultCard(context, controller, theme, _lastResult!),
                  const SizedBox(height: 14),
                ],

                // Main Scanning Options
                if (!isImporting) ...[
                  // 1. Quick Scan Device Music
                  _buildOptionCard(
                    theme: theme,
                    icon: Icons.flash_on_rounded,
                    title: 'Quick Scan Device Music',
                    description: 'Auto-scans standard folders (Music, Downloads, Audio)',
                    actionText: 'Scan Device Music',
                    isPrimary: true,
                    onTap: () async {
                      setState(() {
                        _errorMessage = null;
                        _noticeMessage = null;
                        _lastResult = null;
                      });
                      final res = await controller.scanCommonMusicFolders(recursive: _recursive);
                      if (!mounted) return;
                      _handleImportResult(res);
                    },
                  ),
                  const SizedBox(height: 12),

                  // 2. Select Music Folder
                  _buildOptionCard(
                    theme: theme,
                    icon: Icons.folder_open_rounded,
                    title: 'Select Music Folder',
                    description: 'Choose a specific directory to import and create a folder playlist',
                    actionText: 'Choose Folder',
                    extraContent: InkWell(
                      onTap: () => setState(() => _recursive = !_recursive),
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: Checkbox(
                                value: _recursive,
                                activeColor: theme.accent,
                                checkColor: theme.onAccent,
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                onChanged: (val) => setState(() => _recursive = val ?? true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Scan subfolders recursively',
                                style: TextStyle(color: theme.textSecondary, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    onTap: () async {
                      setState(() {
                        _errorMessage = null;
                        _noticeMessage = null;
                        _lastResult = null;
                      });
                      final res = await controller.importFolder(recursive: _recursive);
                      if (!mounted) return;
                      _handleImportResult(res);
                    },
                  ),
                  const SizedBox(height: 12),

                  // 3. Select Audio Files
                  _buildOptionCard(
                    theme: theme,
                    icon: Icons.audio_file_outlined,
                    title: 'Select Audio Files',
                    description: 'Pick individual or batch audio tracks (MP3, FLAC, M4A, WAV, AAC, OGG)',
                    actionText: 'Pick Files',
                    onTap: () async {
                      setState(() {
                        _errorMessage = null;
                        _noticeMessage = null;
                        _lastResult = null;
                      });
                      final res = await controller.importAudioFiles();
                      if (!mounted) return;
                      _handleImportResult(res);
                    },
                  ),
                  const SizedBox(height: 12),

                  // 4. Rescan Imported Locations
                  _buildOptionCard(
                    theme: theme,
                    icon: Icons.sync_rounded,
                    title: 'Rescan Imported Locations',
                    description: 'Check previously configured folders for new or modified tracks',
                    actionText: 'Rescan Now',
                    onTap: () async {
                      setState(() {
                        _errorMessage = null;
                        _noticeMessage = null;
                        _lastResult = null;
                      });
                      await controller.rescanLibrary();
                      if (mounted) {
                        setState(() {
                          _noticeMessage = 'Library rescan completed successfully.';
                        });
                      }
                    },
                  ),
                ] else ...[
                  // Active Progress View
                  Text(
                    progress?.currentStatus ?? 'Scanning files...',
                    style: TextStyle(color: theme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress?.percentage ?? 0.0,
                    backgroundColor: theme.surface,
                    valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.border, width: 0.8),
                    ),
                    child: Column(
                      children: [
                        _ProgressRow(label: 'Folder', value: progress?.sourceName ?? 'Storage', textColor: theme.textPrimary),
                        const SizedBox(height: 6),
                        _ProgressRow(label: 'Files Discovered', value: '${progress?.filesDiscovered ?? 0}', textColor: theme.textSecondary),
                        const SizedBox(height: 6),
                        _ProgressRow(label: 'Supported Tracks', value: '${progress?.supportedFiles ?? 0}', textColor: theme.textSecondary),
                        const SizedBox(height: 6),
                        _ProgressRow(
                          label: 'Successfully Imported',
                          value: '${progress?.successfullyImported ?? 0}',
                          textColor: theme.accent,
                          isBold: true,
                        ),
                        const SizedBox(height: 6),
                        _ProgressRow(label: 'Duplicates Skipped', value: '${progress?.duplicatesSkipped ?? 0}', textColor: theme.textSecondary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: theme.textSecondary,
                        side: BorderSide(color: theme.border),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 16),
                      label: const Text('Cancel Scan'),
                      onPressed: () => controller.cancelImport(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _handleImportResult(ImportResult res) {
    if (res.hasImported) {
      setState(() {
        _lastResult = res;
      });
    } else {
      setState(() {
        if (res.errorMessage != null) {
          _errorMessage = res.errorMessage;
        } else if (res.duplicateCount > 0) {
          _noticeMessage = '${res.duplicateCount} track(s) already in library.';
        } else if (!res.wasCancelled) {
          _errorMessage = 'No supported audio files found.';
        }
      });
    }
  }

  Widget _buildResultCard(
    BuildContext context,
    MusicPlayerController controller,
    SoniqoTheme theme,
    ImportResult result,
  ) {
    final songs = result.importedSongs;
    final folderName = result.scannedLocation != null
        ? result.scannedLocation!.split(Platform.pathSeparator).last
        : 'Imported Tracks';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.accentContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.accent.withAlpha(120), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_rounded, color: theme.accent, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Imported ${songs.length} Song${songs.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Playlist created: "$folderName"',
            style: TextStyle(color: theme.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.accent,
                    foregroundColor: theme.onAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('Play All'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    controller.playAll(songs);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.accent,
                    side: BorderSide(color: theme.accent),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.shuffle_rounded, size: 16),
                  label: const Text('Shuffle'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    controller.shufflePlay(songs);
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required SoniqoTheme theme,
    required IconData icon,
    required String title,
    required String description,
    required String actionText,
    required VoidCallback onTap,
    bool isPrimary = false,
    Widget? extraContent,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: theme.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: TextStyle(
                        color: theme.textSecondary,
                        fontSize: 11.5,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (extraContent != null) ...[
            const SizedBox(height: 8),
            extraContent,
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: isPrimary
                ? ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: Icon(icon, size: 16),
                    label: Text(actionText, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    onPressed: onTap,
                  )
                : OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.textPrimary,
                      side: BorderSide(color: theme.border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: Icon(icon, size: 16, color: theme.accent),
                    label: Text(actionText, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    onPressed: onTap,
                  ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;
  final bool isBold;

  const _ProgressRow({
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
