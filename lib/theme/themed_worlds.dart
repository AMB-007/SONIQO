import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Categories grouping the 10 curated Themed Worlds.
enum ThemedCategory {
  all('All'),
  luxury('Luxury'),
  cosy('Cosy'),
  calm('Calm'),
  energetic('Energetic'),
  scary('Scary'),
  hacker('Hacker'),
  love('Love'),
  premium('Premium');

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
  platinumAurora,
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
  auroraRibbons,
  none,
}

/// Data model representing a complete, self-contained Themed World.
class ThemedWorld {
  final String id;
  final String displayName;
  final ThemedCategory category;
  final Brightness brightness;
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
    this.brightness = Brightness.dark,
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

  bool get isDark => brightness == Brightness.dark;
  bool get isLight => brightness == Brightness.light;

  /// WCAG contrast-compliant on-accent color (black or white).
  Color get onAccent {
    final lum = _relativeLuminance(accent);
    final whiteContrast = (1.0 + 0.05) / (lum + 0.05);
    final blackContrast = (lum + 0.05) / (0.0 + 0.05);
    return (whiteContrast >= blackContrast) ? const Color(0xFFFFFFFF) : const Color(0xFF09090A);
  }

  /// Validates WCAG AA contrast ratio compliance (>= 4.5:1 for body copy).
  bool get isWcagCompliant {
    final bodyOnSurface = _contrastRatio(textPrimary, surface);
    final bodyOnBg = _contrastRatio(textPrimary, background);
    final onAccentRatio = _contrastRatio(onAccent, accent);
    return bodyOnSurface >= 4.5 && bodyOnBg >= 4.5 && onAccentRatio >= 3.0;
  }

  static double _relativeLuminance(Color color) {
    double transform(double channel) {
      return channel <= 0.03928
          ? channel / 12.92
          : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
    }

    final r = transform(color.r);
    final g = transform(color.g);
    final b = transform(color.b);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  static double _contrastRatio(Color c1, Color c2) {
    final l1 = _relativeLuminance(c1);
    final l2 = _relativeLuminance(c2);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  static double calculateContrastRatio(Color c1, Color c2) => _contrastRatio(c1, c2);

  Map<String, double> validateContrastRatios() {
    return {
      'textPrimary_on_bg': _contrastRatio(textPrimary, background),
      'textPrimary_on_surface': _contrastRatio(textPrimary, surface),
      'textSecondary_on_bg': _contrastRatio(textSecondary, background),
      'textSecondary_on_surface': _contrastRatio(textSecondary, surface),
      'onAccent_on_accent': _contrastRatio(onAccent, accent),
    };
  }

  String copy(String key, String defaultString) {
    return copyOverrides?[key] ?? defaultString;
  }
}

/// Curated registry of all 10 Themed Worlds in SONIQO.
class ThemedWorlds {
  ThemedWorlds._();

  // 1. Obsidian Gold (Luxury, default)
  static const ThemedWorld obsidianGold = ThemedWorld(
    id: 'obsidian_gold',
    displayName: 'Obsidian Gold',
    category: ThemedCategory.luxury,
    brightness: Brightness.dark,
    moodPhrase: 'Champagne gold on deep obsidian glass',
    greeting: 'Good evening • Obsidian Hi-Fi',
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
    brightness: Brightness.dark,
    moodPhrase: 'Warm amber tones and smoky club grooves',
    greeting: 'Evening. Take a seat.',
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
    brightness: Brightness.dark,
    moodPhrase: 'Glacial cyan needles through quiet arctic mist',
    greeting: 'Stay calm.',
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
    brightness: Brightness.dark,
    moodPhrase: 'Abyssal depth with bioluminescent ripples',
    greeting: 'Dive in.',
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
    brightness: Brightness.dark,
    moodPhrase: 'Electric magenta with cyan laser highlights',
    greeting: 'Welcome back to the grid.',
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
    brightness: Brightness.dark,
    moodPhrase: 'Crackling vinyl dust specks and warm honey lamp light',
    greeting: 'Pull up a chair.',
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
    brightness: Brightness.dark,
    moodPhrase: 'Moody crimson fog with a heartbeat in the dark',
    greeting: 'The night is listening...',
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
    brightness: Brightness.dark,
    moodPhrase: 'Monochrome green terminal with falling phosphor scanlines',
    greeting: 'root@soniqo:~\$ now_playing',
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

  // 9. Sweetheart Romance (Love, LIGHT)
  static const ThemedWorld sweetheartRomance = ThemedWorld(
    id: 'sweetheart_romance',
    displayName: 'Sweetheart Romance',
    category: ThemedCategory.love,
    brightness: Brightness.light,
    moodPhrase: 'Soft blush rose petals and gentle heartbeat warmth',
    greeting: 'Hello, lovely.',
    background: Color(0xFFFFF1F4),
    surface: Color(0xFFFFF8FA),
    surfaceRaised: Color(0xFFFFFFFF),
    accent: Color(0xFFD63A62),
    secondaryAccent: Color(0xFFB76E79),
    accentDeep: Color(0xFFA82446),
    textPrimary: Color(0xFF3A1623),
    textSecondary: Color(0xFF8A5A68),
    border: Color(0xFFF3C6D1),
    discSkin: DiscSkinType.sweetheartRomance,
    ambientEffect: AmbientEffectType.risingPetals,
    copyOverrides: {'favourites': 'Loved'},
  );

  // 10. Platinum Aurora (Premium)
  static const ThemedWorld platinumAurora = ThemedWorld(
    id: 'platinum_aurora',
    displayName: 'Platinum Aurora',
    category: ThemedCategory.premium,
    brightness: Brightness.dark,
    moodPhrase: 'Brushed platinum shifting under a majestic polar aurora',
    greeting: 'The sky is clear tonight.',
    background: Color(0xFF07090D),
    surface: Color(0xFF0F1319),
    surfaceRaised: Color(0xFF161C24),
    accent: Color(0xFF7CF2D2),
    secondaryAccent: Color(0xFFB57AFF),
    accentDeep: Color(0xFF2E9C86),
    textPrimary: Color(0xFFEEF2F7),
    textSecondary: Color(0xFF98A3B3),
    border: Color(0xFF232C38),
    discSkin: DiscSkinType.platinumAurora,
    ambientEffect: AmbientEffectType.auroraRibbons,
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
    platinumAurora,
  ];

  static ThemedWorld byId(String? id) {
    if (id == null) return obsidianGold;
    return all.firstWhere((w) => w.id == id, orElse: () => obsidianGold);
  }
}
