import '../widgets/themed_surface.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../services/artwork_cache_service.dart';
import '../services/artwork_regeneration_service.dart';
import '../services/local_database_service.dart';
import '../services/performance_monitor_service.dart';
import '../services/permission_service.dart';
import '../services/power_management_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/soniqo_brand_assets.dart';
import 'duplicates_tool_view.dart';
import 'last_exits_view.dart';
import 'performance_log_view.dart';
import 'playback_log_view.dart';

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
  bool _pauseOnHeadphoneDisconnect = true;
  bool _duckOnCall = true;
  String _cacheSizeStr = 'Checking...';
  int _devTapCount = 0;
  bool _isDeveloperModeUnlocked = false;
  bool _isIgnoringBattery = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final resumeVal = await LocalDatabaseService.instance.getSetting('auto_resume');
    final duckVal = await LocalDatabaseService.instance.getSetting('audio_duck');
    final ignoringBattery = await PowerManagementService.isIgnoringBatteryOptimizations();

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
          _duckOnCall = duckVal != 'false';
          _isIgnoringBattery = ignoringBattery;
          _cacheSizeStr = '$mb MB';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isIgnoringBattery = ignoringBattery;
          _cacheSizeStr = '0.0 MB';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final theme = context.soniqo;

    return ThemedBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: PremiumAppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: theme.textPrimary),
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
          // 0. Appearance
          const PremiumSectionHeader(title: 'Appearance'),
          Container(
            decoration: BoxDecoration(
              color: theme.surfaceRaised,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: theme.border, width: 0.8),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.contrast_rounded, color: theme.textPrimary, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Appearance Mode',
                                  style: TextStyle(
                                    color: theme.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: AppTypography.groteskFont,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Strict greyscale design. Pure black or pure white.',
                                  style: TextStyle(
                                    color: theme.textSecondary,
                                    fontSize: 12,
                                    fontFamily: AppTypography.groteskFont,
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
                        child: SegmentedButton<MonoAppearance>(
                          segments: const [
                            ButtonSegment<MonoAppearance>(
                              value: MonoAppearance.black,
                              label: Text('Black', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                            ButtonSegment<MonoAppearance>(
                              value: MonoAppearance.white,
                              label: Text('White', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                            ButtonSegment<MonoAppearance>(
                              value: MonoAppearance.system,
                              label: Text('System', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                          ],
                          selected: {ThemeManager.instance.appearance},
                          onSelectionChanged: (Set<MonoAppearance> selection) {
                            ThemeManager.instance.setAppearance(
                              selection.first,
                              onSavePref: (k, v) => controller.setSetting(k, v),
                            );
                            setState(() {});
                          },
                          style: ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: WidgetStateProperty.all(
                              const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                            ),
                            backgroundColor: WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.selected)) return theme.inverse;
                              return theme.surface;
                            }),
                            foregroundColor: WidgetStateProperty.resolveWith((states) {
                              if (states.contains(WidgetState.selected)) return theme.onInverse;
                              return theme.textSecondary;
                            }),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: theme.border, height: 1),
                SwitchListTile.adaptive(
                  value: controller.reduceMotion,
                  activeThumbColor: theme.onInverse,
                  activeTrackColor: theme.inverse,
                  inactiveThumbColor: theme.textDisabled,
                  inactiveTrackColor: theme.surface,
                  title: Text(
                    'Reduce Motion',
                    style: TextStyle(
                      color: theme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      fontFamily: AppTypography.groteskFont,
                    ),
                  ),
                  subtitle: Text(
                    'Replaces animations with instant transitions. Also follows Android system settings.',
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontSize: 12,
                      fontFamily: AppTypography.groteskFont,
                    ),
                  ),
                  onChanged: (val) {
                    controller.setReduceMotion(val);
                    setState(() {});
                  },
                ),
              ],
            ),
            ),
          ),
          const SizedBox(height: 18),

          // 1. Playback Section
          const PremiumSectionHeader(title: 'Audio Playback'),
          Container(
            decoration: BoxDecoration(
              color: theme.surfaceRaised,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: theme.border, width: 0.8),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
              children: [
                SwitchListTile.adaptive(
                  value: _autoResume,
                  activeThumbColor: theme.onAccent,
                  activeTrackColor: theme.accent.withAlpha(120),
                  inactiveThumbColor: theme.textDisabled,
                  inactiveTrackColor: theme.surface,
                  title: Text(
                    'Remember Playback State',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Restore active track & position on app launch',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  onChanged: (val) {
                    setState(() => _autoResume = val);
                    controller.setAutoResume(val);
                  },
                ),
                Divider(color: theme.border, height: 1),
                ListTile(
                  title: Text(
                    'When App Cleared from Recents',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    controller.onRecentsCleared == 'keepPlaying'
                        ? 'Keep playing (system memory permitting)'
                        : 'Pause and remember position (Recommended)',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: BorderRadius.zero,
                      border: Border.all(color: theme.border, width: 0.8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: controller.onRecentsCleared,
                        dropdownColor: theme.surfaceRaised,
                        icon: Icon(Icons.arrow_drop_down_rounded, color: theme.accent),
                        style: TextStyle(color: theme.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                        items: const [
                          DropdownMenuItem(
                            value: 'pauseAndRemember',
                            child: Text('Pause & Remember'),
                          ),
                          DropdownMenuItem(
                            value: 'keepPlaying',
                            child: Text('Keep Playing'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            controller.setOnRecentsCleared(val);
                            setState(() {});
                          }
                        },
                      ),
                    ),
                  ),
                ),
                Divider(color: theme.border, height: 1),
                ListTile(
                  title: Row(
                    children: [
                      Text(
                        'Keep Playback Alive',
                        style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: _isIgnoringBattery ? theme.accentContainer : theme.surface,
                          borderRadius: BorderRadius.zero,
                          border: Border.all(color: theme.border, width: 0.6),
                        ),
                        child: Text(
                          _isIgnoringBattery ? 'Unrestricted' : 'Optimized',
                          style: TextStyle(
                            color: _isIgnoringBattery ? theme.accent : theme.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    'Prevent aggressive OEM battery savers (ColorOS, MIUI, OxygenOS) from killing background playback',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  trailing: Icon(Icons.battery_charging_full_rounded, color: theme.accent, size: 22),
                  onTap: () => _showBatteryOptimizationGuidanceDialog(),
                ),
                Divider(color: theme.border, height: 1),
                SwitchListTile.adaptive(
                  value: controller.gaplessPlayback,
                  activeThumbColor: theme.onAccent,
                  activeTrackColor: theme.accent.withAlpha(120),
                  inactiveThumbColor: theme.textDisabled,
                  inactiveTrackColor: theme.surface,
                  title: Text(
                    'Gapless Playback',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Seamless transition between consecutive tracks with zero silence',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  onChanged: (val) {
                    controller.setGaplessPlayback(val);
                  },
                ),
                Divider(color: theme.border, height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Experimental Crossfade',
                              style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: controller.crossfadeSeconds > 0
                                  ? theme.accentContainer
                                  : theme.surface,
                              borderRadius: BorderRadius.zero,
                            ),
                            child: Text(
                              controller.crossfadeSeconds == 0 ? 'Off' : '${controller.crossfadeSeconds}s',
                              style: TextStyle(
                                color: controller.crossfadeSeconds > 0 ? theme.accent : theme.textDisabled,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Fades volume between outgoing and incoming tracks. Hardware equalizer engages once crossfade completes.',
                        style: TextStyle(color: theme.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: theme.accent,
                          inactiveTrackColor: theme.surface,
                          trackHeight: 3.0,
                          thumbColor: theme.accent,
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
                Divider(color: theme.border, height: 1),
                SwitchListTile.adaptive(
                  value: _pauseOnHeadphoneDisconnect,
                  activeThumbColor: theme.onAccent,
                  activeTrackColor: theme.accent.withAlpha(120),
                  inactiveThumbColor: theme.textDisabled,
                  inactiveTrackColor: theme.surface,
                  title: Text(
                    'Headphone Auto-Pause',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Pause audio immediately when headphones disconnect',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  onChanged: (val) {
                    setState(() => _pauseOnHeadphoneDisconnect = val);
                  },
                ),
                Divider(color: theme.border, height: 1),
                SwitchListTile.adaptive(
                  value: _duckOnCall,
                  activeThumbColor: theme.onAccent,
                  activeTrackColor: theme.accent.withAlpha(120),
                  inactiveThumbColor: theme.textDisabled,
                  inactiveTrackColor: theme.surface,
                  title: Text(
                    'Audio Focus Ducking',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Lower volume temporarily during system navigation and calls',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  onChanged: (val) {
                    setState(() => _duckOnCall = val);
                    LocalDatabaseService.instance.setSetting('audio_duck', val.toString());
                  },
                ),
                Divider(color: theme.border, height: 1),
                ListTile(
                  leading: Icon(Icons.timer_outlined, color: theme.accent),
                  title: Text(
                    'Sleep Timer',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    controller.isSleepTimerActive
                        ? (controller.isSleepTimerEndOfTrack
                            ? 'Pausing after current track'
                            : 'Active (${controller.sleepTimerRemaining?.inMinutes ?? 0}m remaining)')
                        : 'Automatically pause playback',
                    style: TextStyle(
                      color: controller.isSleepTimerActive ? theme.accent : theme.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                  onTap: () => SleepTimerSheet.show(context, controller),
                ),
                Divider(color: theme.border, height: 1),
                ListTile(
                  leading: Icon(Icons.notifications_active_rounded, color: theme.accent),
                  title: Text(
                    'Media Notification & Controls',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Show album artwork, seekbar & buttons in status bar & lock screen',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await PermissionService.requestNotificationPermission();
                      await PermissionService.openAppSettingsPage();
                    },
                    child: Text('Configure', style: TextStyle(color: theme.accent, fontWeight: FontWeight.w600)),
                  ),
                  onTap: () async {
                    await PermissionService.requestNotificationPermission();
                    await PermissionService.openAppSettingsPage();
                  },
                ),
              ],
            ),
            ),
          ),
          const SizedBox(height: 18),

          // 2. Library & Storage Section
          const PremiumSectionHeader(title: 'Library & Storage'),
          Container(
            decoration: BoxDecoration(
              color: theme.surfaceRaised,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: theme.border, width: 0.8),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.sync_rounded, color: theme.accent),
                  title: Text(
                    'Rescan Library',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Check registered directories for newly added music',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  trailing: controller.isImporting
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: theme.accent),
                        )
                      : Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                  onTap: controller.isImporting ? null : () => controller.rescanLibrary(),
                ),
                Divider(color: theme.border, height: 1),
                ListTile(
                  leading: Icon(Icons.image_outlined, color: theme.accent),
                  title: Text(
                    'Artwork Cache',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Currently using $_cacheSizeStr',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: _showClearCacheDialog,
                        child: Text('Clear', style: TextStyle(color: theme.accent)),
                      ),
                      const SizedBox(width: 4),
                      TextButton(
                        onPressed: _showRebuildArtworkDialog,
                        child: Text('Rebuild', style: TextStyle(color: theme.accent)),
                      ),
                    ],
                  ),
                ),
                ValueListenableBuilder<ArtworkRegenerationProgress>(
                  valueListenable: ArtworkRegenerationService.instance.progressNotifier,
                  builder: (context, progress, _) {
                    if (!progress.isRunning && progress.completed == 0) return const SizedBox.shrink();
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      color: theme.surfaceRaised,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            progress.displayCounter,
                            style: TextStyle(
                              fontFamily: AppTypography.monoFont,
                              fontSize: 12,
                              color: theme.textSecondary,
                            ),
                          ),
                          if (progress.isRunning)
                            TextButton(
                              onPressed: () => ArtworkRegenerationService.instance.cancel(),
                              child: Text('Cancel', style: TextStyle(color: theme.accent, fontSize: 12)),
                            )
                          else
                            Text('Complete', style: TextStyle(color: theme.accent, fontSize: 12)),
                        ],
                      ),
                    );
                  },
                ),
                Divider(color: theme.border, height: 1),
                ListTile(
                  leading: Icon(Icons.copy_rounded, color: theme.accent),
                  title: Text(
                    'Duplicates Finder',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Detect identical tracks and clean extra copies',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const DuplicatesToolView()),
                    );
                  },
                ),
                Divider(color: theme.border, height: 1),
                ListTile(
                  leading: Icon(Icons.filter_list_off_rounded, color: theme.accent),
                  title: Text(
                    'Library Exclusions',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${controller.excludedSongsCount} tracks excluded from rescans',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  trailing: controller.excludedSongsCount > 0
                      ? TextButton(
                          onPressed: () => _showClearExclusionsDialog(controller),
                          child: Text('Reset', style: TextStyle(color: theme.accent)),
                        )
                      : null,
                ),
                Divider(color: theme.border, height: 1),
                ListTile(
                  leading: Icon(Icons.audio_file_rounded, color: theme.accent),
                  title: Text(
                    'Supported Audio Formats',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'MP3, FLAC, WAV, AAC, M4A, OGG, OPUS (Media3/ExoPlayer)',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                ),
              ],
            ),
            ),
          ),
          const SizedBox(height: 18),

          // 3. Data & Privacy Section
          const PremiumSectionHeader(title: 'Data & Privacy'),
          Container(
            decoration: BoxDecoration(
              color: theme.surfaceRaised,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: theme.border, width: 0.8),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.zero,
              clipBehavior: Clip.antiAlias,
              child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.history_rounded, color: theme.accent),
                  title: Text(
                    'Clear Playback History',
                    style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Reset listening history and playtime statistics',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  onTap: _showClearHistoryDialog,
                ),
                Divider(color: theme.border, height: 1),
                ListTile(
                  leading: Icon(Icons.delete_sweep_rounded, color: theme.accentDeep),
                  title: Text(
                    'Reset Library Index',
                    style: TextStyle(color: theme.accentDeep, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Clears local index without deleting audio files from storage',
                    style: TextStyle(color: theme.textSecondary, fontSize: 12),
                  ),
                  onTap: _showResetLibraryDialog,
                ),
              ],
            ),
            ),
          ),
          const SizedBox(height: 18),

          // 4. Developer Diagnostics (Unlocked by tapping version 7 times)
          if (_isDeveloperModeUnlocked || controller.showPerformanceOverlay || PerformanceMonitorService.instance.isMonitoring) ...[
            const PremiumSectionHeader(title: 'Developer Diagnostics'),
            Container(
              decoration: BoxDecoration(
                color: theme.surfaceRaised,
                borderRadius: BorderRadius.zero,
                border: Border.all(color: theme.border, width: 0.8),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.zero,
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile.adaptive(
                      value: controller.showPerformanceOverlay,
                      activeThumbColor: theme.onAccent,
                      activeTrackColor: theme.accent.withAlpha(120),
                      inactiveThumbColor: theme.textDisabled,
                      inactiveTrackColor: theme.surface,
                      title: Text(
                        'Performance Overlay',
                        style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Display real-time GPU rasterizer & UI thread frame timing graphs (target <16ms)',
                        style: TextStyle(color: theme.textSecondary, fontSize: 12),
                      ),
                      onChanged: (val) {
                        controller.setShowPerformanceOverlay(val);
                        setState(() {});
                      },
                    ),
                    const Divider(height: 1),
                    ListenableBuilder(
                      listenable: PerformanceMonitorService.instance,
                      builder: (context, _) {
                        final monitor = PerformanceMonitorService.instance;
                        return Column(
                          children: [
                            SwitchListTile.adaptive(
                              value: monitor.isMonitoring,
                              activeThumbColor: theme.onAccent,
                              activeTrackColor: theme.accent.withAlpha(120),
                              inactiveThumbColor: theme.textDisabled,
                              inactiveTrackColor: theme.surface,
                              title: Text(
                                'Frame Monitor',
                                style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Sample SchedulerBinding frame timings in 5-minute rolling window',
                                style: TextStyle(color: theme.textSecondary, fontSize: 12),
                              ),
                              onChanged: (_) {
                                monitor.toggleMonitoring();
                              },
                            ),
                            const Divider(height: 1),
                            SwitchListTile.adaptive(
                              value: monitor.isPerfSafeMode,
                              activeThumbColor: theme.onAccent,
                              activeTrackColor: theme.accent.withAlpha(120),
                              inactiveThumbColor: theme.textDisabled,
                              inactiveTrackColor: theme.surface,
                              title: Text(
                                'Performance Safe Mode',
                                style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                'Disable particles, shaders, tilt and blur to isolate UI raster vs data lag',
                                style: TextStyle(color: theme.textSecondary, fontSize: 12),
                              ),
                              onChanged: (val) {
                                monitor.setPerfSafeMode(val);
                              },
                            ),
                          ],
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.analytics_rounded, color: theme.accent),
                      title: Text(
                        'Performance Telemetry Log',
                        style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'View per-screen frame tables, p90/p99 latency, and export report',
                        style: TextStyle(color: theme.textSecondary, fontSize: 12),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PerformanceLogView()),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.history_rounded, color: theme.accent),
                      title: Text(
                        'Playback Event Log',
                        style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Inspect last 300 playback commands, callers, durations, errors & copy log',
                        style: TextStyle(color: theme.textSecondary, fontSize: 12),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const PlaybackLogView()),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.power_settings_new_rounded, color: theme.accent),
                      title: Text(
                        'Last exits',
                        style: TextStyle(color: theme.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'Inspect last 20 Android process terminations (ANR, crash, low-memory) & copy',
                        style: TextStyle(color: theme.textSecondary, fontSize: 12),
                      ),
                      trailing: Icon(Icons.chevron_right_rounded, color: theme.textDisabled),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const LastExitsView()),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],

          // 5. About SONIQO
          const PremiumSectionHeader(title: 'About'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.surfaceRaised,
              borderRadius: BorderRadius.zero,
              border: Border.all(color: theme.border, width: 0.8),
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
                        color: theme.surface,
                        borderRadius: BorderRadius.zero,
                        border: Border.all(color: theme.border, width: 1.0),
                      ),
                      child: Center(
                        child: SoniqoEmblem(size: 26, color: theme.textPrimary),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.zero,
                        onTap: () {
                          setState(() {
                            _devTapCount++;
                            if (_devTapCount >= 7) {
                              if (!_isDeveloperModeUnlocked) {
                                _isDeveloperModeUnlocked = true;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Developer diagnostics unlocked!'),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            } else if (_devTapCount >= 3) {
                              final remaining = 7 - _devTapCount;
                              ScaffoldMessenger.of(context).hideCurrentSnackBar();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Tap $remaining more times to unlock Developer Diagnostics.'),
                                  duration: const Duration(milliseconds: 600),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SONIQO Mobile',
                                style: TextStyle(
                                  color: theme.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Version 3.2.0 (${ThemeManager.instance.activeWorld.displayName})',
                                style: TextStyle(
                                  color: theme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'SONIQO is a luxury, 100% offline local Android music player with zero cloud trackers, zero advertisements, and complete privacy. All audio metadata and equalizer profiles reside exclusively on your device.',
                  style: TextStyle(
                    color: theme.textSecondary,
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
    ),
  );
  }

  void _showClearCacheDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return PremiumConfirmationDialog(
          title: 'Clear Artwork Cache',
          message: 'This will purge extracted artwork thumbnails. Original music files are never altered, and artwork will safely regenerate automatically.',
          confirmText: 'Clear Cache',
          onConfirm: () async {
            await ArtworkCacheService.clearThumbnails();
            await _loadSettings();
            if (mounted) {
              final controller = MusicPlayerScope.of(context);
              unawaited(ArtworkRegenerationService.instance.startColdStartVerification(
                allSongs: controller.allSongs,
                currentSong: controller.currentSong,
                queue: controller.queue,
                continueListening: controller.recentlyPlayed,
              ));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Artwork thumbnails cleared. Regenerating in background.')),
              );
            }
          },
        );
      },
    );
  }

  void _showRebuildArtworkDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return PremiumConfirmationDialog(
          title: 'Rebuild Artwork',
          message: 'Force re-extract all album and track cover art from embedded audio tags in background.',
          confirmText: 'Rebuild All',
          onConfirm: () async {
            if (mounted) {
              final controller = MusicPlayerScope.of(context);
              await ArtworkRegenerationService.instance.forceRebuildAllArtwork(controller.allSongs);
              await _loadSettings();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Force rebuilding artwork in background...')),
                );
              }
            }
          },
        );
      },
    );
  }

  void _showBatteryOptimizationGuidanceDialog() {
    final theme = context.soniqo;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: theme.border, width: 0.8),
        ),
        title: Row(
          children: [
            Icon(Icons.battery_alert_rounded, color: theme.accent, size: 24),
            const SizedBox(width: 10),
            Text('Keep Playback Alive', style: TextStyle(color: theme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aggressive task managers on ColorOS, realme, MIUI, OxygenOS, and EMUI kill background audio services when the screen turns off.',
              style: TextStyle(color: theme.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 12),
            Text(
              'Recommended Steps:',
              style: TextStyle(color: theme.textPrimary, fontSize: 13, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              '1. Tap "Request Exemption" below to disable battery optimization.\n'
              '2. Lock SONIQO in Recents (swipe down or tap lock icon in app switcher).\n'
              '3. Enable "Allow Background Activity" and "Auto-start" in App Info.',
              style: TextStyle(color: theme.textSecondary, fontSize: 12, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Close', style: TextStyle(color: theme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
            ),
            onPressed: () async {
              Navigator.of(ctx).pop();
              await PowerManagementService.requestIgnoreBatteryOptimizations();
              await _loadSettings();
            },
            child: const Text('Request Exemption'),
          ),
        ],
      ),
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
