import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../services/equalizer_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/equalizer_curve_painter.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/haunted_wave_flora.dart';
import '../widgets/themed_surface.dart';
import '../widgets/themed_icon.dart';

/// Redesigned sleek, minimalist Equalizer conforming to SONIQO's gothic occult aesthetic.
/// Eliminates bulky nested tabs (Tone, Space, Meters), curates presets to an essential high-impact set,
/// and features the Haunted Spectral Wave Flora animation.
class EqualizerView extends StatefulWidget {
  const EqualizerView({super.key});

  @override
  State<EqualizerView> createState() => _EqualizerViewState();
}

class _EqualizerViewState extends State<EqualizerView> {
  final EqualizerService _eq = EqualizerService.instance;
  bool _isLocked = false;

  // Curated core preset IDs to prevent UI bloat
  static const _corePresetIds = [
    'flat',
    'bass_boost',
    'rock',
    'vocal_clarity',
    'acoustic',
    'electronic',
    'deep_bass',
  ];

  void _showInfoSheet(BuildContext context, SoniqoTheme theme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: theme.surfaceRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.zero),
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
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    ThemedIcon(icon: SoniqoIcon.equalizer, size: 20, color: theme.accent),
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
                  'SONIQO features full hardware AudioFX acceleration on Android with smooth offline DSP fallback.',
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
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: Text('Save Custom Preset', style: TextStyle(color: theme.textPrimary, fontSize: 16)),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          style: TextStyle(color: theme.textPrimary),
          decoration: InputDecoration(
            hintText: 'Preset name',
            hintStyle: TextStyle(color: theme.textDisabled),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.border)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: theme.accent)),
          ),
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
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
            ),
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isNotEmpty) {
                _eq.saveCurrentAsCustomPreset(name);
                Navigator.pop(ctx);
              }
            },
            child: const Text('Save'),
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

  /// Portrait layout with strict fixed-budget proportions and streamlined preset visualizer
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
    final flexibleCanvasHeight = (totalHeight * 0.38).clamp(200.0, 300.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Compact Header
        _buildCompactHeader(context, controller, theme),

        // 2. Compact Control Row (Speaker/Wired/BT + 5/10 Band)
        _buildCompactControlRow(theme),

        // 3. Interactive Sound Canvas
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
            onPresetChipTap: () {},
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

        const SizedBox(height: 6),

        // 4. Haunted Spectral Wave Flora Visualizer
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: HauntedWaveFloraVisualizer(
            height: 90.0,
            isPlaying: isPlaying,
            primaryColor: theme.textPrimary,
            accentColor: theme.accent,
            surfaceColor: theme.surface,
            bands: activeBands,
          ),
        ),

        const SizedBox(height: 8),

        // 5. Curated Presets Deck
        Expanded(
          child: _buildCuratedPresetsDeck(context, theme, presets, activePreset),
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
                          onPresetChipTap: () {},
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

              // Right Column: Haunted Wave Flora + Curated Presets Deck
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 14, 12),
                  child: Column(
                    children: [
                      HauntedWaveFloraVisualizer(
                        height: 84.0,
                        isPlaying: isPlaying,
                        primaryColor: theme.textPrimary,
                        accentColor: theme.accent,
                        surfaceColor: theme.surface,
                        bands: activeBands,
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: _buildCuratedPresetsDeck(context, theme, presets, activePreset),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Compact header: Back + Occult Title + AudioFX info + lock + reset + A/B + power
  Widget _buildCompactHeader(BuildContext context, MusicPlayerController? controller, SoniqoTheme theme) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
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
                      '⸸ EQUALIZER ⸸',
                      style: TextStyle(
                        fontFamily: AppTypography.monoFont,
                        color: theme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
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
              setState(() => _isLocked = !_isLocked);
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
            borderRadius: BorderRadius.zero,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              decoration: BoxDecoration(
                color: _eq.isAbComparing ? theme.accentDeep.withAlpha(80) : theme.surfaceRaised,
                borderRadius: BorderRadius.zero,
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

          // Master Power Switch
          Transform.scale(
            scale: 0.80,
            child: Switch.adaptive(
              value: _eq.isEnabled,
              activeThumbColor: theme.accent,
              activeTrackColor: theme.accentDeep.withAlpha(120),
              inactiveThumbColor: theme.textDisabled,
              inactiveTrackColor: theme.surfaceRaised,
              onChanged: (val) => _eq.setEnabled(val),
            ),
          ),
        ],
      ),
    );
  }

  /// Compact control row: Output profile chips + 5/10-Band sliding toggle
  Widget _buildCompactControlRow(SoniqoTheme theme) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 360;
          return Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    _buildOutputChip(AudioOutputProfile.speaker, Icons.volume_up_rounded, 'Speaker', theme),
                    const SizedBox(width: 4),
                    _buildOutputChip(AudioOutputProfile.wired, Icons.headphones_rounded, 'Wired', theme),
                    const SizedBox(width: 4),
                    _buildOutputChip(AudioOutputProfile.bluetooth, Icons.bluetooth_rounded, isNarrow ? 'BT' : 'Bluetooth', theme),
                  ],
                ),
              ),
              _buildBandModeSegment(theme),
            ],
          );
        },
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
      borderRadius: BorderRadius.zero,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? theme.accent : theme.surface,
          borderRadius: BorderRadius.zero,
          border: Border.all(
            color: isSelected ? theme.accent : theme.border,
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: isSelected ? theme.onAccent : theme.textSecondary,
            ),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? theme.onAccent : theme.textSecondary,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBandModeSegment(SoniqoTheme theme) {
    final isFive = _eq.bandMode == EqBandMode.five;
    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: theme.border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildBandModePillItem(
            '5-Band',
            isFive,
            () {
              if (!isFive) {
                HapticFeedback.selectionClick();
                _eq.setBandMode(EqBandMode.five);
              }
            },
            theme,
          ),
          _buildBandModePillItem(
            '10-Band',
            !isFive,
            () {
              if (isFive) {
                HapticFeedback.selectionClick();
                _eq.setBandMode(EqBandMode.ten);
              }
            },
            theme,
          ),
        ],
      ),
    );
  }

  Widget _buildBandModePillItem(String label, bool isSelected, VoidCallback onTap, SoniqoTheme theme) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        color: isSelected ? theme.accent : Colors.transparent,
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

  /// Curated presets deck: 7 core iconic presets + user custom presets
  Widget _buildCuratedPresetsDeck(
    BuildContext context,
    SoniqoTheme theme,
    List<EqPreset> allPresets,
    EqPreset activePreset,
  ) {
    // Filter to core curated presets + any custom presets saved by user
    final curatedPresets = allPresets.where((p) {
      if (!p.isBuiltIn) return true; // Always include custom
      return _corePresetIds.contains(p.id);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Presets header bar with Save Custom action
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '⟨ ⸸ ARCHIVED FREQUENCIES ⸸ ⟩',
                style: TextStyle(
                  fontFamily: AppTypography.monoFont,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: theme.textSecondary,
                ),
              ),
              InkWell(
                onTap: () => _showSavePresetDialog(context, theme),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.surface,
                    border: Border.all(color: theme.border, width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '+ SAVE CUSTOM',
                        style: TextStyle(
                          fontFamily: AppTypography.monoFont,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: theme.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Scrollable curated list of sleek preset items
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            itemCount: curatedPresets.length,
            itemBuilder: (ctx, i) {
              final preset = curatedPresets[i];
              final isActive = preset.name.toLowerCase() == activePreset.name.toLowerCase();

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: isActive ? theme.accent.withAlpha(25) : theme.surface,
                  borderRadius: BorderRadius.zero,
                  border: Border.all(
                    color: isActive ? theme.accent : theme.border.withAlpha(120),
                    width: isActive ? 1.2 : 0.8,
                  ),
                ),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _eq.selectPreset(preset.name);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Text(
                          '⸸',
                          style: TextStyle(
                            color: isActive ? theme.accent : theme.textDisabled,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                preset.name,
                                style: TextStyle(
                                  fontFamily: AppTypography.monoFont,
                                  color: isActive ? theme.accent : theme.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              if (preset.description.isNotEmpty) ...[
                                const SizedBox(height: 1),
                                Text(
                                  preset.description,
                                  style: TextStyle(
                                    color: theme.textSecondary,
                                    fontSize: 10.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.accent,
                              borderRadius: BorderRadius.zero,
                            ),
                            child: Text(
                              'ENGAGED',
                              style: TextStyle(
                                fontFamily: AppTypography.monoFont,
                                color: theme.onAccent,
                                fontSize: 9.0,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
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
}
