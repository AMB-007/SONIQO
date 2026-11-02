import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Categories grouping the 9 curated Themed Worlds.
enum ThemedCategory {
  all('All'),
  luxury('Luxury'),
  cosy('Cosy'),
  calm('Calm'),
  energetic('Energetic'),
  scary('Scary'),
  hacker('Hacker'),
  love('Love');

  final String label;
  const ThemedCategory(this.label);
}

/// Visual skin type for the Now Playing Vinyl record painter.
enum DiscSkinType {
  obsidianGold,
  midnightJazz,
  nordicFrost,
  deepOcean,
  synthwave80s,
  vintageLofi,
  bloodmoonHorror,
  matrixHacker,
  sweetheartRomance,
}

/// Ambient background effect type rendered behind content at low opacity.
enum AmbientEffectType {
  goldDust,
  driftingSmoke,
  snowflakes,
  waterRipples,
  perspectiveGrid,
  filmGrain,
  creepingFog,
  codeRain,
  risingPetals,
}

/// Data model representing a complete, self-contained Themed World.
class ThemedWorld {
  final String id;
  final String displayName;
  final ThemedCategory category;
  final String moodPhrase;
  final String greeting;
  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color accent;
  final Color accentDeep;
  final Color? secondaryAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final DiscSkinType discSkin;
  final AmbientEffectType ambientEffect;
  final String? fontOverride;
  final Map<String, String>? copyOverrides;

  const ThemedWorld({
    required this.id,
    required this.displayName,
    required this.category,
    required this.moodPhrase,
    required this.greeting,
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.accent,
    required this.accentDeep,
    this.secondaryAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.discSkin,
    required this.ambientEffect,
    this.fontOverride,
    this.copyOverrides,
  });

  /// WCAG contrast-compliant on-accent color (black or white).
  Color get onAccent {
    final lum = _relativeLuminance(accent);
    // Relative luminance of pure white is 1.0, pure black is 0.0.
    final whiteContrast = (1.0 + 0.05) / (lum + 0.05);
    final blackContrast = (lum + 0.05) / (0.0 + 0.05);
    return (whiteContrast >= blackContrast) ? Colors.white : const Color(0xFF09090A);
  }

  /// Calculates relative luminance according to WCAG 2.1 specs.
  static double _relativeLuminance(Color c) {
    double transform(double s) {
      return (s <= 0.03928) ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
    }
    return 0.2126 * transform(c.r) + 0.7152 * transform(c.g) + 0.0722 * transform(c.b);
  }

  /// Calculates WCAG contrast ratio between two colors (e.g. 4.5:1 for AA text).
  static double calculateContrastRatio(Color foreground, Color background) {
    final l1 = _relativeLuminance(foreground);
    final l2 = _relativeLuminance(background);
    final brighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (brighter + 0.05) / (darker + 0.05);
  }

  /// Verifies that all body text colors pass WCAG AA (>= 4.5:1) against surface and background.
  Map<String, double> validateContrastRatios() {
    return {
      'textPrimary_on_bg': calculateContrastRatio(textPrimary, background),
      'textPrimary_on_surface': calculateContrastRatio(textPrimary, surface),
      'textSecondary_on_bg': calculateContrastRatio(textSecondary, background),
      'textSecondary_on_surface': calculateContrastRatio(textSecondary, surface),
      'onAccent_on_accent': calculateContrastRatio(onAccent, accent),
    };
  }

  /// Copy override helper.
  String copy(String key, String defaultString) {
    return copyOverrides?[key] ?? defaultString;
  }
}

/// Curated catalog of the 9 Themed Worlds for SONIQO.
class ThemedWorlds {
  ThemedWorlds._();

