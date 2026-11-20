import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../services/equalizer_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/equalizer_curve_painter.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/themed_surface.dart';
import '../widgets/themed_icon.dart';

/// Single circle rule compliant square slider thumb shape
class _SquareSliderThumbShape extends SliderComponentShape {
  final double width;
  final double height;
  const _SquareSliderThumbShape({this.width = 6.0, this.height = 12.0});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => Size(width, height);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final rect = Rect.fromCenter(center: center, width: width, height: height);
    final paint = Paint()
      ..color = sliderTheme.thumbColor ?? Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawRect(rect, paint);
  }
}

/// Redesigned sleek, minimalist Equalizer conforming to SONIQO's gothic occult aesthetic.
/// Features a complete basic DSP suite (Bass Boost, Virtualizer, Preamp), in-bar animated
/// spectral tuning bars, comprehensive music genre presets, and zero-overflow layout.
class EqualizerView extends StatefulWidget {
  const EqualizerView({super.key});

  @override
  State<EqualizerView> createState() => _EqualizerViewState();
}

class _EqualizerViewState extends State<EqualizerView> {
  final EqualizerService _eq = EqualizerService.instance;
  bool _isLocked = false;
  String _selectedCategory = 'all';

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
    final nameCtrl = TextEditingController(text: 'My Custom EQ');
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
                _eq.saveCustomPreset(name);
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

