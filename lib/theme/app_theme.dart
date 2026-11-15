import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme_manager.dart';

/// Supported appearances in the SONIQO MONO design system.
/// Both appearances are strictly greyscale (R=G=B) with zero accent colors.
enum MonoAppearance {
  black,
  white,
  system;

  String get displayName {
    switch (this) {
      case MonoAppearance.black:
        return 'Black';
      case MonoAppearance.white:
        return 'White';
      case MonoAppearance.system:
        return 'Follow system';
    }
  }

  bool isDark(Brightness systemBrightness) {
    switch (this) {
      case MonoAppearance.black:
        return true;
      case MonoAppearance.white:
        return false;
      case MonoAppearance.system:
        return systemBrightness == Brightness.dark;
    }
  }
}

/// Strict greyscale color tokens for SONIQO MONO.
/// Every token is strictly greyscale where red == green == blue.
class MonoTokens {
  MonoTokens._();

  // ---------------------------------------------------------------------------
  // BLACK APPEARANCE TOKENS (Default, Pure #000000 background)
  // ---------------------------------------------------------------------------
  static const Color blackBackground = Color(0xFF000000); // #000000 pure black
  static const Color blackSurface = Color(0xFF0A0A0A); // #0A0A0A surface
  static const Color blackRaised = Color(0xFF121212); // #121212 raised card/deck
  static const Color blackHairline = Color(0xFF2A2A2A); // #2A2A2A hairline border / divider
  static const Color blackTextPrimary = Color(0xFFFFFFFF); // #FFFFFF text primary
  static const Color blackTextSecondary = Color(0xFFA8A8A8); // #A8A8A8 text secondary
  static const Color blackTextTertiary = Color(0xFF6E6E6E); // #6E6E6E text tertiary
  static const Color blackDisabled = Color(0xFF444444); // #444444 disabled
  static const Color blackInverse = Color(0xFFFFFFFF); // #FFFFFF fill inverse
  static const Color blackOnInverse = Color(0xFF000000); // #000000 on inverse

  // ---------------------------------------------------------------------------
  // WHITE APPEARANCE TOKENS (Pure #FFFFFF background)
  // ---------------------------------------------------------------------------
  static const Color whiteBackground = Color(0xFFFFFFFF); // #FFFFFF pure white
  static const Color whiteSurface = Color(0xFFF5F5F5); // #F5F5F5 surface
  static const Color whiteRaised = Color(0xFFEDEDED); // #EDEDED raised card/deck
  static const Color whiteHairline = Color(0xFFD6D6D6); // #D6D6D6 hairline border / divider
  static const Color whiteTextPrimary = Color(0xFF000000); // #000000 text primary
  static const Color whiteTextSecondary = Color(0xFF5A5A5A); // #5A5A5A text secondary
  static const Color whiteTextTertiary = Color(0xFF8C8C8C); // #8C8C8C text tertiary
  static const Color whiteDisabled = Color(0xFFBDBDBD); // #BDBDBD disabled
  static const Color whiteInverse = Color(0xFF000000); // #000000 fill inverse
  static const Color whiteOnInverse = Color(0xFFFFFFFF); // #FFFFFF on inverse

  /// Validates that a color satisfies the strict greyscale requirement (R == G == B).
  static bool isGreyscale(Color c) {
    final r = (c.r * 255.0).round();
    final g = (c.g * 255.0).round();
    final b = (c.b * 255.0).round();
    return r == g && g == b;
  }

  /// List of all defined UI color tokens for unit test verification.
  static const List<Color> allTokens = [
    blackBackground,
    blackSurface,
    blackRaised,
    blackHairline,
    blackTextPrimary,
    blackTextSecondary,
    blackTextTertiary,
    blackDisabled,
    blackInverse,
    blackOnInverse,
    whiteBackground,
    whiteSurface,
    whiteRaised,
    whiteHairline,
    whiteTextPrimary,
    whiteTextSecondary,
    whiteTextTertiary,
    whiteDisabled,
    whiteInverse,
    whiteOnInverse,
  ];
}

/// Backwards compatibility compile-time tokens mapped strictly to SONIQO MONO greyscale.
class AppColors {
  AppColors._();

