import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../services/equalizer_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/equalizer_curve_painter.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/rotary_knob.dart';
import '../widgets/themed_surface.dart';
import '../widgets/vu_meter.dart';

enum EqPanelSnap { peek, half, full }

/// Rebuilt fixed-budget Equalizer View conforming to SONIQO's 10 Themed Worlds.
/// Guarantees zero whole-page scroll, full visibility across all phone sizes,
/// 3-position snapping panel (PEEK, HALF, FULL), 4 tab destinations (PRESETS,
/// TONE, SPACE, METERS), and hardware-accurate DSP controls.
class EqualizerView extends StatefulWidget {
  const EqualizerView({super.key});

  @override
  State<EqualizerView> createState() => _EqualizerViewState();
}

class _EqualizerViewState extends State<EqualizerView>
    with SingleTickerProviderStateMixin {
  final EqualizerService _eq = EqualizerService.instance;
  final TextEditingController _searchController = TextEditingController();

  int _selectedTabIndex = 0; // 0: Presets, 1: Tone, 2: Space, 3: Meters
  EqPanelSnap _panelSnap = EqPanelSnap.half;
  bool _isLocked = false;
  String _selectedCategory = 'all';
  String _searchQuery = '';
  double _dragStartY = 0.0;
  EqPanelSnap _dragStartSnap = EqPanelSnap.half;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showInfoSheet(BuildContext context, SoniqoTheme theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.surfaceRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: theme.accent, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'AudioFX Engine Info',
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildInfoRow('Engine Status', _eq.isHardwareAttached ? 'Hardware AudioFX Attached' : 'Offline DSP Engine', theme),
                _buildInfoRow('Audio Session ID', _eq.activeSessionId != null ? '#${_eq.activeSessionId}' : 'Global Session (0)', theme),
                _buildInfoRow('Bands Configured', '${_eq.bandMode == EqBandMode.five ? 5 : 10} Bands (${_eq.bandMode.name.toUpperCase()})', theme),
                _buildInfoRow('Active Output', _eq.currentProfile.name.toUpperCase(), theme),
                _buildInfoRow('Current Profile', _eq.currentPreset.name, theme),
                _buildInfoRow('A/B Compare Mode', _eq.isAbComparing ? 'Engaged (Flat Bypass)' : 'Inactive (EQ Active)', theme),
                const SizedBox(height: 12),
                Text(
                  'SONIQO features full hardware AudioFX acceleration on Android with smooth offline DSP fallback when running in background.',
                  style: TextStyle(color: theme.textSecondary, fontSize: 11.5, height: 1.4),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value, SoniqoTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: theme.textSecondary, fontSize: 12.5)),
          Text(value, style: TextStyle(color: theme.accent, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  void _showSavePresetDialog(BuildContext context, SoniqoTheme theme) {
    final nameCtrl = TextEditingController(text: 'My Preset');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surfaceRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Save Current as Preset',
          style: TextStyle(color: theme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Save your active frequency curve and bass boost as a custom preset.',
              style: TextStyle(color: theme.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              autofocus: true,
              style: TextStyle(color: theme.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                labelText: 'Preset Name',
                labelStyle: TextStyle(color: theme.accent),
                filled: true,
                fillColor: theme.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: theme.accent, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: theme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.accent,
              foregroundColor: theme.onAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isNotEmpty) {
                _eq.saveCustomPreset(name);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Saved "$name" to My Presets'),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showCustomPresetOptions(BuildContext context, EqPreset preset, SoniqoTheme theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.surfaceRaised,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.edit_rounded, color: theme.accent),
              title: Text('Rename "${preset.name}"', style: TextStyle(color: theme.textPrimary)),
              onTap: () {
                Navigator.pop(ctx);
                _showRenamePresetDialog(context, preset, theme);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
              title: Text('Delete "${preset.name}"', style: const TextStyle(color: AppColors.error)),
              onTap: () {
                Navigator.pop(ctx);
                _eq.deleteCustomPreset(preset.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Deleted "${preset.name}"'),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showRenamePresetDialog(BuildContext context, EqPreset preset, SoniqoTheme theme) {
    final ctrl = TextEditingController(text: preset.name);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surfaceRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Rename Preset', style: TextStyle(color: theme.textPrimary, fontSize: 16)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: TextStyle(color: theme.textPrimary),
          decoration: InputDecoration(
            labelText: 'New Name',
            filled: true,
            fillColor: theme.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: theme.textSecondary))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: theme.accent, foregroundColor: theme.onAccent),
            onPressed: () {
              final newName = ctrl.text.trim();
              if (newName.isNotEmpty) {
                _eq.renameCustomPreset(preset.id, newName);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Rename'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    MusicPlayerController? controller;
    try {
      controller = MusicPlayerScope.of(context);
    } catch (_) {}

    final isPlaying = controller?.isPlaying ?? false;
    final reduceEffects = controller?.reduceEffects ?? false;

    return ListenableBuilder(
      listenable: _eq,
      builder: (context, _) {
        final activeBands = _eq.activeBands;
        final presets = _eq.presets;
        final activePreset = _eq.currentPreset;
        final activeThemeId = ThemeManager.instance.activeWorld.id;

        return ThemedBackground(
          showAmbient: true,
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final totalHeight = constraints.maxHeight;
                  final totalWidth = constraints.maxWidth;
                  final isLandscape = totalWidth > totalHeight;

                  if (isLandscape) {
                    return _buildLandscapeLayout(
                      context,
                      controller,
                      theme,
                      activeBands,
                      presets,
                      activePreset,
                      activeThemeId,
                      isPlaying,
                      reduceEffects,
                      totalWidth,
                      totalHeight,
                    );
                  }

                  return _buildPortraitLayout(
                    context,
                    controller,
                    theme,
                    activeBands,
                    presets,
                    activePreset,
                    activeThemeId,
                    isPlaying,
                    reduceEffects,
                    totalWidth,
                    totalHeight,
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  /// Portrait layout with strict fixed-budget proportions and snapping bottom panel
  Widget _buildPortraitLayout(
    BuildContext context,
    MusicPlayerController? controller,
    SoniqoTheme theme,
    List<EqBand> activeBands,
    List<EqPreset> presets,
    EqPreset activePreset,
    String activeThemeId,
    bool isPlaying,
    bool reduceEffects,
    double totalWidth,
    double totalHeight,
  ) {
    const headerHeight = 56.0;
    const controlsRowHeight = 46.0;
    final nonPanelTopHeight = headerHeight + controlsRowHeight;

    // Canvas height budget: between 34% and 42% of total height, minimum 220 dp
    final flexibleCanvasHeight = (totalHeight * 0.38).clamp(220.0, 320.0);

    // Panel height depending on snap state
    final double panelHeight;
    switch (_panelSnap) {
      case EqPanelSnap.peek:
        panelHeight = 60.0;
        break;
      case EqPanelSnap.half:
        // Half snap ensures at least 260 dp visible below tab bar
        final remainingBelowCanvas = totalHeight - nonPanelTopHeight - flexibleCanvasHeight;
        panelHeight = math.max(remainingBelowCanvas, 316.0);
        break;
      case EqPanelSnap.full:
        // Full snap fills screen below header
        panelHeight = totalHeight - headerHeight - 10.0;
        break;
    }

    return Stack(
      children: [
        // Upper Fixed Deck: Header + Controls Row + Sound Canvas
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildCompactHeader(context, controller, theme),
              _buildCompactControlRow(theme),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: InteractiveEqCurveView(
                  height: flexibleCanvasHeight,
                  bands: activeBands,
                  isEnabled: _eq.isEnabled,
                  accentColor: theme.accent,
                  surfaceColor: theme.surface,
                  borderColor: theme.border,
                  isPlaying: isPlaying,
                  reduceEffects: reduceEffects,
                  themeId: activeThemeId,
                  isLocked: _isLocked,
                  activePresetName: activePreset.name,
                  onPresetChipTap: () {
                    setState(() {
                      _selectedTabIndex = 0;
                      _panelSnap = EqPanelSnap.half;
                    });
                  },
                  onResetAll: () => _eq.resetToFlat(),
                  onBandChanged: (data) {
                    if (_isLocked) return;
                    if (_eq.bandMode == EqBandMode.five) {
                      _eq.setFiveBandGain(data.index, data.gainDb);
                    } else {
                      _eq.setBandGain(data.index, data.gainDb);
                    }
                  },
                ),
              ),
            ],
          ),
        ),

        // Bottom Snapping Panel
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: panelHeight,
          child: _buildBottomPanel(context, theme, presets, activePreset, activeThemeId, isPlaying, reduceEffects),
        ),
      ],
    );
  }

  /// Landscape layout: two balanced columns side-by-side
  Widget _buildLandscapeLayout(
    BuildContext context,
    MusicPlayerController? controller,
    SoniqoTheme theme,
    List<EqBand> activeBands,
    List<EqPreset> presets,
    EqPreset activePreset,
    String activeThemeId,
    bool isPlaying,
    bool reduceEffects,
    double totalWidth,
    double totalHeight,
  ) {
    return Column(
      children: [
        _buildCompactHeader(context, controller, theme),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Column: Controls Row + Sound Canvas
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 8, 12),
                  child: Column(
                    children: [
                      _buildCompactControlRow(theme),
                      const SizedBox(height: 6),
                      Expanded(
                        child: InteractiveEqCurveView(
                          height: totalHeight - 120,
                          bands: activeBands,
                          isEnabled: _eq.isEnabled,
                          accentColor: theme.accent,
                          surfaceColor: theme.surface,
                          borderColor: theme.border,
                          isPlaying: isPlaying,
                          reduceEffects: reduceEffects,
                          themeId: activeThemeId,
                          isLocked: _isLocked,
                          activePresetName: activePreset.name,
                          onPresetChipTap: () => setState(() => _selectedTabIndex = 0),
                          onResetAll: () => _eq.resetToFlat(),
                          onBandChanged: (data) {
                            if (_isLocked) return;
                            if (_eq.bandMode == EqBandMode.five) {
                              _eq.setFiveBandGain(data.index, data.gainDb);
                            } else {
                              _eq.setBandGain(data.index, data.gainDb);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Right Column: Full Tabs Panel
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 14, 12),
                  child: _buildBottomPanel(context, theme, presets, activePreset, activeThemeId, isPlaying, reduceEffects, isLandscape: true),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Header row (56 dp): back/title "Equalizer", edit-lock, reset, A/B, power switch
  Widget _buildCompactHeader(BuildContext context, MusicPlayerController? controller, SoniqoTheme theme) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          // Back button (pops route or returns to Home tab in shell)
          IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: theme.textPrimary, size: 20),
            tooltip: 'Back',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else if (controller != null) {
                controller.setNavIndex(0);
              }
            },
          ),
          const SizedBox(width: 4),

          // Title + AudioFX Info tap
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showInfoSheet(context, theme),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      'Equalizer',
                      style: TextStyle(
                        color: theme.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Tooltip(
                    message: 'AudioFX Session Info',
                    child: Icon(Icons.info_outline_rounded, size: 14, color: theme.textSecondary),
                  ),
                ],
              ),
            ),
          ),

          // Edit-Lock Toggle Button
          IconButton(
            icon: Icon(
              _isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
              size: 18,
              color: _isLocked ? theme.accent : theme.textSecondary,
            ),
            tooltip: _isLocked ? 'Locked (Tap to unlock)' : 'Unlocked (Tap to lock)',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() {
                _isLocked = !_isLocked;
              });
            },
          ),

          // Reset Flat Button
          IconButton(
            icon: Icon(
              Icons.restart_alt_rounded,
              size: 19,
              color: (_eq.isEnabled && !_isLocked) ? theme.accent : theme.textDisabled,
            ),
            tooltip: 'Reset Flat (0 dB)',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            onPressed: (_eq.isEnabled && !_isLocked)
                ? () async {
                    await HapticFeedback.mediumImpact();
                    await _eq.resetToFlat();
                  }
                : null,
          ),
          const SizedBox(width: 2),

          // A/B Compare Toggle Button
          InkWell(
            onTap: _eq.isEnabled ? () => _eq.toggleAbCompare() : null,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              decoration: BoxDecoration(
                color: _eq.isAbComparing ? theme.accentDeep.withValues(alpha: 0.3) : theme.surfaceRaised,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: _eq.isAbComparing ? theme.accentDeep : theme.border,
                  width: 0.8,
                ),
              ),
              child: Text(
                _eq.isAbComparing ? 'B: FLAT' : 'A: EQ',
                style: TextStyle(
                  color: _eq.isAbComparing ? theme.accentDeep : theme.accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),

          // Master Power Switch (compact)
          Transform.scale(
            scale: 0.80,
            child: Switch.adaptive(
              value: _eq.isEnabled,
              activeThumbColor: theme.accent,
              activeTrackColor: theme.accentDeep.withValues(alpha: 0.45),
              inactiveThumbColor: theme.textDisabled,
              inactiveTrackColor: theme.surfaceRaised,
              onChanged: (val) {
                _eq.setEnabled(val);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Compact control row: Output profile chips + 5/10-Band sliding toggle (wraps if narrow)
  Widget _buildCompactControlRow(SoniqoTheme theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          // Output Profile segmented buttons (Speaker, Wired, Bluetooth)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildOutputChip(AudioOutputProfile.speaker, Icons.speaker_rounded, 'Speaker', theme),
              const SizedBox(width: 4),
              _buildOutputChip(AudioOutputProfile.wired, Icons.headphones_rounded, 'Wired', theme),
              const SizedBox(width: 4),
              _buildOutputChip(AudioOutputProfile.bluetooth, Icons.bluetooth_audio_rounded, 'BT', theme),
            ],
          ),

          // 5-Band | 10-Band Segmented Toggle Pill
          _buildBandModeSegment(theme),
        ],
      ),
    );
  }

  Widget _buildOutputChip(AudioOutputProfile profile, IconData icon, String label, SoniqoTheme theme) {
    final isSelected = _eq.currentProfile == profile;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        _eq.setOutputProfile(profile);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? theme.accent.withValues(alpha: 0.16) : theme.surfaceRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? theme.accent : theme.border,
            width: isSelected ? 1.2 : 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: isSelected ? theme.accent : theme.textSecondary),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? theme.accent : theme.textSecondary,
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBandModeSegment(SoniqoTheme theme) {
    final is5 = _eq.bandMode == EqBandMode.five;
    return Container(
      height: 28,
      decoration: BoxDecoration(
        color: theme.surfaceRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildBandModePillItem('5-Band', is5, () {
            if (!is5) {
              HapticFeedback.selectionClick();
              _eq.setBandMode(EqBandMode.five);
            }
          }, theme),
          _buildBandModePillItem('10-Band', !is5, () {
            if (is5) {
              HapticFeedback.selectionClick();
              _eq.setBandMode(EqBandMode.ten);
            }
          }, theme),
        ],
      ),
    );
  }

  Widget _buildBandModePillItem(String label, bool isSelected, VoidCallback onTap, SoniqoTheme theme) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? theme.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? theme.onAccent : theme.textSecondary,
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  /// Bottom panel: drag handle + tab bar + instant tab content
  Widget _buildBottomPanel(
    BuildContext context,
    SoniqoTheme theme,
    List<EqPreset> presets,
    EqPreset activePreset,
    String activeThemeId,
    bool isPlaying,
    bool reduceEffects, {
    bool isLandscape = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: theme.surfaceRaised,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: theme.border, width: 1.0)),
        boxShadow: [
          BoxShadow(
            color: AppColors.pureBlack.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Drag Handle bar (only on portrait)
          if (!isLandscape)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragStart: (details) {
                _dragStartY = details.globalPosition.dy;
                _dragStartSnap = _panelSnap;
              },
              onVerticalDragUpdate: (details) {
                final delta = details.globalPosition.dy - _dragStartY;
                if (delta < -50 && _dragStartSnap != EqPanelSnap.full) {
                  setState(() => _panelSnap = EqPanelSnap.full);
                } else if (delta > 50 && _dragStartSnap != EqPanelSnap.peek) {
                  setState(() => _panelSnap = EqPanelSnap.peek);
                } else if (delta.abs() < 40 && _dragStartSnap != EqPanelSnap.half) {
                  setState(() => _panelSnap = EqPanelSnap.half);
                }
              },
              child: Container(
                height: 16,
                alignment: Alignment.center,
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.border.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),

          // Panel Tab Bar: PRESETS, TONE, SPACE, METERS
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: theme.border.withValues(alpha: 0.5), width: 0.8)),
            ),
            child: Row(
              children: [
                _buildPanelTab(0, 'Presets', Icons.tune_rounded, theme),
                _buildPanelTab(1, 'Tone', Icons.dialpad_rounded, theme),
                _buildPanelTab(2, 'Space', Icons.spatial_audio_rounded, theme),
                _buildPanelTab(3, 'Meters', Icons.graphic_eq_rounded, theme),
              ],
            ),
          ),

          // Active Tab Content (instant fade/switch, no horizontal slide)
          Expanded(
            child: IndexedStack(
              index: _selectedTabIndex,
              children: [
                _buildPresetsTab(context, theme, presets, activePreset),
                _buildToneTab(context, theme, activeThemeId),
                _buildSpaceTab(context, theme),
                _buildMetersTab(context, theme, activeThemeId, isPlaying, reduceEffects),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanelTab(int index, String label, IconData icon, SoniqoTheme theme) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() {
            _selectedTabIndex = index;
            if (_panelSnap == EqPanelSnap.peek) {
              _panelSnap = EqPanelSnap.half;
            }
          });
        },
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? theme.accent : Colors.transparent,
                width: 2.2,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: isSelected ? theme.accent : theme.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      color: isSelected ? theme.accent : theme.textSecondary,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // TAB 0: PRESETS TAB
  // =========================================================================

  Widget _buildPresetsTab(
    BuildContext context,
    SoniqoTheme theme,
    List<EqPreset> presets,
    EqPreset activePreset,
  ) {
    final favs = _eq.favoritePresetNames;
    final recents = _eq.recentPresetNames;

    final filtered = presets.where((p) {
      if (_selectedCategory == 'genre' && p.category != 'genre') return false;
      if (_selectedCategory == 'bass_treble' && p.category != 'bass_treble') return false;
      if (_selectedCategory == 'profile' && p.category != 'profile') return false;
      if (_selectedCategory == 'custom' && p.isBuiltIn) return false;
      if (_selectedCategory == 'starred' && !favs.contains(p.name)) return false;
      if (_searchQuery.isNotEmpty && !p.name.toLowerCase().contains(_searchQuery.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        // Category Chips + Search Row + Save Button
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 32,
                  child: TextField(
                    controller: _searchController,
                    style: TextStyle(color: theme.textPrimary, fontSize: 12),
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Search presets...',
                      hintStyle: TextStyle(color: theme.textDisabled, fontSize: 12),
                      prefixIcon: Icon(Icons.search_rounded, size: 16, color: theme.textSecondary),
                      prefixIconConstraints: const BoxConstraints(minWidth: 28),
                      filled: true,
                      fillColor: theme.surface,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.add_rounded, size: 14),
                label: const Text('Save Current', style: TextStyle(fontSize: 11)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.accent,
                  foregroundColor: theme.onAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  minimumSize: const Size(0, 32),
                ),
                onPressed: () => _showSavePresetDialog(context, theme),
              ),
            ],
          ),
        ),

        // Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Row(
            children: [
              _buildCategoryChip('All', 'all', theme),
              _buildCategoryChip('⭐ Starred', 'starred', theme),
              _buildCategoryChip('Genre', 'genre', theme),
              _buildCategoryChip('Bass & Treble', 'bass_treble', theme),
              _buildCategoryChip('Profiles', 'profile', theme),
              _buildCategoryChip('My Presets', 'custom', theme),
            ],
          ),
        ),

        // Recent Presets Quick Row
        if (recents.isNotEmpty && _searchQuery.isEmpty && _selectedCategory == 'all')
          Container(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
            child: Row(
              children: [
                Text('Recent: ', style: TextStyle(color: theme.textDisabled, fontSize: 10.5, fontWeight: FontWeight.w600)),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: recents.take(4).map((rName) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _eq.selectPreset(rName);
                            },
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: theme.surface,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: theme.border, width: 0.6),
                              ),
                              child: Text(rName, style: TextStyle(color: theme.textSecondary, fontSize: 10)),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Scrollable Presets List (min row height 56 dp, never clipped)
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text('No presets found.', style: TextStyle(color: theme.textDisabled, fontSize: 13)),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final p = filtered[i];
                    final isActive = p.name.toLowerCase() == activePreset.name.toLowerCase();
                    final isFav = favs.contains(p.name);

                    return Container(
                      height: 56,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      decoration: BoxDecoration(
                        color: isActive ? theme.accent.withValues(alpha: 0.12) : theme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isActive ? theme.accent : theme.border.withValues(alpha: 0.6),
                          width: isActive ? 1.2 : 0.8,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _eq.selectPreset(p.name);
                        },
                        onLongPress: !p.isBuiltIn ? () => _showCustomPresetOptions(context, p, theme) : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            children: [
                              // Mini Curve Thumbnail
                              SizedBox(
                                width: 38,
                                height: 26,
                                child: CustomPaint(
                                  painter: _MiniPresetThumbnailPainter(
                                    gains: p.gains,
                                    accentColor: isActive ? theme.accent : theme.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),

                              // Name + category
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: TextStyle(
                                        color: isActive ? theme.accent : theme.textPrimary,
                                        fontSize: 13,
                                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      p.description,
                                      style: TextStyle(color: theme.textSecondary, fontSize: 10.5),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),

                              // Active pill
                              if (isActive)
                                Container(
                                  margin: const EdgeInsets.only(right: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: theme.accent,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'ACTIVE',
                                    style: TextStyle(
                                      color: theme.onAccent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),

                              // Star Favorite Button
                              IconButton(
                                icon: Icon(
                                  isFav ? Icons.star_rounded : Icons.star_border_rounded,
                                  color: isFav ? AppColors.warning : theme.textDisabled,
                                  size: 18,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  _eq.toggleFavoritePreset(p.name);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String label, String key, SoniqoTheme theme) {
    final isSelected = _selectedCategory == key;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterChip(
        label: Text(label, style: TextStyle(fontSize: 11, color: isSelected ? theme.accent : theme.textSecondary)),
        selected: isSelected,
        backgroundColor: theme.surface,
        selectedColor: theme.accent.withValues(alpha: 0.18),
        side: BorderSide(color: isSelected ? theme.accent : theme.border, width: 0.8),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
        onSelected: (_) => setState(() => _selectedCategory = key),
      ),
    );
  }

  // =========================================================================
  // TAB 1: TONE TAB
  // =========================================================================

  Widget _buildToneTab(BuildContext context, SoniqoTheme theme, String activeThemeId) {
    final bassPercent = (_eq.bassBoost * 100).round();
    final preampVal = _eq.preampDb;
    final isHighLevel = _eq.bassBoost > 0.60 || _eq.preampDb > 6.0;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        children: [
          // Hearing Safety Warning Notice if boosting strongly
          if (isHighLevel)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.warning.withValues(alpha: 0.6), width: 0.8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.warning),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'High Bass Boost / Preamp can cause acoustic distortion or ear fatigue. Use responsibly.',
                      style: TextStyle(color: theme.textPrimary, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),

          // Dual Full-Size Rotary Knobs (>= 96 dp)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // 1. Bass Boost Knob
              Expanded(
                child: RotaryKnob(
                  label: 'Bass Boost',
                  value: _eq.bassBoost,
                  min: 0.0,
                  max: 1.0,
                  defaultValue: 0.0,
                  step: 0.05,
                  size: 100.0,
                  displayValue: '+$bassPercent%',
                  accentColor: theme.accent,
                  surfaceColor: theme.surface,
                  borderColor: theme.border,
                  isEnabled: _eq.isEnabled,
                  themeId: activeThemeId,
                  onChanged: (val) => _eq.setBassBoost(val),
                ),
              ),

              // 2. Loudness / Preamp Knob
              Expanded(
                child: RotaryKnob(
                  label: 'Loudness Preamp',
                  value: preampVal,
                  min: -12.0,
                  max: 12.0,
                  defaultValue: 0.0,
                  step: 0.5,
                  size: 100.0,
                  displayValue: '${preampVal >= 0 ? '+' : ''}${preampVal.toStringAsFixed(1)} dB',
                  accentColor: theme.accent,
                  surfaceColor: theme.surface,
                  borderColor: theme.border,
                  isEnabled: _eq.isEnabled,
                  themeId: activeThemeId,
                  onChanged: (val) => _eq.setPreampDb(val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Tactile reset button
          OutlinedButton.icon(
            icon: const Icon(Icons.restore_rounded, size: 14),
            label: const Text('Reset Tone to Default', style: TextStyle(fontSize: 11.5)),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.accent,
              side: BorderSide(color: theme.border, width: 0.8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: _eq.isEnabled
                ? () {
                    HapticFeedback.mediumImpact();
                    _eq.setBassBoost(0.0);
                    _eq.setPreampDb(0.0);
                  }
                : null,
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // TAB 2: SPACE TAB (3D Virtualizer & Reverb)
  // =========================================================================

  Widget _buildSpaceTab(BuildContext context, SoniqoTheme theme) {
    final isSpatial = _eq.spatialEnabled;
    final virtStrength = (_eq.virtualizerStrength * 100).round();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Spatial Master Switch
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '3D Soundstage & Spatializer',
                      style: TextStyle(color: theme.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Expands audio width and acoustic space',
                      style: TextStyle(color: theme.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                value: isSpatial,
                activeThumbColor: theme.accent,
                activeTrackColor: theme.accentDeep.withValues(alpha: 0.4),
                inactiveThumbColor: theme.textDisabled,
                inactiveTrackColor: theme.surfaceRaised,
                onChanged: (val) => _eq.setSpatialEnabled(val),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Headphone Notice
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: theme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: theme.border, width: 0.6),
            ),
            child: Row(
              children: [
                Icon(Icons.headphones_rounded, size: 15, color: theme.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Acoustic stereo widening works best with wired or Bluetooth headphones.',
                    style: TextStyle(color: theme.textSecondary, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Virtualizer Width Slider
          Text('Virtualizer Width (+$virtStrength%)', style: TextStyle(color: theme.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: theme.accent,
              inactiveTrackColor: theme.surface,
              thumbColor: theme.accent,
              trackHeight: 3.5,
            ),
            child: Slider(
              value: _eq.virtualizerStrength,
              min: 0.0,
              max: 1.0,
              onChanged: isSpatial ? (v) => _eq.setVirtualizerStrength(v) : null,
            ),
          ),
          const SizedBox(height: 10),

          // Reverb Preset Environment Chips
          Text('Acoustic Reverb Room', style: TextStyle(color: theme.textPrimary, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: EqualizerService.reverbPresets.map((r) {
              final isSelected = _eq.reverbPreset == r;
              return ChoiceChip(
                label: Text(r, style: TextStyle(fontSize: 11, color: isSelected ? theme.onAccent : theme.textSecondary)),
                selected: isSelected,
                selectedColor: theme.accent,
                backgroundColor: theme.surface,
                side: BorderSide(color: isSelected ? theme.accent : theme.border, width: 0.8),
                onSelected: isSpatial
                    ? (_) {
                        HapticFeedback.selectionClick();
                        _eq.setReverbPreset(r);
                      }
                    : null,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // TAB 3: METERS TAB (Stereo VU + Spectrum)
  // =========================================================================

  Widget _buildMetersTab(
    BuildContext context,
    SoniqoTheme theme,
    String activeThemeId,
    bool isPlaying,
    bool reduceEffects,
  ) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: Column(
        children: [
          DualVuMeter(
            isPlaying: isPlaying,
            reduceEffects: reduceEffects,
            accentColor: theme.accent,
            surfaceColor: theme.surface,
            borderColor: theme.border,
            themeId: activeThemeId,
          ),
          const SizedBox(height: 12),
          ThemedSpectrumMeter(
            isPlaying: isPlaying,
            reduceEffects: reduceEffects,
            accentColor: theme.accent,
            surfaceColor: theme.surface,
            borderColor: theme.border,
            themeId: activeThemeId,
          ),
        ],
      ),
    );
  }
}

/// Mini thumbnail painter for preset list rows
class _MiniPresetThumbnailPainter extends CustomPainter {
  final List<double> gains;
  final Color accentColor;

  _MiniPresetThumbnailPainter({required this.gains, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (gains.isEmpty) return;
    final path = Path();
    final stepX = size.width / (gains.length - 1);
    final zeroY = size.height / 2;

    for (int i = 0; i < gains.length; i++) {
      final x = i * stepX;
      final norm = (gains[i].clamp(-12.0, 12.0) / 12.0);
      final y = (zeroY - norm * (size.height * 0.4)).clamp(1.0, size.height - 1.0);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawLine(
      Offset(0, zeroY),
      Offset(size.width, zeroY),
      Paint()..color = accentColor.withValues(alpha: 0.25)..strokeWidth = 0.6,
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniPresetThumbnailPainter oldDelegate) => true;
}