  /// Portrait layout with separate cards for Equalizer Toggle and Presets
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
    final flexibleCanvasHeight = (totalHeight * 0.36).clamp(220.0, 280.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Compact Header (Back, Title, AudioFX Info, Lock)
        _buildCompactHeader(context, controller, theme),

        // 2. Separate Dedicated Card for Master Equalizer Toggle & Engine Controls
        _buildEqualizerToggleCard(theme),

        // 3. Master DSP Enhancements Suite (Bass Boost, Virtualizer, Preamp)
        _buildMasterDspRow(theme),

        // 4. Interactive In-Bar Animated Sound Canvas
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

        const SizedBox(height: 2),

        // 5. Separate Dedicated Card for Archived Frequency Presets
        Expanded(
          child: _buildComprehensivePresetsDeck(context, theme, presets, activePreset),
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
              // Left Column: Equalizer Toggle Card + DSP Faders + Sound Canvas
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 8, 8),
                  child: Column(
                    children: [
                      _buildEqualizerToggleCard(theme),
                      const SizedBox(height: 3),
                      _buildMasterDspRow(theme),
                      const SizedBox(height: 3),
                      Expanded(
                        child: InteractiveEqCurveView(
                          height: totalHeight - 160,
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

              // Right Column: Separate Presets Card
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 14, 8),
                  child: _buildComprehensivePresetsDeck(context, theme, presets, activePreset),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Compact header: Back + Title + AudioFX info + Lock toggle
  Widget _buildCompactHeader(BuildContext context, MusicPlayerController? controller, SoniqoTheme theme) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: theme.textPrimary, size: 20),
            tooltip: 'Back',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else if (controller != null) {
                controller.setNavIndex(0);
              }
            },
          ),
          const SizedBox(width: 2),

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
                        fontFamily: AppTypography.monoFont,
                        color: theme.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Tooltip(
                    message: 'AudioFX Session Info',
                    child: Icon(Icons.info_outline_rounded, size: 15, color: theme.textSecondary),
                  ),
                ],
              ),
            ),
          ),

          // Edit-Lock Toggle Button
          IconButton(
            icon: Icon(
              _isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
              size: 19,
              color: _isLocked ? theme.accent : theme.textSecondary,
            ),
            tooltip: _isLocked ? 'Locked (Tap to unlock)' : 'Unlocked (Tap to lock)',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              HapticFeedback.selectionClick();
              setState(() => _isLocked = !_isLocked);
            },
          ),
        ],
      ),
    );
  }

  /// Separate dedicated card container for Master Equalizer Toggle & Engine Controls
  Widget _buildEqualizerToggleCard(SoniqoTheme theme) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(
          color: _eq.isEnabled ? theme.accent.withAlpha(90) : theme.border,
          width: 0.8,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ThemedIcon(
                icon: SoniqoIcon.equalizer,
                size: 16,
                color: _eq.isEnabled ? theme.accent : theme.textDisabled,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      color: _eq.isEnabled ? theme.accent : theme.textDisabled,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _eq.isEnabled ? 'On' : 'Off',
                      style: TextStyle(
                        fontFamily: AppTypography.monoFont,
                        color: _eq.isEnabled ? theme.accent : theme.textDisabled,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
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
                      fontFamily: AppTypography.monoFont,
                      color: _eq.isAbComparing ? theme.accentDeep : theme.accent,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              // Reset Flat Button
              IconButton(
                icon: Icon(
                  Icons.restart_alt_rounded,
                  size: 18,
                  color: (_eq.isEnabled && !_isLocked) ? theme.accent : theme.textDisabled,
                ),
                tooltip: 'Reset Flat (0 dB)',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                onPressed: (_eq.isEnabled && !_isLocked)
                    ? () async {
                        await HapticFeedback.mediumImpact();
                        await _eq.resetToFlat();
                      }
                    : null,
              ),
              const SizedBox(width: 2),
              // Master Power Switch
              Transform.scale(
                scale: 0.78,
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
          const SizedBox(height: 5),
          Divider(color: theme.border.withAlpha(80), height: 1),
          const SizedBox(height: 4),
          // Output Profile Chips + 5/10-Band Mode Toggle
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runAlignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 5,
            runSpacing: 4,
            children: [
              _buildOutputChip(AudioOutputProfile.speaker, Icons.volume_up_rounded, 'Speaker', theme),
              _buildOutputChip(AudioOutputProfile.wired, Icons.headphones_rounded, 'Wired', theme),
              _buildOutputChip(AudioOutputProfile.bluetooth, Icons.bluetooth_rounded, 'BT', theme),
              _buildBandModeSegment(theme),
            ],
          ),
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
      borderRadius: BorderRadius.zero,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 3.0),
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
              size: 12,
              color: isSelected ? theme.onAccent : theme.textSecondary,
            ),
            const SizedBox(width: 2.5),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? theme.onAccent : theme.textSecondary,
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

  /// Master DSP suite row: Bass Boost, Virtualizer 3D Surround, Preamp Gain
  /// Streamlined into a single low-profile audiophile console strip with >=48dp touch targets
  Widget _buildMasterDspRow(SoniqoTheme theme) {
    final enabled = _eq.isEnabled && !_isLocked;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: theme.border, width: 0.8),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildDspFader(
              label: 'BASS',
              valueStr: '${(_eq.bassBoost * 100).round()}%',
              value: _eq.bassBoost,
              min: 0.0,
              max: 1.0,
              onChanged: enabled ? (v) => _eq.setBassBoost(v) : null,
              onDoubleTap: enabled
                  ? () async {
                      await HapticFeedback.mediumImpact();
                      await _eq.setBassBoost(0.0);
                    }
                  : null,
              theme: theme,
            ),
          ),
          Container(width: 0.8, height: 38, color: theme.border),
          Expanded(
            child: _buildDspFader(
              label: '3D FX',
              valueStr: '${(_eq.virtualizerStrength * 100).round()}%',
              value: _eq.virtualizerStrength,
              min: 0.0,
              max: 1.0,
              onChanged: enabled ? (v) => _eq.setVirtualizerStrength(v) : null,
              onDoubleTap: enabled
                  ? () async {
                      await HapticFeedback.mediumImpact();
                      await _eq.setVirtualizerStrength(0.0);
                    }
                  : null,
              theme: theme,
            ),
          ),
          Container(width: 0.8, height: 38, color: theme.border),
          Expanded(
            child: _buildDspFader(
              label: 'PREAMP',
              valueStr: '${_eq.preampDb > 0 ? '+' : ''}${_eq.preampDb.toStringAsFixed(1)} dB',
              value: _eq.preampDb,
              min: -12.0,
              max: 12.0,
              onChanged: enabled ? (v) => _eq.setPreampDb(v) : null,
              onDoubleTap: enabled
                  ? () async {
                      await HapticFeedback.mediumImpact();
                      await _eq.setPreampDb(0.0);
                    }
                  : null,
              theme: theme,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDspFader({
    required String label,
    required String valueStr,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double>? onChanged,
    VoidCallback? onDoubleTap,
    required SoniqoTheme theme,
  }) {
    return InkWell(
      onDoubleTap: onDoubleTap,
      borderRadius: BorderRadius.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.monoFont,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: theme.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  valueStr,
                  style: TextStyle(
                    fontFamily: AppTypography.monoFont,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: theme.accent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 32,
              child: SliderTheme(
                data: SliderThemeData(
                  trackHeight: 3.0,
                  thumbShape: const _SquareSliderThumbShape(width: 8.0, height: 18.0),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
                  activeTrackColor: theme.accent,
                  inactiveTrackColor: theme.border.withAlpha(90),
                  thumbColor: theme.textPrimary,
                ),
                child: Slider(
                  value: value.clamp(min, max),
                  min: min,
                  max: max,
                  onChanged: onChanged,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Separate dedicated card container for archived frequency presets & custom profiles
  Widget _buildComprehensivePresetsDeck(
    BuildContext context,
    SoniqoTheme theme,
    List<EqPreset> allPresets,
    EqPreset activePreset,
  ) {
    // Filter presets according to selected category
    final displayedPresets = allPresets.where((p) {
      if (_selectedCategory == 'all') return true;
      if (_selectedCategory == 'custom') return !p.isBuiltIn;
      return p.category == _selectedCategory;
    }).toList();

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 2, 14, 4),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: theme.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Presets Card Header
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Presets',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.monoFont,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: theme.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: theme.accent.withAlpha(20),
                          border: Border.all(color: theme.accent.withAlpha(60), width: 0.6),
                        ),
                        child: Text(
                          activePreset.name.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.monoFont,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                            color: theme.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: () => _showSavePresetDialog(context, theme),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: theme.surfaceRaised,
                      border: Border.all(color: theme.border, width: 0.8),
                    ),
                    child: Text(
                      '+ Save Current',
                      style: TextStyle(
                        fontFamily: AppTypography.monoFont,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: theme.accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Category filter chips strip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildCategoryChip('all', 'ALL', theme),
                  const SizedBox(width: 4),
                  _buildCategoryChip('genre', 'GENRE', theme),
                  const SizedBox(width: 4),
                  _buildCategoryChip('bassTreble', 'BASS & TREBLE', theme),
                  const SizedBox(width: 4),
                  _buildCategoryChip('vocal', 'VOCAL', theme),
                  const SizedBox(width: 4),
                  _buildCategoryChip('profile', 'PROFILES', theme),
                  const SizedBox(width: 4),
                  _buildCategoryChip('custom', 'MY PRESETS', theme),
                ],
              ),
            ),
          ),

          const SizedBox(height: 2),
          Divider(color: theme.border.withAlpha(80), height: 1),

          // Scrollable list of sleek preset items inside the Presets Card
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
              itemCount: displayedPresets.length,
              itemBuilder: (ctx, i) {
                final preset = displayedPresets[i];
                final isActive = preset.name.toLowerCase() == activePreset.name.toLowerCase();

                return Container(
                  margin: const EdgeInsets.only(bottom: 3),
                  decoration: BoxDecoration(
                    color: isActive ? theme.accent.withAlpha(25) : theme.surfaceRaised,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(
                      color: isActive ? theme.accent : theme.border.withAlpha(100),
                      width: isActive ? 1.0 : 0.6,
                    ),
                  ),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _eq.selectPreset(preset.name);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      child: Row(
                        children: [
                          Text(
                            '•',
                            style: TextStyle(
                              color: isActive ? theme.accent : theme.textDisabled,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              preset.name,
                              style: TextStyle(
                                fontFamily: AppTypography.monoFont,
                                color: isActive ? theme.accent : theme.textPrimary,
                                fontSize: 11.5,
                                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                                letterSpacing: 0.5,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!preset.isBuiltIn)
                            IconButton(
                              icon: Icon(Icons.delete_outline_rounded, size: 15, color: theme.textSecondary),
                              tooltip: 'Delete custom preset',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                              onPressed: () => _eq.deleteCustomPreset(preset.id),
                            ),
                          if (isActive)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: theme.accent,
                                borderRadius: BorderRadius.zero,
                              ),
                              child: Text(
                                'ENGAGED',
                                style: TextStyle(
                                  fontFamily: AppTypography.monoFont,
                                  color: theme.onAccent,
                                  fontSize: 8.0,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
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
      ),
    );
  }

  Widget _buildCategoryChip(String id, String label, SoniqoTheme theme) {
    final isSelected = _selectedCategory == id;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedCategory = id);
      },
      borderRadius: BorderRadius.zero,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected ? theme.accent : theme.surface,
          borderRadius: BorderRadius.zero,
          border: Border.all(
            color: isSelected ? theme.accent : theme.border,
            width: 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTypography.monoFont,
            fontSize: 9.0,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: 0.5,
            color: isSelected ? theme.onAccent : theme.textSecondary,
          ),
        ),
      ),
    );
  }
}