  static const Color background = MonoTokens.blackBackground;
  static const Color surface = MonoTokens.blackSurface;
  static const Color surfaceRaised = MonoTokens.blackRaised;
  static const Color divider = MonoTokens.blackHairline;
  static const Color hairline = MonoTokens.blackHairline;

  // No accent color: state expressed by inversion (#FFFFFF on black, #000000 on white)
  static const Color accent = MonoTokens.blackInverse;
  static const Color onAccent = MonoTokens.blackOnInverse;
  static const Color accentDeep = MonoTokens.blackTextTertiary;
  static const Color accentContainer = MonoTokens.blackRaised;

  static const Color textPrimary = MonoTokens.blackTextPrimary;
  static const Color textSecondary = MonoTokens.blackTextSecondary;
  static const Color textTertiary = MonoTokens.blackTextTertiary;
  static const Color textDisabled = MonoTokens.blackDisabled;

  // Inverted destructive: no red, represented by high-contrast outline & confirmation
  static const Color error = MonoTokens.blackTextPrimary;
  static const Color success = MonoTokens.blackTextPrimary;
  static const Color warning = MonoTokens.blackTextSecondary;

  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color pureBlack = Color(0xFF000000);

  // Legacy aliases
  static const Color primaryBackground = background;
  static const Color secondaryBackground = surface;
  static const Color primarySurface = surface;
  static const Color elevatedSurface = surfaceRaised;
  static const Color primaryText = textPrimary;
  static const Color secondaryText = textSecondary;
  static const Color mutedText = textSecondary;
  static const Color subtleBorder = divider;

  // Strict greyscale aliases mapping legacy names
  static const Color silver = MonoTokens.blackTextSecondary;
  static const Color softSilver = MonoTokens.blackTextSecondary;
  static const Color darkSilver = MonoTokens.blackTextTertiary;
  static const Color mutedSilver = MonoTokens.blackTextTertiary;
  static const Color porcelain = MonoTokens.blackTextPrimary;
  static const Color grey12 = Color(0xFF121212);
  static const Color grey1A = Color(0xFF1A1A1A);
  static const Color grey24 = Color(0xFF242424);
  static const Color grey33 = Color(0xFF333333);
  static const Color grey66 = Color(0xFF666666);
  static const Color grey88 = Color(0xFF888888);
  static const Color greyB3 = Color(0xFFB3B3B3);
  static const Color greyD9 = Color(0xFFD9D9D9);
  static const Color greyF5 = Color(0xFFF5F5F5);

  static Color deterministicColor(String name) => MonoTokens.blackTextSecondary;
  static String initials(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return '?';
    final parts = clean.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return clean.substring(0, clean.length >= 2 ? 2 : 1).toUpperCase();
  }
}

/// Spatial 4dp grid system.
class AppSpacing {
  AppSpacing._();

  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
}

/// Sharp geometry tokens: 0dp sharp rectangles everywhere.
/// Exactly ONE circular element in the whole app: the Play/Pause button.
class AppRadius {
  AppRadius._();

  static const double zero = 0.0;
  static const double card = 0.0;
  static const double dialog = 0.0;
  static const double bottomSheet = 0.0;
  static const double button = 0.0;
  static const double chip = 0.0;
  static const double artwork = 0.0;
  static const double pill = 0.0;

  // The ONLY circle in the app:
  static const double playPauseCircle = 999.0;
}

/// Typography system:
/// - Display serif: Fraunces (screen titles, Now Playing track title)
/// - UI grotesk: Inter (body, buttons, controls, slightly tight tracking)
/// - Tabular monospace: JetBrains Mono (positions, durations, counts, bitrates, dB, section labels)
/// - Malayalam fallback: Noto Sans Malayalam
class AppTypography {
  AppTypography._();

  static const String displayFont = 'Fraunces';
  static const String groteskFont = 'Inter';
  static const String monoFont = 'JetBrains Mono';

  static const List<String> fontFallbacks = [
    'Noto Sans Malayalam',
  ];

