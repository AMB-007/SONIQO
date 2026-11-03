import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'themed_worlds.dart';

/// Haptic tactile feedback personality per theme.
enum HapticPersonality {
  subtleGold,
  vinylCrackle,
  frostMelt,
  waterRipple,
  tonearmSweep,
  cassetteClick,
  heartbeat,
  terminalGlitch,
  heartBurst,
  auroraRipple,
}

/// Signature micro-interaction per theme.
enum SignatureMicroInteraction {
  goldShimmer,
  vinylCrackle,
  frostMelt,
  waterRipple,
  laserSweep,
  cassetteClick,
  heartbeatBat,
  terminalGlitch,
  heartBurst,
  auroraShimmer,
}

/// Skin rendering level controlled in Settings -> Appearance.
enum SkinLevel {
  minimal,
  fullWorld;

  bool get isMinimal => this == SkinLevel.minimal;
  bool get isFullWorld => this == SkinLevel.fullWorld;
}

/// Configurable vector icon parameters allowing a single semantic glyph set
/// to express 10 unique visual personalities across themes.
class IconStyleConfig {
  final double strokeWidth;
  final double cornerRounding;
  final double skewAngle; // in degrees, e.g. 8.0 for Synthwave
  final double glowStrength;
  final bool isPixelated; // Terminal / block style
  final bool isWobbly; // Hand-drawn jitter
  final bool hasGradientStroke;
  final bool hasHeartAccent;

  const IconStyleConfig({
    this.strokeWidth = 1.8,
    this.cornerRounding = 2.0,
    this.skewAngle = 0.0,
    this.glowStrength = 0.0,
    this.isPixelated = false,
    this.isWobbly = false,
    this.hasGradientStroke = false,
    this.hasHeartAccent = false,
  });

  IconStyleConfig copyWith({
    double? strokeWidth,
    double? cornerRounding,
    double? skewAngle,
    double? glowStrength,
    bool? isPixelated,
    bool? isWobbly,
    bool? hasGradientStroke,
    bool? hasHeartAccent,
  }) {
    return IconStyleConfig(
      strokeWidth: strokeWidth ?? this.strokeWidth,
      cornerRounding: cornerRounding ?? this.cornerRounding,
      skewAngle: skewAngle ?? this.skewAngle,
      glowStrength: glowStrength ?? this.glowStrength,
      isPixelated: isPixelated ?? this.isPixelated,
      isWobbly: isWobbly ?? this.isWobbly,
      hasGradientStroke: hasGradientStroke ?? this.hasGradientStroke,
      hasHeartAccent: hasHeartAccent ?? this.hasHeartAccent,
    );
  }

  static IconStyleConfig lerp(IconStyleConfig? a, IconStyleConfig? b, double t) {
    if (a == null && b == null) return const IconStyleConfig();
    return IconStyleConfig(
      strokeWidth: (a?.strokeWidth ?? 1.8) + ((b?.strokeWidth ?? 1.8) - (a?.strokeWidth ?? 1.8)) * t,
      cornerRounding: (a?.cornerRounding ?? 2.0) + ((b?.cornerRounding ?? 2.0) - (a?.cornerRounding ?? 2.0)) * t,
      skewAngle: (a?.skewAngle ?? 0.0) + ((b?.skewAngle ?? 0.0) - (a?.skewAngle ?? 0.0)) * t,
      glowStrength: (a?.glowStrength ?? 0.0) + ((b?.glowStrength ?? 0.0) - (a?.glowStrength ?? 0.0)) * t,
      isPixelated: t < 0.5 ? (a?.isPixelated ?? false) : (b?.isPixelated ?? false),
      isWobbly: t < 0.5 ? (a?.isWobbly ?? false) : (b?.isWobbly ?? false),
      hasGradientStroke: t < 0.5 ? (a?.hasGradientStroke ?? false) : (b?.hasGradientStroke ?? false),
      hasHeartAccent: t < 0.5 ? (a?.hasHeartAccent ?? false) : (b?.hasHeartAccent ?? false),
    );
  }
}

/// 4 Time-of-day greetings tailored to the theme voice.
class ThemeGreetingSet {
  final String morning;
  final String afternoon;
  final String evening;
  final String night;

  const ThemeGreetingSet({
    required this.morning,
    required this.afternoon,
    required this.evening,
    required this.night,
  });

