import 'dart:io';
import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../services/artwork_cache_service.dart';
import '../services/local_database_service.dart';
import '../services/permission_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/soniqo_brand_assets.dart';
import 'duplicates_tool_view.dart';
import 'theme_gallery_view.dart';

/// Application Settings view providing full local control over playback, library,
/// storage cache, data backups, exclusions, and offline privacy.
/// Styled in pure monochrome obsidian & silver.
class SettingsView extends StatefulWidget {
  const SettingsView({super.key});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  bool _autoResume = true;
  bool _reduceEffects = false;
  bool _pauseOnHeadphoneDisconnect = true;
  bool _duckOnCall = true;
  String _cacheSizeStr = 'Checking...';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final resumeVal = await LocalDatabaseService.instance.getSetting('auto_resume');
    final reduceVal = await LocalDatabaseService.instance.getSetting('reduce_effects');
    final duckVal = await LocalDatabaseService.instance.getSetting('audio_duck');

    // Calculate artwork cache size
    try {
      final cacheDir = await ArtworkCacheService.getCacheDirectory();
      int totalBytes = 0;
      if (cacheDir.existsSync()) {
        final files = cacheDir.listSync(recursive: true);
        for (final f in files) {
          if (f is File) totalBytes += f.lengthSync();
        }
      }
      final mb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);
      if (mounted) {
        setState(() {
          _autoResume = resumeVal != 'false';
          _reduceEffects = reduceVal == 'true';
          _duckOnCall = duckVal != 'false';
          _cacheSizeStr = '$mb MB';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _cacheSizeStr = '0.0 MB');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: PremiumAppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.primaryText),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: 'Settings',
        subtitle: 'SONIQO Offline System',
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        children: [
          // 0. Appearance & Worlds
          const PremiumSectionHeader(title: 'Appearance & Worlds'),
          Container(
            decoration: BoxDecoration(
              color: AppColors.elevatedSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.subtleBorder, width: 0.8),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.palette_outlined, color: AppColors.silver),
                  title: const Text(
                    'Themed Worlds',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Active: ${ThemeManager.instance.activeWorld.displayName}',
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ThemeGalleryView()),
                    );
                  },
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                ListTile(
                  leading: const Icon(Icons.style_outlined, color: AppColors.silver),
                  title: const Text(
                    'Skin Level',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    ThemeManager.instance.skinLevel == SkinLevel.fullWorld
                        ? 'Full World (ambient aura & tinted surfaces)'
                        : 'Minimal (neutral charcoal background, accent on controls)',
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  trailing: SegmentedButton<SkinLevel>(
                    segments: const [
                      ButtonSegment<SkinLevel>(
                        value: SkinLevel.fullWorld,
                        label: Text('Full', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                      ButtonSegment<SkinLevel>(
                        value: SkinLevel.minimal,
                        label: Text('Minimal', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                      ),
                    ],
                    selected: {ThemeManager.instance.skinLevel},
                    onSelectionChanged: (Set<SkinLevel> newSelection) {
                      final selected = newSelection.first;
                      ThemeManager.instance.setSkinLevel(
                        selected,
                        onSavePref: (k, v) => controller.setSetting(k, v),
                      );
                      setState(() {});
                    },
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                SwitchListTile.adaptive(
                  value: ThemeManager.instance.autoNightSwitchEnabled,
                  activeThumbColor: AppColors.porcelain,
                  activeTrackColor: AppColors.silver.withAlpha(120),
                  inactiveThumbColor: AppColors.mutedText,
                  inactiveTrackColor: AppColors.secondarySurface,
                  title: const Text(
                    'Auto Night Theme',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Automatically switch to Midnight Jazz after 9:00 PM',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  onChanged: (val) {
                    ThemeManager.instance.setAutoNightSwitch(
                      val,
                      onSavePref: (k, v) => controller.setSetting(k, v),
                    );
                  },
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                SwitchListTile.adaptive(
                  value: ThemeManager.instance.isIconChangeEnabled,
                  activeThumbColor: AppColors.porcelain,
                  activeTrackColor: AppColors.silver.withAlpha(120),
                  inactiveThumbColor: AppColors.mutedText,
                  inactiveTrackColor: AppColors.secondarySurface,
                  title: const Text(
                    'Change App Icon with Theme',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Dynamically update launcher icon to match selected world',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  onChanged: (val) {
                    if (val) {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          backgroundColor: AppColors.elevatedSurface,
                          title: const Text('Dynamic App Icon', style: TextStyle(color: AppColors.primaryText)),
                          content: const Text(
                            'Note: Switching launcher icons uses Android component aliases. On some launchers, the change may take a few seconds or reset home screen placement.',
                            style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: AppColors.silver, foregroundColor: AppColors.primaryBackground),
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                ThemeManager.instance.setIconChangeEnabled(
                                  true,
                                  onSavePref: (k, v) => controller.setSetting(k, v),
                                );
                              },
                              child: const Text('Enable'),
                            ),
                          ],
                        ),
                      );
                    } else {
                      ThemeManager.instance.setIconChangeEnabled(
                        false,
                        onSavePref: (k, v) => controller.setSetting(k, v),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 1. Playback Section
          const PremiumSectionHeader(title: 'Audio Playback'),
          Container(
            decoration: BoxDecoration(
              color: AppColors.elevatedSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.subtleBorder, width: 0.8),
            ),
            child: Column(
              children: [
                SwitchListTile.adaptive(
                  value: _autoResume,
                  activeThumbColor: AppColors.porcelain,
                  activeTrackColor: AppColors.silver.withAlpha(120),
                  inactiveThumbColor: AppColors.mutedText,
                  inactiveTrackColor: AppColors.secondarySurface,
                  title: const Text(
                    'Remember Playback State',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Restore active track & position on app launch',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  onChanged: (val) {
                    setState(() => _autoResume = val);
                    controller.setAutoResume(val);
                  },
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                SwitchListTile.adaptive(
                  value: controller.gaplessPlayback,
                  activeThumbColor: AppColors.porcelain,
                  activeTrackColor: AppColors.silver.withAlpha(120),
                  inactiveThumbColor: AppColors.mutedText,
                  inactiveTrackColor: AppColors.secondarySurface,
                  title: const Text(
                    'Gapless Playback',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Seamless transition between consecutive tracks with zero silence',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  onChanged: (val) {
                    controller.setGaplessPlayback(val);
                  },
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Experimental Crossfade',
                            style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: controller.crossfadeSeconds > 0
                                  ? AppColors.silver.withAlpha(40)
                                  : AppColors.secondarySurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              controller.crossfadeSeconds == 0 ? 'Off' : '${controller.crossfadeSeconds}s',
                              style: TextStyle(
                                color: controller.crossfadeSeconds > 0 ? AppColors.silver : AppColors.mutedText,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Fades volume between outgoing and incoming tracks. Hardware equalizer engages once crossfade completes.',
                        style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: AppColors.porcelain,
                          inactiveTrackColor: AppColors.secondarySurface,
                          trackHeight: 3.0,
                          thumbColor: AppColors.porcelain,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                        ),
                        child: Slider(
                          value: controller.crossfadeSeconds.toDouble(),
                          min: 0.0,
                          max: 12.0,
                          divisions: 12,
                          onChanged: (val) {
                            controller.setCrossfadeSeconds(val.round());
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                SwitchListTile.adaptive(
                  value: _reduceEffects,
                  activeThumbColor: AppColors.porcelain,
                  activeTrackColor: AppColors.silver.withAlpha(120),
                  inactiveThumbColor: AppColors.mutedText,
                  inactiveTrackColor: AppColors.secondarySurface,
                  title: const Text(
                    'Reduce Effects',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Turn off vinyl spin, visualizer, glow & blur for battery saving',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  onChanged: (val) {
                    setState(() => _reduceEffects = val);
                    controller.setReduceEffects(val);
                  },
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                SwitchListTile.adaptive(
                  value: _pauseOnHeadphoneDisconnect,
                  activeThumbColor: AppColors.porcelain,
                  activeTrackColor: AppColors.silver.withAlpha(120),
                  inactiveThumbColor: AppColors.mutedText,
                  inactiveTrackColor: AppColors.secondarySurface,
                  title: const Text(
                    'Headphone Auto-Pause',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Pause audio immediately when headphones disconnect',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  onChanged: (val) {
                    setState(() => _pauseOnHeadphoneDisconnect = val);
                  },
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                SwitchListTile.adaptive(
                  value: _duckOnCall,
                  activeThumbColor: AppColors.porcelain,
                  activeTrackColor: AppColors.silver.withAlpha(120),
                  inactiveThumbColor: AppColors.mutedText,
                  inactiveTrackColor: AppColors.secondarySurface,
                  title: const Text(
                    'Audio Focus Ducking',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Lower volume temporarily during system navigation and calls',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  onChanged: (val) {
                    setState(() => _duckOnCall = val);
                    LocalDatabaseService.instance.setSetting('audio_duck', val.toString());
                  },
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                ListTile(
                  leading: const Icon(Icons.timer_outlined, color: AppColors.silver),
                  title: const Text(
                    'Sleep Timer',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    controller.isSleepTimerActive
                        ? (controller.isSleepTimerEndOfTrack
                            ? 'Pausing after current track'
                            : 'Active (${controller.sleepTimerRemaining?.inMinutes ?? 0}m remaining)')
                        : 'Automatically pause playback',
                    style: TextStyle(
                      color: controller.isSleepTimerActive ? AppColors.accent : AppColors.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
                  onTap: () => SleepTimerSheet.show(context, controller),
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active_rounded, color: AppColors.silver),
                  title: const Text(
                    'Media Notification & Controls',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Show album artwork, seekbar & buttons in status bar & lock screen',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await PermissionService.requestNotificationPermission();
                      await PermissionService.openAppSettingsPage();
                    },
                    child: const Text('Configure', style: TextStyle(color: AppColors.silver, fontWeight: FontWeight.w600)),
                  ),
                  onTap: () async {
                    await PermissionService.requestNotificationPermission();
                    await PermissionService.openAppSettingsPage();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 2. Library & Storage Section
          const PremiumSectionHeader(title: 'Library & Storage'),
          Container(
            decoration: BoxDecoration(
              color: AppColors.elevatedSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.subtleBorder, width: 0.8),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.sync_rounded, color: AppColors.silver),
                  title: const Text(
                    'Rescan Library',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Check registered directories for newly added music',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  trailing: controller.isImporting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.silver),
                        )
                      : const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
                  onTap: controller.isImporting ? null : () => controller.rescanLibrary(),
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                ListTile(
                  leading: const Icon(Icons.image_outlined, color: AppColors.silver),
                  title: const Text(
                    'Artwork Cache',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Currently using $_cacheSizeStr',
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  trailing: TextButton(
                    onPressed: _showClearCacheDialog,
                    child: const Text('Clear', style: TextStyle(color: AppColors.silver)),
                  ),
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                ListTile(
                  leading: const Icon(Icons.copy_rounded, color: AppColors.silver),
                  title: const Text(
                    'Duplicates Finder',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Detect identical tracks and clean extra copies',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const DuplicatesToolView()),
                    );
                  },
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                ListTile(
                  leading: const Icon(Icons.filter_list_off_rounded, color: AppColors.silver),
                  title: const Text(
                    'Library Exclusions',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${controller.excludedSongsCount} tracks excluded from rescans',
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  trailing: controller.excludedSongsCount > 0
                      ? TextButton(
                          onPressed: () => _showClearExclusionsDialog(controller),
                          child: const Text('Reset', style: TextStyle(color: AppColors.silver)),
                        )
                      : null,
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                const ListTile(
                  leading: Icon(Icons.audio_file_rounded, color: AppColors.silver),
                  title: Text(
                    'Supported Audio Formats',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'MP3, FLAC, WAV, AAC, M4A, OGG, OPUS (Media3/ExoPlayer)',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 3. Data & Privacy Section
          const PremiumSectionHeader(title: 'Data & Privacy'),
          Container(
            decoration: BoxDecoration(
              color: AppColors.elevatedSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.subtleBorder, width: 0.8),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.history_rounded, color: AppColors.silver),
                  title: const Text(
                    'Clear Playback History',
                    style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Reset listening history and playtime statistics',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  onTap: _showClearHistoryDialog,
                ),
                const Divider(color: AppColors.subtleBorder, height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_rounded, color: AppColors.error),
                  title: const Text(
                    'Reset Library Index',
                    style: TextStyle(color: AppColors.error, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Clears local index without deleting audio files from storage',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  onTap: _showResetLibraryDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 4. About SONIQO
          const PremiumSectionHeader(title: 'About'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.elevatedSurface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.subtleBorder, width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primarySurface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.subtleBorder, width: 1.0),
                      ),
                      child: Center(
                        child: SoniqoEmblem(size: 26, color: AppColors.porcelain),
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SONIQO Mobile',
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Version 2.0 (Monochrome Obsidian)',
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'SONIQO is a luxury, 100% offline local Android music player with zero cloud trackers, zero advertisements, and complete privacy. All audio metadata and equalizer profiles reside exclusively on your device.',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _showClearCacheDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return PremiumConfirmationDialog(
          title: 'Clear Artwork Cache',
          message: 'This will purge extracted artwork from cache. Original music files are never altered, and artwork will safely regenerate as tracks are played.',
          confirmText: 'Clear Cache',
          onConfirm: () async {
            await ArtworkCacheService.clearCache();
            _loadSettings();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Artwork cache cleared successfully.')),
              );
            }
          },
        );
      },
    );
  }

  void _showClearExclusionsDialog(MusicPlayerController controller) {
    showDialog(
      context: context,
      builder: (ctx) {
        return PremiumConfirmationDialog(
          title: 'Reset Library Exclusions',
          message: 'Clear all exclusion rules? Songs you previously removed from SONIQO will now be discovered again on the next folder rescan.',
          confirmText: 'Reset Exclusions',
          onConfirm: () async {
            await controller.clearLibraryExclusions();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Library exclusions reset.')),
              );
            }
          },
        );
      },
    );
  }

  void _showClearHistoryDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return PremiumConfirmationDialog(
          title: 'Clear Playback History',
          message: 'Reset your playback history and playtime statistics? Your imported music collection and playlists remain completely untouched.',
          confirmText: 'Clear History',
          isDestructive: true,
          onConfirm: () {
            final controller = MusicPlayerScope.of(context);
            controller.clearPlaybackHistory();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Playback history reset.')),
            );
          },
        );
      },
    );
  }

  void _showResetLibraryDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return PremiumConfirmationDialog(
          title: 'Reset Library Index',
          message: 'This will clear the indexed song database inside SONIQO. Your original audio files on storage will NOT be deleted. You can re-import them at any time.',
          confirmText: 'Reset Index',
          isDestructive: true,
          onConfirm: () {
            final controller = MusicPlayerScope.of(context);
            controller.resetDatabaseIndex();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Library index reset. Re-import music to restore.')),
            );
          },
        );
      },
    );
  }
}