  // 1. Obsidian Gold (Default Luxury)
  static const ThemedWorld obsidianGold = ThemedWorld(
    id: 'obsidian_gold',
    displayName: 'Obsidian Gold',
    category: ThemedCategory.luxury,
    moodPhrase: 'Sonic perfection in timeless gold',
    greeting: 'Welcome back to pure sound',
    background: Color(0xFF09090A),
    surface: Color(0xFF141416),
    surfaceRaised: Color(0xFF1B1B1E),
    accent: Color(0xFFD4AF6A),
    accentDeep: Color(0xFF8C6B3F),
    textPrimary: Color(0xFFF4EFE6),
    textSecondary: Color(0xFFA39C90),
    border: Color(0xFF2A2A2E),
    discSkin: DiscSkinType.obsidianGold,
    ambientEffect: AmbientEffectType.goldDust,
  );

  // 2. Midnight Jazz (Cosy)
  static const ThemedWorld midnightJazz = ThemedWorld(
    id: 'midnight_jazz',
    displayName: 'Midnight Jazz',
    category: ThemedCategory.cosy,
    moodPhrase: 'Warm vinyl, amber glow, smooth brass',
    greeting: 'Pour a cup and let it spin',
    background: Color(0xFF0E0A08),
    surface: Color(0xFF1A130F),
    surfaceRaised: Color(0xFF231A14),
    accent: Color(0xFFE28743),
    accentDeep: Color(0xFF9A5A24),
    textPrimary: Color(0xFFF2E6D8),
    textSecondary: Color(0xFFA8978A),
    border: Color(0xFF33261D),
    discSkin: DiscSkinType.midnightJazz,
    ambientEffect: AmbientEffectType.driftingSmoke,
  );

  // 3. Nordic Frost (Calm)
  static const ThemedWorld nordicFrost = ThemedWorld(
    id: 'nordic_frost',
    displayName: 'Nordic Frost',
    category: ThemedCategory.calm,
    moodPhrase: 'Breathe in the stillness of deep winter',
    greeting: 'Stillness, clarity, acoustics',
    background: Color(0xFF070B0E),
    surface: Color(0xFF101820),
    surfaceRaised: Color(0xFF17222C),
    accent: Color(0xFF64DFDF),
    accentDeep: Color(0xFF2A8F94),
    textPrimary: Color(0xFFE8F4F6),
    textSecondary: Color(0xFF93A8AE),
    border: Color(0xFF22313A),
    discSkin: DiscSkinType.nordicFrost,
    ambientEffect: AmbientEffectType.snowflakes,
  );

  // 4. Deep Ocean (Calm)
  static const ThemedWorld deepOcean = ThemedWorld(
    id: 'deep_ocean',
    displayName: 'Deep Ocean',
    category: ThemedCategory.calm,
    moodPhrase: 'Submerged in infinite aquatic depth',
    greeting: 'Drift through the silent depths',
    background: Color(0xFF04090F),
    surface: Color(0xFF0A1722),
    surfaceRaised: Color(0xFF10202E),
    accent: Color(0xFF00D4E8),
    accentDeep: Color(0xFF00798A),
    textPrimary: Color(0xFFE3F6FA),
    textSecondary: Color(0xFF8FAAB3),
    border: Color(0xFF16303F),
    discSkin: DiscSkinType.deepOcean,
    ambientEffect: AmbientEffectType.waterRipples,
  );

  // 5. 80s Synthwave (Energetic)
  static const ThemedWorld synthwave80s = ThemedWorld(
    id: 'synthwave_80s',
    displayName: '80s Synthwave',
    category: ThemedCategory.energetic,
    moodPhrase: 'Neon dreams, wireframe grids, midnight drive',
    greeting: 'IGNITION SEQUENCE: READY',
    background: Color(0xFF0B0614),
    surface: Color(0xFF160B26),
    surfaceRaised: Color(0xFF1F1135),
    accent: Color(0xFFFF2E93),
    secondaryAccent: Color(0xFF00F0FF),
    accentDeep: Color(0xFFA3145F),
    textPrimary: Color(0xFFF6EAFB),
    textSecondary: Color(0xFFA998BD),
    border: Color(0xFF3A1E5C),
    discSkin: DiscSkinType.synthwave80s,
    ambientEffect: AmbientEffectType.perspectiveGrid,
  );