  String greetingForHour(int hour) {
    if (hour >= 5 && hour < 12) return morning;
    if (hour >= 12 && hour < 17) return afternoon;
    if (hour >= 17 && hour < 22) return evening;
    return night;
  }
}

/// Text copy overrides for themed sections and empty states.
class ThemeCopyOverrides {
  final String favoritesTitle;
  final String? emptyLibraryTitle;
  final String? emptyFavoritesTitle;
  final String? nowPlayingTitle;
  final String? searchPlaceholder;

  const ThemeCopyOverrides({
    this.favoritesTitle = 'Favorites',
    this.emptyLibraryTitle,
    this.emptyFavoritesTitle,
    this.nowPlayingTitle,
    this.searchPlaceholder,
  });
}

/// Complete data PACK representing a Themed World.
class ThemePack {
  final String id;
  final String displayName;
  final ThemedCategory category;
  final Brightness brightness;
  final String moodPhrase;
  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color accent;
  final Color accentDeep;
  final Color? secondaryAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color border;
  final Color onAccent;
  final String headingFontFamily;
  final String bodyFontFamily;
  final IconStyleConfig iconStyle;
  final DiscSkinType discSkin;
  final AmbientEffectType ambientEffect;
  final String heroAssetPath;
  final String logoAssetPath;
  final ThemeGreetingSet greetings;
  final ThemeCopyOverrides copyOverrides;
  final List<String> moodChips;
  final HapticPersonality hapticPersonality;
  final SignatureMicroInteraction microInteraction;

  const ThemePack({
    required this.id,
    required this.displayName,
    required this.category,
    this.brightness = Brightness.dark,
    required this.moodPhrase,
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.accent,
    required this.accentDeep,
    this.secondaryAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.border,
    required this.onAccent,
    required this.headingFontFamily,
    this.bodyFontFamily = 'Inter',
    required this.iconStyle,
    required this.discSkin,
    required this.ambientEffect,
    required this.heroAssetPath,
    required this.logoAssetPath,
    required this.greetings,
    this.copyOverrides = const ThemeCopyOverrides(),
    required this.moodChips,
    required this.hapticPersonality,
    required this.microInteraction,
  });

  bool get isDark => brightness == Brightness.dark;
  bool get isLight => brightness == Brightness.light;
  Color get accentContainer => secondaryAccent?.withAlpha(45) ?? accent.withAlpha(45);

  /// Returns the appropriate greeting string based on current skin level and time of day.
  String resolveGreeting(SkinLevel skinLevel, [DateTime? time]) {
    if (skinLevel.isMinimal) {
      final hour = (time ?? DateTime.now()).hour;
      if (hour < 12) return 'Good Morning';
      if (hour < 17) return 'Good Afternoon';
      if (hour < 22) return 'Good Evening';
      return 'Good Night';
    }
    final hour = (time ?? DateTime.now()).hour;
    return greetings.greetingForHour(hour);
  }