  static const TextStyle displayLarge = TextStyle(
    fontFamily: displayFont,
    fontSize: 32.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamily: displayFont,
    fontSize: 26.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: displayFont,
    fontSize: 20.0,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamily: groteskFont,
    fontSize: 16.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle titleSmall = TextStyle(
    fontFamily: groteskFont,
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: groteskFont,
    fontSize: 15.0,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.1,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: groteskFont,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.1,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: groteskFont,
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    letterSpacing: 0.0,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle monoLarge = TextStyle(
    fontFamily: monoFont,
    fontSize: 16.0,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.0,
    fontFeatures: [FontFeature.tabularFigures()],
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle monoMedium = TextStyle(
    fontFamily: monoFont,
    fontSize: 13.0,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.0,
    fontFeatures: [FontFeature.tabularFigures()],
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle monoSmall = TextStyle(
    fontFamily: monoFont,
    fontSize: 11.0,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
    fontFeatures: [FontFeature.tabularFigures()],
    fontFamilyFallback: fontFallbacks,
  );

  /// Signature section label: small uppercase mono with letter spacing.
  static const TextStyle sectionHeader = TextStyle(
    fontFamily: monoFont,
    fontSize: 11.0,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.5,
    fontFamilyFallback: fontFallbacks,
  );

  // Aliases for legacy screens
  static const TextStyle screenHeading = titleLarge;
  static const TextStyle sectionHeading = sectionHeader;
}

/// Compatibility enum for legacy tests and references.
enum SkinLevel {
  minimal,
  fullWorld;

  bool get isMinimal => true;
  bool get isFullWorld => false;
}

/// ThemeExtension exposing the reactive SONIQO MONO tokens down the widget tree.
/// Access with `context.soniqo.background`, `context.soniqo.textPrimary`, etc.
class SoniqoTheme extends ThemeExtension<SoniqoTheme> {
  final bool isDark;
  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textDisabled;
  final Color inverse;
  final Color onInverse;

  // Compatibility getters mapping to greyscale tokens
  Color get accent => inverse;
  Color get onAccent => onInverse;
  Color get accentDeep => textTertiary;
  Color get accentContainer => surfaceRaised;
  Color get secondaryAccent => textSecondary;
  bool get isLight => !isDark;

  String get headingFont => AppTypography.displayFont;
  String get bodyFont => AppTypography.groteskFont;
  String get monoFont => AppTypography.monoFont;

  const SoniqoTheme({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textDisabled,
    required this.inverse,
    required this.onInverse,
  });

  factory SoniqoTheme.black() {
    return const SoniqoTheme(
      isDark: true,
      background: MonoTokens.blackBackground,
      surface: MonoTokens.blackSurface,
      surfaceRaised: MonoTokens.blackRaised,
      border: MonoTokens.blackHairline,
      textPrimary: MonoTokens.blackTextPrimary,
      textSecondary: MonoTokens.blackTextSecondary,
      textTertiary: MonoTokens.blackTextTertiary,
      textDisabled: MonoTokens.blackDisabled,
      inverse: MonoTokens.blackInverse,
      onInverse: MonoTokens.blackOnInverse,
    );
  }

  factory SoniqoTheme.white() {
    return const SoniqoTheme(
      isDark: false,
      background: MonoTokens.whiteBackground,
      surface: MonoTokens.whiteSurface,
      surfaceRaised: MonoTokens.whiteRaised,
      border: MonoTokens.whiteHairline,
      textPrimary: MonoTokens.whiteTextPrimary,
      textSecondary: MonoTokens.whiteTextSecondary,
      textTertiary: MonoTokens.whiteTextTertiary,
      textDisabled: MonoTokens.whiteDisabled,
      inverse: MonoTokens.whiteInverse,
      onInverse: MonoTokens.whiteOnInverse,
    );
  }

  factory SoniqoTheme.forAppearance(MonoAppearance appearance, {required Brightness systemBrightness}) {
    final isDark = appearance.isDark(systemBrightness);
    return isDark ? SoniqoTheme.black() : SoniqoTheme.white();
  }

  static SoniqoTheme get fallback => SoniqoTheme.black();

  /// Compatibility factory for legacy tests
  static SoniqoTheme fromPack([dynamic pack, dynamic skinLevel]) => SoniqoTheme.black();

  @override
  SoniqoTheme copyWith({
    bool? isDark,
    Color? background,
    Color? surface,
    Color? surfaceRaised,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textDisabled,
    Color? inverse,
    Color? onInverse,
  }) {
    return SoniqoTheme(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textDisabled: textDisabled ?? this.textDisabled,
      inverse: inverse ?? this.inverse,
      onInverse: onInverse ?? this.onInverse,
    );
  }

  @override
  SoniqoTheme lerp(ThemeExtension<SoniqoTheme>? other, double t) {
    if (other is! SoniqoTheme) return this;
    return SoniqoTheme(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t) ?? background,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t) ?? surfaceRaised,
      border: Color.lerp(border, other.border, t) ?? border,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t) ?? textPrimary,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t) ?? textSecondary,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t) ?? textTertiary,
      textDisabled: Color.lerp(textDisabled, other.textDisabled, t) ?? textDisabled,
      inverse: Color.lerp(inverse, other.inverse, t) ?? inverse,
      onInverse: Color.lerp(onInverse, other.onInverse, t) ?? onInverse,
    );
  }
}

