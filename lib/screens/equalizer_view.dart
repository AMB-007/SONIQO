import '../widgets/themed_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../services/equalizer_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/equalizer_curve_painter.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/rotary_knob.dart';
import '../widgets/vu_meter.dart';

/// Production Equalizer View conforming to the SONIQO Obsidian Hi-Fi Design System.
/// Features a 5/10-band sliding toggle, interactive draggable glowing curve,
/// zero-scroll adaptive vertical sliders, dual rotary knobs, stereo VU needle meters,
/// A/B compare bypass toggle, and per-output audio profiles.
class EqualizerView extends StatefulWidget {
  const EqualizerView({super.key});

  @override
  State<EqualizerView> createState() => _EqualizerViewState();
}

class _EqualizerViewState extends State<EqualizerView>
    with SingleTickerProviderStateMixin {
  final EqualizerService _eq = EqualizerService.instance;
  late final TabController _tabController;
  bool _isLocked = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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

        return ThemedBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
          appBar: PremiumAppBar(
            title: 'Equalizer',
            subtitle: _eq.isHardwareAttached
                ? 'Hardware AudioFX (Session #${_eq.activeSessionId})'
                : 'Offline DSP Engine',
            actions: [
              // Lock / Unlock Button
              IconButton(
                icon: Icon(
                  _isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                  size: 20,
                  color: _isLocked ? theme.accent : theme.textSecondary,
                ),
                tooltip: _isLocked
                    ? 'Locked (Tap to unlock editing)'
                    : 'Unlocked (Tap to lock sliders)',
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
                  size: 20,
                  color: (_eq.isEnabled && !_isLocked)
                      ? theme.accent
                      : theme.textDisabled,
                ),
                tooltip: 'Reset all bands flat (0 dB)',
                onPressed: (_eq.isEnabled && !_isLocked)
                    ? () async {
                        HapticFeedback.mediumImpact();
                        await _eq.resetToFlat();
                      }
                    : null,
              ),

              // A/B Compare Button
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: _eq.isAbComparing
                        ? theme.accentDeep.withValues(alpha: 0.25)
                        : theme.surfaceRaised,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _eq.isAbComparing ? theme.accentDeep : theme.border,
                      width: 1,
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
                tooltip: _eq.isAbComparing
                    ? 'Comparing: Flat (Tap to restore EQ curve)'
                    : 'A/B Compare (Tap to bypass curve to Flat)',
                onPressed: _eq.isEnabled ? () => _eq.toggleAbCompare() : null,
              ),

              // Master Power Switch
              Switch.adaptive(
                value: _eq.isEnabled,
                activeThumbColor: theme.accent,
                activeTrackColor: theme.accentDeep.withValues(alpha: 0.4),
                inactiveThumbColor: theme.textDisabled,
                inactiveTrackColor: theme.surfaceRaised,
                onChanged: (val) {
                  _eq.setEnabled(val);
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxHeight < 680;
                final curveHeight = isCompact ? 100.0 : 130.0;
                final slidersHeight = isCompact ? 135.0 : 165.0;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Upper Deck (Sound Canvas): Non-scrolling for zero slider drag conflicts!
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 1. Output Profile Selector & Status Row
                          _buildOutputProfileRow(theme),
                          const SizedBox(height: 6),

                          // 2. 5/10-Band Sliding Pill Toggle
                          _buildBandModePill(theme),
                          const SizedBox(height: 6),

                          // 2. Interactive Draggable Glowing Response Curve with 10 Horizons
                          InteractiveEqCurveView(
                            height: curveHeight,
                            bands: activeBands,
                            isEnabled: _eq.isEnabled,
                            accentColor: theme.accent,
                            surfaceColor: theme.surface,
                            borderColor: theme.border,
                            isPlaying: isPlaying,
                            reduceEffects: reduceEffects,
                            themeId: ThemeManager.instance.activePack.id,
                            isLocked: _isLocked,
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
                          const SizedBox(height: 6),

                          // 3. Zero-Scroll Adaptive Graphic Equalizer Sliders
                          _buildGraphicSlidersCard(activeBands, theme, slidersHeight),
                        ],
                      ),
                    ),

                    // Lower Deck: Swipeable TabBar & TabBarView
                    TabBar(
                      controller: _tabController,
                      indicatorColor: theme.accent,
                      labelColor: theme.accent,
                      unselectedLabelColor: theme.textSecondary,
                      indicatorWeight: 2.0,
                      labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                      tabs: const [
                        Tab(text: 'Space'),
                        Tab(text: 'Tone'),
                        Tab(text: 'Presets'),
                        Tab(text: 'Meters'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          // Tab 0: Space (3D Soundstage & Reverb)
                          SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: _buildSpatialCard(theme),
                          ),
                          // Tab 1: Tone (Rotary Knobs)
                          SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: _buildRotaryKnobsCard(theme),
                          ),
                          // Tab 2: Presets (Acoustic Presets)
                          SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: _buildPresetsSection(presets, activePreset, theme),
                          ),
                          // Tab 3: Meters (VU needle meter)
                          SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: DualVuMeter(
                              isPlaying: isPlaying,
                              reduceEffects: reduceEffects,
                              accentColor: theme.accent,
                              surfaceColor: theme.surface,
                              borderColor: theme.border,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      },
    );
  }

  /// Output Profile Selector row (Speaker / Wired / Bluetooth)
  Widget _buildOutputProfileRow(SoniqoTheme theme) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        PremiumStatusBadge(
          isActive: _eq.isEnabled && _eq.isHardwareAttached,
          label: _eq.isEnabled
              ? (_eq.isHardwareAttached ? 'Hardware Active' : 'DSP Active')
              : 'Bypassed',
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildProfileIconBtn(AudioOutputProfile.speaker, Icons.speaker_rounded, 'Speaker', theme),
            const SizedBox(width: 4),
            _buildProfileIconBtn(AudioOutputProfile.wired, Icons.headphones_rounded, 'Wired', theme),
            const SizedBox(width: 4),
            _buildProfileIconBtn(AudioOutputProfile.bluetooth, Icons.bluetooth_audio_rounded, 'Bluetooth', theme),
          ],
        ),
      ],
    );
  }

  Widget _buildProfileIconBtn(
    AudioOutputProfile profile,
    IconData icon,
    String tooltip,
    SoniqoTheme theme,
  ) {
    final isSelected = _eq.currentProfile == profile;
    return Tooltip(
      message: 'Profile: $tooltip',
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          _eq.setOutputProfile(profile);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: isSelected ? theme.accent.withValues(alpha: 0.16) : theme.surfaceRaised,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? theme.accent : theme.border,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? theme.accent : theme.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                tooltip,
                style: TextStyle(
                  color: isSelected ? theme.accent : theme.textSecondary,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sliding Segmented Pill Toggle for 5-Band vs 10-Band
  Widget _buildBandModePill(SoniqoTheme theme) {
    final is5Band = _eq.bandMode == EqBandMode.five;

    return Center(
      child: Container(
        height: 38,
        width: 220,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.border, width: 0.8),
        ),
        child: Stack(
          children: [
            // Sliding animated pill background
            AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: is5Band ? Alignment.centerLeft : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1.0,
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            // Clickable segments
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _eq.setBandMode(EqBandMode.five);
                    },
                    child: Center(
                      child: Text(
                        '5-Band',
                        style: TextStyle(
                          color: is5Band ? theme.onAccent : theme.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _eq.setBandMode(EqBandMode.ten);
                    },
                    child: Center(
                      child: Text(
                        '10-Band',
                        style: TextStyle(
                          color: !is5Band ? theme.onAccent : theme.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Adaptive Graphic Sliders fitting all bands on screen simultaneously without horizontal scrolling
  Widget _buildGraphicSlidersCard(List<EqBand> bands, SoniqoTheme theme, [double height = 165.0]) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '+15 dB',
                style: TextStyle(
                  color: theme.textDisabled,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Expanded(
                child: Text(
                  _eq.isEnabled
                      ? 'Gain Spectrum (${bands.length} Bands)'
                      : 'Equalizer Bypassed',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _eq.isEnabled ? theme.accent : theme.textDisabled,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),

              Text(
                '-15 dB',
                style: TextStyle(
                  color: theme.textDisabled,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // All bands laid out in a single zero-scroll Row
          SizedBox(
            height: height,
            child: Stack(
              children: [
                // Zero-gain horizontal guideline
                Positioned(
                  top: height / 2,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 1,
                    color: theme.border.withValues(alpha: 0.6),
                  ),
                ),
                Row(
                  children: bands.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final band = entry.value;
                    return Expanded(
                      child: _buildAdaptiveBandColumn(idx, band, theme),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdaptiveBandColumn(int displayIndex, EqBand band, SoniqoTheme theme) {
    final isEnabled = _eq.isEnabled;
    final is5Band = _eq.bandMode == EqBandMode.five;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () {
        if (!_isLocked && isEnabled) {
          HapticFeedback.selectionClick();
          if (is5Band) {
            _eq.setFiveBandGain(displayIndex, 0.0);
          } else {
            _eq.setBandGain(displayIndex, 0.0);
          }
        }
      },
      child: Column(
      children: [
        // dB readout
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1.5),
          decoration: BoxDecoration(
            color: isEnabled && band.gainDb != 0
                ? theme.accent.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            '${band.gainDb > 0 ? '+' : ''}${band.gainDb.toStringAsFixed(0)}',
            style: TextStyle(
              color: isEnabled
                  ? (band.gainDb != 0 ? theme.accent : theme.textSecondary)
                  : theme.textDisabled,
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 2),

        // Vertical Slider
        Expanded(
          child: RotatedBox(
            quarterTurns: 3,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: isEnabled ? theme.accent : theme.textDisabled,
                inactiveTrackColor: theme.surfaceRaised,
                trackHeight: is5Band ? 3.5 : 2.5,
                thumbColor: isEnabled ? theme.accent : theme.textDisabled,
                thumbShape: RoundSliderThumbShape(enabledThumbRadius: is5Band ? 6.0 : 4.5),
                overlayColor: theme.accent.withValues(alpha: 0.15),
                overlayShape: RoundSliderOverlayShape(overlayRadius: is5Band ? 12 : 9),
              ),
              child: Slider(
                value: band.gainDb.clamp(-15.0, 15.0),
                min: -15.0,
                max: 15.0,
                onChanged: (isEnabled && !_isLocked)
                    ? (val) {
                        if (is5Band) {
                          _eq.setFiveBandGain(displayIndex, val);
                        } else {
                          _eq.setBandGain(displayIndex, val);
                        }
                      }
                    : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 2),

        // Frequency Label
        Text(
          _formatCompactFreq(band.centerFreqHz),
          style: TextStyle(
            color: theme.textSecondary,
            fontSize: is5Band ? 10 : 8.5,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
  }

  String _formatCompactFreq(int hz) {
    if (hz >= 1000) {
      final k = hz / 1000;
      return k == k.roundToDouble() ? '${k.toInt()}k' : '${k.toStringAsFixed(1)}k';
    }
    return '$hz';
  }

  /// Rotary Knobs Section for Bass Boost and Loudness / Preamp
  Widget _buildRotaryKnobsCard(SoniqoTheme theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border, width: 0.8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          RotaryKnob(
            label: 'Bass Boost',
            value: _eq.bassBoost,
            min: 0.0,
            max: 1.0,
            displayValue: '${(_eq.bassBoost * 100).round()}%',
            onChanged: _eq.isEnabled ? _eq.setBassBoost : (_) {},
            accentColor: theme.accent,
            surfaceColor: theme.surfaceRaised,
            borderColor: theme.border,
            isEnabled: _eq.isEnabled,
            size: 78,
          ),
          RotaryKnob(
            label: 'Loudness / Preamp',
            value: _eq.preampDb,
            min: -12.0,
            max: 12.0,
            displayValue: '${_eq.preampDb > 0 ? '+' : ''}${_eq.preampDb.toStringAsFixed(1)} dB',
            onChanged: _eq.isEnabled ? _eq.setPreampDb : (_) {},
            accentColor: theme.accent,
            surfaceColor: theme.surfaceRaised,
            borderColor: theme.border,
            isEnabled: _eq.isEnabled,
            size: 78,
          ),
        ],
      ),
    );
  }

  /// Presets Selection Carousel
  Widget _buildPresetsSection(List<EqPreset> presets, EqPreset activePreset, SoniqoTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 3,
                      height: 15,
                      decoration: BoxDecoration(
                        color: theme.accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Acoustic Profile',
                        style: TextStyle(
                          fontFamily: theme.headingFont,
                          color: theme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                if (!activePreset.isBuiltIn && activePreset.name != 'Custom')
                  IconButton(
                    icon: Icon(Icons.delete_outline_rounded, color: theme.accentDeep, size: 20),
                    tooltip: 'Delete custom preset',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    onPressed: () => _showDeletePresetDialog(context, activePreset),
                  ),
                IconButton(
                  icon: Icon(Icons.bookmark_add_rounded, color: theme.accent, size: 20),
                  tooltip: 'Save custom preset',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                  onPressed: _eq.isEnabled ? () => _showSavePresetDialog(context) : null,
                ),
                TextButton(
                  onPressed: _eq.isEnabled ? () => _eq.reset() : null,
                  child: Text(
                    'Reset',
                    style: TextStyle(
                      color: _eq.isEnabled ? theme.accent : theme.textDisabled,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: presets.length,
            separatorBuilder: (ctx, i) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final p = presets[idx];
              final isSelected = p.name.toLowerCase() == activePreset.name.toLowerCase();
              return PremiumChip(
                label: p.name,
                isSelected: isSelected,
                onTap: () {
                  if (_eq.isEnabled) {
                    HapticFeedback.selectionClick();
                    _eq.applyPreset(p);
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }

  /// 3D Virtual Soundstage & Reverb Section
  Widget _buildSpatialCard(SoniqoTheme theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.spatial_audio_rounded, size: 18, color: theme.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '3D Soundstage & Reverb',
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _eq.spatialEnabled,
                activeThumbColor: theme.accent,
                activeTrackColor: theme.accentDeep.withValues(alpha: 0.4),
                inactiveThumbColor: theme.textDisabled,
                inactiveTrackColor: theme.surfaceRaised,
                onChanged: _eq.isEnabled
                    ? (val) => _eq.setSpatialEnabled(val)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!_eq.isNativeSupported) ...[
            Text(
              'Spatial virtualization and DSP reverb require physical Android audio hardware with AudioEffect support. Software fallback is engaged.',
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Virtualizer 3D Width',
                  style: TextStyle(color: theme.textSecondary, fontSize: 12),
                ),
                Text(
                  '${(_eq.virtualizerStrength * 100).round()}%',
                  style: TextStyle(
                    color: theme.accent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: theme.accent,
                inactiveTrackColor: theme.surfaceRaised,
                trackHeight: 3.0,
                thumbColor: theme.accent,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: _eq.virtualizerStrength,
                onChanged: (_eq.isEnabled && _eq.spatialEnabled)
                    ? (val) => _eq.setVirtualizerStrength(val)
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Environmental Reverb Room Preset',
              style: TextStyle(color: theme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: EqualizerService.reverbPresets.map((preset) {
                final isSel = _eq.reverbPreset == preset;
                return ChoiceChip(
                  label: Text(
                    preset,
                    style: TextStyle(
                      color: isSel ? theme.onAccent : theme.textPrimary,
                      fontSize: 11.5,
                      fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  selected: isSel,
                  selectedColor: theme.accent,
                  backgroundColor: theme.surfaceRaised,
                  onSelected: (_eq.isEnabled && _eq.spatialEnabled)
                      ? (_) => _eq.setReverbPreset(preset)
                      : null,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  void _showSavePresetDialog(BuildContext context) {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: ThemeManager.instance.activeWorld.surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: ThemeManager.instance.activeWorld.border, width: 1),
          ),
          title: Text(
            'Save Acoustic Preset',
            style: TextStyle(color: ThemeManager.instance.activeWorld.textPrimary, fontWeight: FontWeight.w700),
          ),
          content: TextField(
            controller: textController,
            autofocus: true,
            style: TextStyle(color: ThemeManager.instance.activeWorld.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Preset Name (e.g. Warm Vinyl, Studio Bass)',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel', style: TextStyle(color: ThemeManager.instance.activeWorld.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: ThemeManager.instance.activeWorld.accent,
                foregroundColor: ThemeManager.instance.activeWorld.onAccent,
              ),
              onPressed: () {
                final name = textController.text.trim();
                if (name.isNotEmpty) {
                  _eq.saveCustomPreset(name);
                  Navigator.of(ctx).pop();
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _showDeletePresetDialog(BuildContext context, EqPreset preset) {
    showDialog(
      context: context,
      builder: (ctx) {
        return PremiumConfirmationDialog(
          title: 'Delete Preset',
          message: 'Delete custom preset "${preset.name}"?',
          confirmText: 'Delete',
          isDestructive: true,
          onConfirm: () {
            _eq.deleteCustomPreset(preset.id);
          },
        );
      },
    );
  }
}