  /// Calculates relative luminance according to WCAG 2.1 specs.
  static double calculateLuminance(Color color) {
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

  /// Calculates WCAG contrast ratio between two colors (ranging from 1.0 to 21.0).
  static double contrastRatio(Color c1, Color c2) {
    final l1 = calculateLuminance(c1);
    final l2 = calculateLuminance(c2);
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Verifies WCAG AA accessibility compliance (4.5:1 body copy, 3.0:1 on-accent).
  bool get isWcagCompliant {
    final bodyOnSurface = contrastRatio(textPrimary, surface);
    final bodyOnBg = contrastRatio(textPrimary, background);
    final onAccentRatio = contrastRatio(onAccent, accent);
    return bodyOnSurface >= 4.5 && bodyOnBg >= 4.5 && onAccentRatio >= 3.0;
  }
}

/// Flutter ThemeExtension exposing the reactive SONIQO theme tokens down the tree.
/// Access with `context.soniqo.accent`, `context.soniqo.surface`, etc.
class SoniqoTheme extends ThemeExtension<SoniqoTheme> {
  final ThemePack pack;
  final SkinLevel skinLevel;
  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color accent;
  final Color accentDeep;
  final Color? secondaryAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textDisabled;
  final Color border;
  final Color onAccent;
  final IconStyleConfig iconStyle;

  const SoniqoTheme({
    required this.pack,
    this.skinLevel = SkinLevel.fullWorld,
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.accent,
    required this.accentDeep,
    this.secondaryAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textDisabled,
    required this.border,
    required this.onAccent,
    required this.iconStyle,
  });

  factory SoniqoTheme.fromPack(ThemePack pack, [SkinLevel skinLevel = SkinLevel.fullWorld]) {
    final isMinimal = skinLevel == SkinLevel.minimal;
    final isLight = pack.isLight;
    return SoniqoTheme(
      pack: pack,
      skinLevel: skinLevel,
      background: isMinimal
          ? (isLight ? const Color(0xFFF7F7F8) : const Color(0xFF0C0C0D))
          : pack.background,
      surface: isMinimal
          ? (isLight ? const Color(0xFFFFFFFF) : const Color(0xFF161618))
          : pack.surface,
      surfaceRaised: isMinimal
          ? (isLight ? const Color(0xFFF0F0F2) : const Color(0xFF1E1E22))
          : pack.surfaceRaised,
      accent: pack.accent,
      accentDeep: pack.accentDeep,
      secondaryAccent: pack.secondaryAccent,
      textPrimary: isMinimal
          ? (isLight ? const Color(0xFF18181B) : const Color(0xFFEEEEEE))
          : pack.textPrimary,
      textSecondary: isMinimal
          ? (isLight ? const Color(0xFF71717A) : const Color(0xFF88888E))
          : pack.textSecondary,
      textDisabled: isMinimal
          ? (isLight ? const Color(0xFFA1A1AA) : const Color(0xFF52525B))
          : pack.textDisabled,
      border: isMinimal
          ? (isLight ? const Color(0xFFE2E2E6) : const Color(0xFF28282D))
          : pack.border,
      onAccent: pack.onAccent,
      iconStyle: pack.iconStyle,
    );
  }

  static SoniqoTheme get fallback => SoniqoTheme.fromPack(ThemePacks.obsidianGold);

  bool get isDark => pack.isDark;
  bool get isLight => pack.isLight;
  Color get accentContainer => secondaryAccent?.withAlpha(45) ?? accent.withAlpha(45);
  String get headingFont => pack.headingFontFamily;
  String get bodyFont => pack.bodyFontFamily;
  DiscSkinType get discSkin => pack.discSkin;
  AmbientEffectType get ambientEffect =>
      skinLevel == SkinLevel.minimal ? AmbientEffectType.none : pack.ambientEffect;
  HapticPersonality get haptic => pack.hapticPersonality;
  SignatureMicroInteraction get microInteraction => pack.microInteraction;

  @override
  SoniqoTheme copyWith({
    ThemePack? pack,
    SkinLevel? skinLevel,
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? accent,
    Color? accentDeep,
    Color? secondaryAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textDisabled,
    Color? border,
    Color? onAccent,
    IconStyleConfig? iconStyle,
  }) {
    return SoniqoTheme(
      pack: pack ?? this.pack,
      skinLevel: skinLevel ?? this.skinLevel,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      accent: accent ?? this.accent,
      accentDeep: accentDeep ?? this.accentDeep,
      secondaryAccent: secondaryAccent ?? this.secondaryAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textDisabled: textDisabled ?? this.textDisabled,
      border: border ?? this.border,
      onAccent: onAccent ?? this.onAccent,
      iconStyle: iconStyle ?? this.iconStyle,
    );
  }

  @override
  SoniqoTheme lerp(ThemeExtension<SoniqoTheme>? other, double t) {
    if (other is! SoniqoTheme) return this;
    return SoniqoTheme(
      pack: t < 0.5 ? pack : other.pack,
      skinLevel: t < 0.5 ? skinLevel : other.skinLevel,
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t) ?? surfaceRaised,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentDeep: Color.lerp(accentDeep, other.accentDeep, t) ?? accentDeep,
      secondaryAccent: Color.lerp(secondaryAccent, other.secondaryAccent, t) ?? secondaryAccent,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t) ?? textDisabled,
      border: Color.lerp(border, other.border, t) ?? border,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
      iconStyle: IconStyleConfig.lerp(iconStyle, other.iconStyle, t),
    );
  }
}

/// Convenience extension allowing any widget to read `context.soniqo.accent`, etc.
extension SoniqoThemeX on BuildContext {
  SoniqoTheme get soniqo => Theme.of(this).extension<SoniqoTheme>() ?? SoniqoTheme.fallback;
}