  // 6. Vintage Lo-Fi (Cosy)
  static const ThemedWorld vintageLofi = ThemedWorld(
    id: 'vintage_lofi',
    displayName: 'Vintage Lo-Fi',
    category: ThemedCategory.cosy,
    moodPhrase: 'Tape hiss, dusty 78 RPM shellac, memories',
    greeting: 'Cozy beats to unwind to',
    background: Color(0xFF1A100B),
    surface: Color(0xFF26170F),
    surfaceRaised: Color(0xFF311E14),
    accent: Color(0xFFD97706),
    accentDeep: Color(0xFF8F4E04),
    textPrimary: Color(0xFFF0E1CF),
    textSecondary: Color(0xFFA89580),
    border: Color(0xFF43291A),
    discSkin: DiscSkinType.vintageLofi,
    ambientEffect: AmbientEffectType.filmGrain,
  );

  // 7. Bloodmoon Horror (Scary)
  static const ThemedWorld bloodmoonHorror = ThemedWorld(
    id: 'bloodmoon_horror',
    displayName: 'Bloodmoon Horror',
    category: ThemedCategory.scary,
    moodPhrase: 'The night is listening in scarlet shadows',
    greeting: 'The night is listening…',
    background: Color(0xFF0A0506),
    surface: Color(0xFF160A0C),
    surfaceRaised: Color(0xFF1F1013),
    accent: Color(0xFFFF1F3D),
    accentDeep: Color(0xFF8A0F1E),
    textPrimary: Color(0xFFEDE3DC),
    textSecondary: Color(0xFFA18F8C),
    border: Color(0xFF3A171C),
    discSkin: DiscSkinType.bloodmoonHorror,
    ambientEffect: AmbientEffectType.creepingFog,
  );

  // 8. Matrix Hacker (Hacker)
  static const ThemedWorld matrixHacker = ThemedWorld(
    id: 'matrix_hacker',
    displayName: 'Matrix Hacker',
    category: ThemedCategory.hacker,
    moodPhrase: 'Wake up, Neo... Follow the white rabbit',
    greeting: 'root@soniqo:~\$ now playing',
    background: Color(0xFF000A04),
    surface: Color(0xFF06140A),
    surfaceRaised: Color(0xFF0B1F10),
    accent: Color(0xFF00FF66),
    accentDeep: Color(0xFF0A8F3C),
    textPrimary: Color(0xFFC8FFD9),
    textSecondary: Color(0xFF6FAF86),
    border: Color(0xFF0F3A1C),
    discSkin: DiscSkinType.matrixHacker,
    ambientEffect: AmbientEffectType.codeRain,
    fontOverride: 'monospace',
  );

  // 9. Sweetheart Romance (Love)
  static const ThemedWorld sweetheartRomance = ThemedWorld(
    id: 'sweetheart_romance',
    displayName: 'Sweetheart Romance',
    category: ThemedCategory.love,
    moodPhrase: 'In every melody, my heart beats for you',
    greeting: 'Songs from the heart',
    background: Color(0xFF12070C),
    surface: Color(0xFF1F0E15),
    surfaceRaised: Color(0xFF2A131D),
    accent: Color(0xFFFF6584),
    secondaryAccent: Color(0xFFB76E79),
    accentDeep: Color(0xFFB76E79),
    textPrimary: Color(0xFFFFEFF2),
    textSecondary: Color(0xFFC79AA6),
    border: Color(0xFF4A2431),
    discSkin: DiscSkinType.sweetheartRomance,
    ambientEffect: AmbientEffectType.risingPetals,
    copyOverrides: {'favourites': 'Loved'},
  );

  static const List<ThemedWorld> all = [
    obsidianGold,
    midnightJazz,
    nordicFrost,
    deepOcean,
    synthwave80s,
    vintageLofi,
    bloodmoonHorror,
    matrixHacker,
    sweetheartRomance,
  ];

  static ThemedWorld byId(String? id) {
    if (id == null) return obsidianGold;
    return all.firstWhere((w) => w.id == id, orElse: () => obsidianGold);
  }
}