/// Convenience extension allowing any widget to access `context.soniqo`.
extension SoniqoThemeX on BuildContext {
  SoniqoTheme get soniqo {
    final ext = Theme.of(this).extension<SoniqoTheme>();
    if (ext != null) return ext;
    return ThemeManager.instance.activeTheme;
  }
}

/// Unified Material 3 ThemeData builder for SONIQO MONO.
class AppTheme {
  AppTheme._();

  static ThemeData themeForAppearance(
    MonoAppearance appearance, {
    Brightness systemBrightness = Brightness.dark,
  }) {
    final isDark = appearance.isDark(systemBrightness);
    final mono = isDark ? SoniqoTheme.black() : SoniqoTheme.white();
    final brightness = isDark ? Brightness.dark : Brightness.light;

    final systemOverlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: mono.background,
      canvasColor: mono.background,
      cardColor: mono.surfaceRaised,
      dividerColor: mono.border,
      splashFactory: NoSplash.splashFactory, // Instant feedback without blurry ripple glow
      highlightColor: mono.inverse.withAlpha(25),
      fontFamily: AppTypography.groteskFont,
      fontFamilyFallback: AppTypography.fontFallbacks,
      extensions: [mono],
      textTheme: buildTextTheme(mono),
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: mono.inverse,
        onPrimary: mono.onInverse,
        primaryContainer: mono.surfaceRaised,
        onPrimaryContainer: mono.textPrimary,
        secondary: mono.inverse,
        onSecondary: mono.onInverse,
        secondaryContainer: mono.surfaceRaised,
        onSecondaryContainer: mono.textPrimary,
        tertiary: mono.textSecondary,
        onTertiary: mono.onInverse,
        tertiaryContainer: mono.surfaceRaised,
        onTertiaryContainer: mono.textPrimary,
        surface: mono.surface,
        onSurface: mono.textPrimary,
        surfaceContainerLowest: mono.background,
        surfaceContainerLow: mono.surface,
        surfaceContainer: mono.surface,
        surfaceContainerHigh: mono.surfaceRaised,
        surfaceContainerHighest: mono.surfaceRaised,
        onSurfaceVariant: mono.textSecondary,
        outline: mono.border,
        outlineVariant: mono.border,
        shadow: Colors.transparent, // No shadows
        scrim: isDark ? const Color(0x99000000) : const Color(0x66000000),
        inverseSurface: mono.textPrimary,
        onInverseSurface: mono.background,
        inversePrimary: mono.textSecondary,
        error: mono.textPrimary,
        onError: mono.background,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: mono.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: systemOverlay,
        iconTheme: IconThemeData(color: mono.textPrimary, size: 22),
        titleTextStyle: AppTypography.titleLarge.copyWith(color: mono.textPrimary),
      ),
      iconTheme: IconThemeData(
        color: mono.textPrimary,
        size: 22,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: mono.textPrimary,
        inactiveTrackColor: mono.textTertiary,
        thumbColor: mono.inverse,
        overlayColor: Colors.transparent,
        thumbShape: const RectangularSliderThumbShape(),
        trackHeight: 2,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return mono.onInverse;
          }
          return mono.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return mono.inverse;
          }
          return mono.surfaceRaised;
        }),
        trackOutlineColor: WidgetStateProperty.all(mono.border),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: mono.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: mono.border, width: 1.0),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: mono.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: mono.border, width: 1.0),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: mono.surfaceRaised,
        contentTextStyle: TextStyle(
          color: mono.textPrimary,
          fontFamily: AppTypography.groteskFont,
          fontFamilyFallback: AppTypography.fontFallbacks,
        ),
        actionTextColor: mono.inverse,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: mono.border, width: 1.0),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: mono.surfaceRaised,
          borderRadius: BorderRadius.zero,
          border: Border.all(color: mono.border, width: 1.0),
        ),
        textStyle: TextStyle(
          color: mono.textPrimary,
          fontSize: 12,
          fontFamily: AppTypography.monoFont,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: mono.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: mono.border, width: 1.0),
        ),
        textStyle: TextStyle(color: mono.textPrimary, fontFamily: AppTypography.groteskFont),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(mono.textTertiary),
        radius: Radius.zero,
        thickness: WidgetStateProperty.all(2),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: mono.textPrimary,
        selectionColor: mono.textTertiary.withAlpha(90),
        selectionHandleColor: mono.textPrimary,
      ),
    );
  }

  static TextTheme buildTextTheme(SoniqoTheme mono) {
    const fallbacks = AppTypography.fontFallbacks;

    return TextTheme(
      displayLarge: AppTypography.displayLarge.copyWith(color: mono.textPrimary),
      displayMedium: AppTypography.displayMedium.copyWith(color: mono.textPrimary),
      displaySmall: AppTypography.displayMedium.copyWith(color: mono.textPrimary, fontSize: 22.0),
      headlineLarge: AppTypography.titleLarge.copyWith(color: mono.textPrimary, fontSize: 22.0),
      headlineMedium: AppTypography.titleLarge.copyWith(color: mono.textPrimary, fontSize: 20.0),
      headlineSmall: AppTypography.titleLarge.copyWith(color: mono.textPrimary, fontSize: 18.0),
      titleLarge: AppTypography.titleLarge.copyWith(color: mono.textPrimary),
      titleMedium: AppTypography.titleMedium.copyWith(color: mono.textPrimary),
      titleSmall: AppTypography.titleSmall.copyWith(color: mono.textPrimary),
      bodyLarge: AppTypography.bodyLarge.copyWith(color: mono.textPrimary),
      bodyMedium: AppTypography.bodyMedium.copyWith(color: mono.textPrimary),
      bodySmall: AppTypography.bodySmall.copyWith(color: mono.textSecondary),
      labelLarge: TextStyle(
        fontFamily: AppTypography.groteskFont,
        color: mono.textPrimary,
        fontSize: 13.0,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        fontFamilyFallback: fallbacks,
      ),
      labelMedium: TextStyle(
        fontFamily: AppTypography.monoFont,
        color: mono.textSecondary,
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        fontFamilyFallback: fallbacks,
      ),
      labelSmall: TextStyle(
        fontFamily: AppTypography.monoFont,
        color: mono.textDisabled,
        fontSize: 10.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        fontFamilyFallback: fallbacks,
      ),
    );
  }

  /// Compatibility builder for legacy tests
  static ThemeData themeForPack([dynamic pack, dynamic skinLevel]) =>
      themeForAppearance(MonoAppearance.black);
}

/// Compatibility shim for legacy tests and references
class ThemePacks {
  static final List<ShimThemePack> all = [
    ShimThemePack('obsidian_gold', 'Obsidian Gold'),
    ShimThemePack('nordic_frost', 'Nordic Frost'),
  ];
  static ShimThemePack get defaultPack => all.first;
  static ShimThemePack get obsidianGold => all.first;
  static ShimThemePack byId(String id) => all.first;
}

class ShimThemePack {
  final String id;
  final String displayName;
  final Color background = MonoTokens.blackBackground;
  final Color surface = MonoTokens.blackSurface;
  final Color accent = MonoTokens.blackInverse;
  final Color textPrimary = MonoTokens.blackTextPrimary;
  final dynamic kit;

  ShimThemePack(this.id, this.displayName) : kit = const ShimKit('obsidian_gold');
}

class ShimKit {
  final String id;
  const ShimKit(this.id);
}

/// Rectangular thumb shape for sliders conforming to the 0dp sharp geometry of SONIQO MONO.
class RectangularSliderThumbShape extends SliderComponentShape {
  final double width;
  final double height;

  const RectangularSliderThumbShape({
    this.width = 10.0,
    this.height = 16.0,
  });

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