/// Curated registry of all 10 Themed Worlds in SONIQO 2.0.
class ThemePacks {
  ThemePacks._();

  // 1. Obsidian Gold [Luxury, dark, DEFAULT]
  static const obsidianGold = ThemePack(
    id: 'obsidian_gold',
    displayName: 'Obsidian Gold',
    category: ThemedCategory.luxury,
    brightness: Brightness.dark,
    moodPhrase: 'Pure acoustic darkness cut with fine gold',
    background: Color(0xFF09090A),
    surface: Color(0xFF141416),
    surfaceRaised: Color(0xFF1B1B1E),
    accent: Color(0xFFD4AF6A),
    accentDeep: Color(0xFF8C6B3F),
    textPrimary: Color(0xFFF4EFE6),
    textSecondary: Color(0xFFA39C90),
    textDisabled: Color(0xFF6A655C),
    border: Color(0xFF2A2A2E),
    onAccent: Color(0xFF09090A),
    headingFontFamily: 'Fraunces',
    iconStyle: IconStyleConfig(strokeWidth: 1.8, cornerRounding: 2.0),
    discSkin: DiscSkinType.obsidianGold,
    ambientEffect: AmbientEffectType.goldDust,
    heroAssetPath: 'assets/themes/obsidian_gold/hero.webp',
    logoAssetPath: 'assets/themes/obsidian_gold/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'Good morning.',
      afternoon: 'Good afternoon.',
      evening: 'Good evening.',
      night: 'Good night.',
    ),
    moodChips: ['Gold Standard', 'Acoustic', 'Evening', 'Focus', 'Classics'],
    hapticPersonality: HapticPersonality.subtleGold,
    microInteraction: SignatureMicroInteraction.goldShimmer,
  );

  // 2. Midnight Jazz [Cosy, dark]
  static const midnightJazz = ThemePack(
    id: 'midnight_jazz',
    displayName: 'Midnight Jazz',
    category: ThemedCategory.cosy,
    brightness: Brightness.dark,
    moodPhrase: 'Warm espresso tones and late-night amber glow',
    background: Color(0xFF0E0A08),
    surface: Color(0xFF1A130F),
    surfaceRaised: Color(0xFF231A14),
    accent: Color(0xFFE28743),
    accentDeep: Color(0xFF9A5A24),
    textPrimary: Color(0xFFF2E6D8),
    textSecondary: Color(0xFFA8978A),
    textDisabled: Color(0xFF6E5E52),
    border: Color(0xFF33261D),
    onAccent: Color(0xFF0E0A08),
    headingFontFamily: 'Playfair Display',
    iconStyle: IconStyleConfig(strokeWidth: 2.2, cornerRounding: 1.0),
    discSkin: DiscSkinType.midnightJazz,
    ambientEffect: AmbientEffectType.driftingSmoke,
    heroAssetPath: 'assets/themes/midnight_jazz/hero.webp',
    logoAssetPath: 'assets/themes/midnight_jazz/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'Morning at the club.',
      afternoon: 'Afternoon groove.',
      evening: 'Evening. Take a seat.',
      night: 'Late night session.',
    ),
    moodChips: ['Smoky', 'Chill', 'Late Night', 'Focus', 'Classics'],
    hapticPersonality: HapticPersonality.vinylCrackle,
    microInteraction: SignatureMicroInteraction.vinylCrackle,
  );

  // 3. Nordic Frost [Calm, dark]
  static const nordicFrost = ThemePack(
    id: 'nordic_frost',
    displayName: 'Nordic Frost',
    category: ThemedCategory.calm,
    brightness: Brightness.dark,
    moodPhrase: 'Glacial cyan needles through quiet arctic mist',
    background: Color(0xFF070B0E),
    surface: Color(0xFF101820),
    surfaceRaised: Color(0xFF17222C),
    accent: Color(0xFF64DFDF),
    accentDeep: Color(0xFF2A8F94),
    textPrimary: Color(0xFFE8F4F6),
    textSecondary: Color(0xFF93A8AE),
    textDisabled: Color(0xFF5A6E75),
    border: Color(0xFF22313A),
    onAccent: Color(0xFF070B0E),
    headingFontFamily: 'Space Grotesk',
    iconStyle: IconStyleConfig(strokeWidth: 1.6, cornerRounding: 0.5),
    discSkin: DiscSkinType.nordicFrost,
    ambientEffect: AmbientEffectType.snowflakes,
    heroAssetPath: 'assets/themes/nordic_frost/hero.webp',
    logoAssetPath: 'assets/themes/nordic_frost/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'Cold morning light.',
      afternoon: 'Quiet afternoon frost.',
      evening: 'Stay calm.',
      night: 'Silent winter night.',
    ),
    moodChips: ['Calm', 'Focus', 'Sleep', 'Morning', 'Walk'],
    hapticPersonality: HapticPersonality.frostMelt,
    microInteraction: SignatureMicroInteraction.frostMelt,
  );

  // 4. Deep Ocean [Calm, dark]
  static const deepOcean = ThemePack(
    id: 'deep_ocean',
    displayName: 'Deep Ocean',
    category: ThemedCategory.calm,
    brightness: Brightness.dark,
    moodPhrase: 'Abyssal depth with bioluminescent ripples',
    background: Color(0xFF04090F),
    surface: Color(0xFF0A1722),
    surfaceRaised: Color(0xFF10202E),
    accent: Color(0xFF00D4E8),
    accentDeep: Color(0xFF00798A),
    textPrimary: Color(0xFFE3F6FA),
    textSecondary: Color(0xFF8FAAB3),
    textDisabled: Color(0xFF566F78),
    border: Color(0xFF16303F),
    onAccent: Color(0xFF04090F),
    headingFontFamily: 'Quicksand',
    iconStyle: IconStyleConfig(strokeWidth: 1.8, cornerRounding: 4.0),
    discSkin: DiscSkinType.deepOcean,
    ambientEffect: AmbientEffectType.waterRipples,
    heroAssetPath: 'assets/themes/deep_ocean/hero.webp',
    logoAssetPath: 'assets/themes/deep_ocean/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'Surface waters rise.',
      afternoon: 'Tidal afternoon wash.',
      evening: 'Dive in.',
      night: 'Abyssal quiet.',
    ),
    moodChips: ['Dive', 'Calm', 'Focus', 'Sleep', 'Flow'],
    hapticPersonality: HapticPersonality.waterRipple,
    microInteraction: SignatureMicroInteraction.waterRipple,
  );

  // 5. 80s Synthwave [Energetic, dark]
  static const synthwave80s = ThemePack(
    id: 'synthwave_80s',
    displayName: '80s Synthwave',
    category: ThemedCategory.energetic,
    brightness: Brightness.dark,
    moodPhrase: 'Outrun neon pink against an endless digital sunset',
    background: Color(0xFF0B0614),
    surface: Color(0xFF160B26),
    surfaceRaised: Color(0xFF1F1135),
    accent: Color(0xFFFF2E93),
    accentDeep: Color(0xFFA3145F),
    secondaryAccent: Color(0xFF00F0FF),
    textPrimary: Color(0xFFF6EAFB),
    textSecondary: Color(0xFFA998BD),
    textDisabled: Color(0xFF6B5882),
    border: Color(0xFF3A1E5C),
    onAccent: Color(0xFFFFFFFF),
    headingFontFamily: 'Orbitron',
    iconStyle: IconStyleConfig(strokeWidth: 2.0, skewAngle: 8.0, glowStrength: 0.8),
    discSkin: DiscSkinType.synthwave80s,
    ambientEffect: AmbientEffectType.perspectiveGrid,
    heroAssetPath: 'assets/themes/synthwave_80s/hero.webp',
    logoAssetPath: 'assets/themes/synthwave_80s/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'Dawn over the grid.',
      afternoon: 'Cruising mid-day neon.',
      evening: 'Welcome back to the grid.',
      night: 'Midnight highway run.',
    ),
    moodChips: ['Synthwave', 'Chill', 'Drive', 'Focus', 'Energetic'],
    hapticPersonality: HapticPersonality.tonearmSweep,
    microInteraction: SignatureMicroInteraction.laserSweep,
  );

  // 6. Vintage Lo-Fi [Cosy, dark]
  static const vintageLofi = ThemePack(
    id: 'vintage_lofi',
    displayName: 'Vintage Lo-Fi',
    category: ThemedCategory.cosy,
    brightness: Brightness.dark,
    moodPhrase: 'Crackling vinyl dust specks and warm honey lamp light',
    background: Color(0xFF1A100B),
    surface: Color(0xFF26170F),
    surfaceRaised: Color(0xFF311E14),
    accent: Color(0xFFD97706),
    accentDeep: Color(0xFF8F4E04),
    textPrimary: Color(0xFFF0E1CF),
    textSecondary: Color(0xFFA89580),
    textDisabled: Color(0xFF706050),
    border: Color(0xFF43291A),
    onAccent: Color(0xFF1A100B),
    headingFontFamily: 'Fredoka',
    iconStyle: IconStyleConfig(strokeWidth: 2.2, isWobbly: true),
    discSkin: DiscSkinType.vintageLofi,
    ambientEffect: AmbientEffectType.filmGrain,
    heroAssetPath: 'assets/themes/vintage_lofi/hero.webp',
    logoAssetPath: 'assets/themes/vintage_lofi/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'Coffee brewing.',
      afternoon: 'Afternoon study tape.',
      evening: 'Pull up a chair.',
      night: 'Tape hiss & midnight rain.',
    ),
    moodChips: ['Lo-Fi', 'Study', 'Relax', 'Focus', 'Sleep'],
    hapticPersonality: HapticPersonality.cassetteClick,
    microInteraction: SignatureMicroInteraction.cassetteClick,
  );

  // 7. Bloodmoon Horror [Scary, dark]
  static const bloodmoonHorror = ThemePack(
    id: 'bloodmoon_horror',
    displayName: 'Bloodmoon Horror',
    category: ThemedCategory.scary,
    brightness: Brightness.dark,
    moodPhrase: 'Moody crimson fog with a heartbeat in the dark',
    background: Color(0xFF0A0506),
    surface: Color(0xFF160A0C),
    surfaceRaised: Color(0xFF1F1013),
    accent: Color(0xFFFF1F3D),
    accentDeep: Color(0xFF8A0F1E),
    textPrimary: Color(0xFFEDE3DC),
    textSecondary: Color(0xFFA18F8C),
    textDisabled: Color(0xFF635250),
    border: Color(0xFF3A171C),
    onAccent: Color(0xFFFFFFFF),
    headingFontFamily: 'Cinzel',
    iconStyle: IconStyleConfig(strokeWidth: 1.5, cornerRounding: 0.0),
    discSkin: DiscSkinType.bloodmoonHorror,
    ambientEffect: AmbientEffectType.creepingFog,
    heroAssetPath: 'assets/themes/bloodmoon_horror/hero.webp',
    logoAssetPath: 'assets/themes/bloodmoon_horror/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'The pale dawn breaks.',
      afternoon: 'Shadows lengthen.',
      evening: 'The night is listening...',
      night: 'Bloodmoon rises.',
    ),
    moodChips: ['Dark', 'Chill', 'Focus', 'Haunt', 'Nocturne'],
    hapticPersonality: HapticPersonality.heartbeat,
    microInteraction: SignatureMicroInteraction.heartbeatBat,
  );

  // 8. Matrix Hacker [Hacker, dark]
  static const matrixHacker = ThemePack(
    id: 'matrix_hacker',
    displayName: 'Matrix Hacker',
    category: ThemedCategory.hacker,
    brightness: Brightness.dark,
    moodPhrase: 'Monochrome green terminal with falling phosphor scanlines',
    background: Color(0xFF000A04),
    surface: Color(0xFF06140A),
    surfaceRaised: Color(0xFF0B1F10),
    accent: Color(0xFF00FF66),
    accentDeep: Color(0xFF0A8F3C),
    textPrimary: Color(0xFFC8FFD9),
    textSecondary: Color(0xFF6FAF86),
    textDisabled: Color(0xFF3B6B4B),
    border: Color(0xFF0F3A1C),
    onAccent: Color(0xFF000A04),
    headingFontFamily: 'JetBrains Mono',
    iconStyle: IconStyleConfig(strokeWidth: 1.8, isPixelated: true),
    discSkin: DiscSkinType.matrixHacker,
    ambientEffect: AmbientEffectType.codeRain,
    heroAssetPath: 'assets/themes/matrix_hacker/hero.webp',
    logoAssetPath: 'assets/themes/matrix_hacker/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'root@soniqo:~\$ boot_am',
      afternoon: 'root@soniqo:~\$ session_active',
      evening: 'root@soniqo:~\$ now_playing',
      night: 'root@soniqo:~\$ daemon_night',
    ),
    moodChips: ['Hacker', 'Focus', 'Chill', 'Study', 'Energetic'],
    hapticPersonality: HapticPersonality.terminalGlitch,
    microInteraction: SignatureMicroInteraction.terminalGlitch,
  );

  // 9. Sweetheart Romance [Love, LIGHT]
  static const sweetheartRomance = ThemePack(
    id: 'sweetheart_romance',
    displayName: 'Sweetheart Romance',
    category: ThemedCategory.love,
    brightness: Brightness.light,
    moodPhrase: 'Soft blush rose petals and gentle heartbeat warmth',
    background: Color(0xFFFFF1F4),
    surface: Color(0xFFFFF8FA),
    surfaceRaised: Color(0xFFFFFFFF),
    accent: Color(0xFFD63A62),
    accentDeep: Color(0xFFA82446),
    secondaryAccent: Color(0xFFB76E79),
    textPrimary: Color(0xFF3A1623),
    textSecondary: Color(0xFF8A5A68),
    textDisabled: Color(0xFFBF96A2),
    border: Color(0xFFF3C6D1),
    onAccent: Color(0xFFFFFFFF),
    headingFontFamily: 'Playfair Display',
    iconStyle: IconStyleConfig(strokeWidth: 1.8, cornerRounding: 3.0, hasHeartAccent: true),
    discSkin: DiscSkinType.sweetheartRomance,
    ambientEffect: AmbientEffectType.risingPetals,
    heroAssetPath: 'assets/themes/sweetheart_romance/hero.webp',
    logoAssetPath: 'assets/themes/sweetheart_romance/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'Morning, sweetheart.',
      afternoon: 'Sunny afternoon with you.',
      evening: 'Hello, lovely.',
      night: 'Sweet dreams tonight.',
    ),
    copyOverrides: ThemeCopyOverrides(
      favoritesTitle: 'Loved',
      emptyFavoritesTitle: 'No loved songs yet',
    ),
    moodChips: ['Romance', 'Chill', 'Relax', 'Mellow', 'Warmth'],
    hapticPersonality: HapticPersonality.heartBurst,
    microInteraction: SignatureMicroInteraction.heartBurst,
  );

  // 10. Platinum Aurora [Premium, dark]
  static const platinumAurora = ThemePack(
    id: 'platinum_aurora',
    displayName: 'Platinum Aurora',
    category: ThemedCategory.premium,
    brightness: Brightness.dark,
    moodPhrase: 'Brushed platinum shifting under a majestic polar aurora',
    background: Color(0xFF07090D),
    surface: Color(0xFF0F1319),
    surfaceRaised: Color(0xFF161C24),
    accent: Color(0xFF7CF2D2),
    accentDeep: Color(0xFF2E9C86),
    secondaryAccent: Color(0xFF6EC8FF),
    textPrimary: Color(0xFFEEF2F7),
    textSecondary: Color(0xFF98A3B3),
    textDisabled: Color(0xFF5D6B7D),
    border: Color(0xFF232C38),
    onAccent: Color(0xFF07090D),
    headingFontFamily: 'Sora',
    iconStyle: IconStyleConfig(strokeWidth: 1.2, hasGradientStroke: true),
    discSkin: DiscSkinType.platinumAurora,
    ambientEffect: AmbientEffectType.auroraRibbons,
    heroAssetPath: 'assets/themes/platinum_aurora/hero.webp',
    logoAssetPath: 'assets/themes/platinum_aurora/logo.png',
    greetings: ThemeGreetingSet(
      morning: 'Dawn over the fjords.',
      afternoon: 'Clear afternoon horizons.',
      evening: 'The sky is clear tonight.',
      night: 'Aurora dance in the night sky.',
    ),
    moodChips: ['Calm', 'Focus', 'Glow', 'Night', 'Drive'],
    hapticPersonality: HapticPersonality.auroraRipple,
    microInteraction: SignatureMicroInteraction.auroraShimmer,
  );

  /// All 10 registered ThemePacks.
  static const List<ThemePack> all = [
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

  /// Finds a pack by its unique ID with fallback to Obsidian Gold.
  static ThemePack byId(String id) {
    return all.firstWhere(
      (pack) => pack.id.toLowerCase() == id.toLowerCase(),
      orElse: () => obsidianGold,
    );
  }
}
