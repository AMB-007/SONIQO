import 'package:flutter/material.dart';
import '../services/equalizer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_components.dart';

/// Screen providing a genuine hardware / DSP equalizer for Android audio output.
/// Fully redesigned in monochrome obsidian & silver with zero gold accents.
class EqualizerView extends StatefulWidget {
  const EqualizerView({super.key});

  @override
  State<EqualizerView> createState() => _EqualizerViewState();
}

class _EqualizerViewState extends State<EqualizerView> {
  final EqualizerService _eq = EqualizerService.instance;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _eq,
      builder: (context, _) {
        final bands = _eq.bands;
        final presets = _eq.presets;
        final activePreset = _eq.currentPreset;

        return Scaffold(
          backgroundColor: AppColors.primaryBackground,
          appBar: PremiumAppBar(
            title: 'Equalizer',
            subtitle: _eq.isHardwareAttached
                ? 'Native Android AudioFX (Session #${_eq.activeSessionId})'
                : 'Offline DSP Engine',
            actions: [
              // EQ Master Switch
              Switch.adaptive(
                value: _eq.isEnabled,
                activeThumbColor: AppColors.accent,
                activeTrackColor: AppColors.accentContainer,
                inactiveThumbColor: AppColors.mutedText,
                inactiveTrackColor: AppColors.secondarySurface,
                onChanged: (val) {
                  _eq.setEnabled(val);
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Status & Acoustic Profile Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    PremiumStatusBadge(
                      isActive: _eq.isEnabled && _eq.isHardwareAttached,
                      label: _eq.isEnabled
                          ? (_eq.isHardwareAttached ? 'Hardware Active' : 'DSP Active')
                          : 'Bypassed',
                    ),
                    Row(
                      children: [
                        if (!_eq.currentPreset.isBuiltIn && _eq.currentPreset.name != 'Custom')
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 20),
                            tooltip: 'Delete custom preset',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                            onPressed: () => _showDeletePresetDialog(context, activePreset),
                          ),
                        IconButton(
                          icon: const Icon(Icons.bookmark_add_rounded, color: AppColors.silver, size: 20),
                          tooltip: 'Save custom preset',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                          onPressed: _eq.isEnabled ? () => _showSavePresetDialog(context) : null,
                        ),
                        TextButton(
                          onPressed: _eq.isEnabled ? () => _eq.reset() : null,
                          child: Text(
                            'Reset',
                            style: TextStyle(
                              color: _eq.isEnabled ? AppColors.silver : AppColors.mutedText,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 2. Preset Selection Chips Carousel
                const PremiumSectionHeader(title: 'Acoustic Profile'),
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
                            _eq.applyPreset(p);
                          }
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),

                // 3. Graphic Equalizer Sliders Area
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppColors.elevatedSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '+15 dB',
                            style: TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            _eq.isEnabled ? 'Gain Spectrum (${bands.length} Bands)' : 'Equalizer Bypassed',
                            style: TextStyle(
                              color: _eq.isEnabled ? AppColors.silver : AppColors.mutedText,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text(
                            '-15 dB',
                            style: TextStyle(
                              color: AppColors.mutedText,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Sliders with zero-dB line
                      SizedBox(
                        height: 230,
                        child: Stack(
                          children: [
                            // Subtle zero-gain horizontal hairline
                            Positioned(
                              top: 115,
                              left: 0,
                              right: 0,
                              child: Container(
                                height: 1,
                                color: AppColors.divider.withAlpha(140),
                              ),
                            ),
                            ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: bands.length,
                              separatorBuilder: (ctx, i) => const SizedBox(width: 6),
                              itemBuilder: (context, idx) {
                                final band = bands[idx];
                                return _buildBandColumn(band, _eq.isEnabled);
                              },
                            ),
                          ],
                        ),
                      ),
                      if (bands.length > 5) ...[
                        const SizedBox(height: 8),
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.swipe_rounded, size: 13, color: AppColors.textDisabled),
                            SizedBox(width: 5),
                            Text(
                              'Swipe to adjust all 10 frequency bands',
                              style: TextStyle(
                                color: AppColors.textDisabled,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 4. Bass Boost Section
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.elevatedSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.speaker_rounded, color: AppColors.silver, size: 18),
                              SizedBox(width: 8),
                              Text(
                                'Bass Boost',
                                style: TextStyle(
                                  color: AppColors.primaryText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${(_eq.bassBoost * 100).round()}%',
                            style: const TextStyle(
                              color: AppColors.silver,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: AppColors.accent,
                          inactiveTrackColor: AppColors.secondarySurface,
                          trackHeight: 3.5,
                          thumbColor: AppColors.accent,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
                          overlayColor: AppColors.accent.withAlpha(30),
                          overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                        ),
                        child: Slider(
                          value: _eq.bassBoost.clamp(0.0, 1.0),
                          min: 0.0,
                          max: 1.0,
                          onChanged: _eq.isEnabled ? (val) => _eq.setBassBoost(val) : (_) {},
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 3D Virtual Soundstage & Reverb Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.subtleBorder, width: 0.8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.spatial_audio_rounded, size: 18, color: AppColors.silver),
                              SizedBox(width: 8),
                              Text(
                                '3D Soundstage & Reverb',
                                style: TextStyle(
                                  color: AppColors.primaryText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Switch.adaptive(
                            value: _eq.spatialEnabled,
                            activeThumbColor: AppColors.porcelain,
                            activeTrackColor: AppColors.silver.withAlpha(120),
                            inactiveThumbColor: AppColors.mutedText,
                            inactiveTrackColor: AppColors.secondarySurface,
                            onChanged: _eq.isEnabled
                                ? (val) => _eq.setSpatialEnabled(val)
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (!_eq.isNativeSupported) ...[
                        const Text(
                          'Spatial virtualization and DSP reverb require physical Android audio hardware with AudioEffect support. Software fallback is engaged.',
                          style: TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 11.5,
                          ),
                        ),
                      ] else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Virtualizer 3D Width',
                              style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                            ),
                            Text(
                              '${(_eq.virtualizerStrength * 100).round()}%',
                              style: const TextStyle(
                                color: AppColors.silver,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: AppColors.accent,
                            inactiveTrackColor: AppColors.secondarySurface,
                            trackHeight: 3.0,
                            thumbColor: AppColors.accent,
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
                        const Text(
                          'Environmental Reverb Room Preset',
                          style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: EqualizerService.reverbPresets.map((preset) {
                            final isSel = _eq.reverbPreset == preset;
                            return ChoiceChip(
                              label: Text(preset, style: TextStyle(
                                color: isSel ? AppColors.pureBlack : AppColors.primaryText,
                                fontSize: 11.5,
                                fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                              )),
                              selected: isSel,
                              selectedColor: AppColors.silver,
                              backgroundColor: AppColors.secondarySurface,
                              onSelected: (_eq.isEnabled && _eq.spatialEnabled)
                                  ? (_) => _eq.setReverbPreset(preset)
                                  : null,
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildBandColumn(EqBand band, bool isEnabled) {
    return SizedBox(
      width: 48,
      child: Column(
        children: [
          // dB label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: isEnabled && band.gainDb != 0
                  ? AppColors.silver.withAlpha(25)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '${band.gainDb > 0 ? '+' : ''}${band.gainDb.toStringAsFixed(1)}',
              style: TextStyle(
                color: isEnabled
                    ? (band.gainDb != 0 ? AppColors.silver : AppColors.secondaryText)
                    : AppColors.mutedText,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Vertical Slider
          Expanded(
            child: RotatedBox(
              quarterTurns: 3,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: isEnabled ? AppColors.accent : AppColors.divider,
                  inactiveTrackColor: AppColors.secondarySurface,
                  trackHeight: 3.0,
                  thumbColor: isEnabled ? AppColors.accent : AppColors.mutedText,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                  overlayColor: AppColors.accent.withAlpha(25),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                ),
                child: Slider(
                  value: band.gainDb.clamp(-15.0, 15.0),
                  min: -15.0,
                  max: 15.0,
                  onChanged: isEnabled
                      ? (val) {
                          _eq.setBandGain(band.index, val);
                        }
                      : (_) {},
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Frequency label
          Text(
            band.displayFrequency,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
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
          backgroundColor: AppColors.elevatedSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.subtleBorder, width: 1),
          ),
          title: const Text(
            'Save Acoustic Preset',
            style: TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w700),
          ),
          content: TextField(
            controller: textController,
            autofocus: true,
            style: const TextStyle(color: AppColors.primaryText),
            decoration: const InputDecoration(
              hintText: 'Preset Name (e.g. Warm Vinyl, Studio Bass)',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.porcelain,
                foregroundColor: AppColors.primaryBackground,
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
