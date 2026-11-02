import 'package:flutter/material.dart';
import '../services/ambient_sound_service.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';

/// Modal bottom sheet allowing users to blend offline procedural ambient soundscapes
/// and binaural focus tones concurrently with music playback.
class AmbientMixerSheet extends StatelessWidget {
  const AmbientMixerSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AmbientMixerSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final world = ThemeManager.instance.activeWorld;
    final ambientService = AmbientSoundService.instance;

    return AnimatedBuilder(
      animation: ambientService,
      builder: (context, _) {
        return Container(
          decoration: BoxDecoration(
            color: world.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: world.border, width: 1.0),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag Handle
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: world.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: world.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.waves_rounded, color: world.accent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ambience & Focus Mixer',
                              style: TextStyle(
                                color: world.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Procedural offline soundscapes & binaural tones',
                              style: TextStyle(
                                color: world.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (ambientService.isAnyAmbientActive)
                        TextButton(
                          onPressed: () => ambientService.muteAll(),
                          style: TextButton.styleFrom(
                            foregroundColor: world.accent,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          child: const Text('Reset All', style: TextStyle(fontSize: 12)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Presets Row
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildPresetChip(
                          label: 'Rainy Night',
                          icon: Icons.water_drop_outlined,
                          world: world,
                          onTap: () => ambientService.applyPreset(
                            rain: 0.7,
                            campfire: 0.4,
                            coffeeShop: 0.0,
                            waves: 0.0,
                            tone: 0.0,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildPresetChip(
                          label: 'Cosy Cafe',
                          icon: Icons.coffee_rounded,
                          world: world,
                          onTap: () => ambientService.applyPreset(
                            rain: 0.2,
                            campfire: 0.0,
                            coffeeShop: 0.7,
                            waves: 0.0,
                            tone: 0.0,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildPresetChip(
                          label: 'Ocean Calm',
                          icon: Icons.beach_access_rounded,
                          world: world,
                          onTap: () => ambientService.applyPreset(
                            rain: 0.0,
                            campfire: 0.0,
                            coffeeShop: 0.0,
                            waves: 0.8,
                            tone: 0.2,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildPresetChip(
                          label: 'Deep Focus',
                          icon: Icons.headphones_rounded,
                          world: world,
                          onTap: () => ambientService.applyPreset(
                            rain: 0.4,
                            campfire: 0.0,
                            coffeeShop: 0.0,
                            waves: 0.0,
                            tone: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Ambient Sound Sliders
                  _buildSoundRow(
                    label: 'Rainfall',
                    icon: Icons.grain_rounded,
                    value: ambientService.rainVolume,
                    world: world,
                    onChanged: ambientService.setRainVolume,
                  ),
                  const SizedBox(height: 12),
                  _buildSoundRow(
                    label: 'Campfire',
                    icon: Icons.local_fire_department_rounded,
                    value: ambientService.campfireVolume,
                    world: world,
                    onChanged: ambientService.setCampfireVolume,
                  ),
                  const SizedBox(height: 12),
                  _buildSoundRow(
                    label: 'Coffee Shop',
                    icon: Icons.local_cafe_rounded,
                    value: ambientService.coffeeShopVolume,
                    world: world,
                    onChanged: ambientService.setCoffeeShopVolume,
                  ),
                  const SizedBox(height: 12),
                  _buildSoundRow(
                    label: 'Ocean Waves',
                    icon: Icons.tsunami_rounded,
                    value: ambientService.wavesVolume,
                    world: world,
                    onChanged: ambientService.setWavesVolume,
                  ),

                  const SizedBox(height: 20),
                  Divider(color: world.border, height: 1),
                  const SizedBox(height: 16),

                  // Binaural Focus Tone Section
                  Row(
                    children: [
                      Icon(Icons.tune_rounded, color: world.accent, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Binaural Tone Generator',
                        style: TextStyle(
                          color: world.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${(ambientService.toneVolume * 100).toInt()}%',
                        style: TextStyle(
                          color: world.accent,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: _sliderTheme(world),
                    child: Slider(
                      value: ambientService.toneVolume,
                      onChanged: ambientService.setToneVolume,
                    ),
                  ),

                  if (ambientService.toneVolume > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: world.surfaceRaised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: world.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Carrier Frequency',
                                style: TextStyle(color: world.textSecondary, fontSize: 12),
                              ),
                              Text(
                                '${ambientService.baseFrequency.toInt()} Hz',
                                style: TextStyle(color: world.textPrimary, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          SliderTheme(
                            data: _sliderTheme(world),
                            child: Slider(
                              value: ambientService.baseFrequency,
                              min: 40.0,
                              max: 600.0,
                              onChanged: ambientService.setToneFrequency,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Binaural Offset (L/R delta)',
                                style: TextStyle(color: world.textSecondary, fontSize: 12),
                              ),
                              Text(
                                '${ambientService.binauralOffset.toInt()} Hz (${_getWaveBand(ambientService.binauralOffset)})',
                                style: TextStyle(color: world.accent, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          SliderTheme(
                            data: _sliderTheme(world),
                            child: Slider(
                              value: ambientService.binauralOffset,
                              min: 1.0,
                              max: 20.0,
                              onChanged: ambientService.setBinauralOffset,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Pure stereo sine synthesis. Use stereo headphones for phase interference perception. Offline and zero medical claims.',
                            style: TextStyle(
                              color: world.textSecondary.withValues(alpha: 0.8),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  Divider(color: world.border, height: 1),
                  const SizedBox(height: 12),

                  // Master Ambience Volume
                  Row(
                    children: [
                      Text(
                        'Master Ambience',
                        style: TextStyle(
                          color: world.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${(ambientService.masterVolume * 100).toInt()}%',
                        style: TextStyle(
                          color: world.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: _sliderTheme(world),
                    child: Slider(
                      value: ambientService.masterVolume,
                      onChanged: ambientService.setMasterVolume,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static String _getWaveBand(double offset) {
    if (offset <= 3.5) return 'Delta';
    if (offset <= 7.5) return 'Theta / Focus';
    if (offset <= 13.0) return 'Alpha / Relax';
    return 'Beta / Alert';
  }

  Widget _buildPresetChip({
    required String label,
    required IconData icon,
    required ThemedWorld world,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: world.surfaceRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: world.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: world.accent),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: world.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSoundRow({
    required String label,
    required IconData icon,
    required double value,
    required ThemedWorld world,
    required ValueChanged<double> onChanged,
  }) {
    final isActive = value > 0;
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isActive ? world.accent.withValues(alpha: 0.15) : world.surfaceRaised,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 16,
            color: isActive ? world.accent : world.textSecondary,
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TextStyle(
              color: isActive ? world.textPrimary : world.textSecondary,
              fontSize: 13,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: _sliderTheme(world),
            child: Slider(
              value: value,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '${(value * 100).toInt()}%',
            textAlign: TextAlign.end,
            style: TextStyle(
              color: isActive ? world.accent : world.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  SliderThemeData _sliderTheme(ThemedWorld world) {
    return SliderThemeData(
      activeTrackColor: world.accent,
      inactiveTrackColor: world.surfaceRaised,
      thumbColor: world.accent,
      overlayColor: world.accent.withValues(alpha: 0.2),
      trackHeight: 3.5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
    );
  }
}

