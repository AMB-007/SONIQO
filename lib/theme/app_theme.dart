import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme_manager.dart';
import 'themed_worlds.dart';

/// Design tokens conforming to the SONIQO Obsidian Hi-Fi Design System.
/// Serves as the compile-time token catalog and fallback defaults.
/// Dynamic screen rendering resolves through [SoniqoTheme] via `context.soniqo`.
class AppColors {
  AppColors._();

  // Dark Theme Tokens (Obsidian Hi-Fi Default)
  static const Color background = Color(0xFF09090A); // #09090A deep obsidian
  static const Color surface = Color(0xFF141416); // #141416 glass cards
  static const Color surfaceRaised = Color(0xFF1B1B1E); // #1B1B1E
  static const Color divider = Color(0xFF2A2A2E); // #2A2A2E
  static const Color accent = Color(0xFFD4AF6A); // #D4AF6A champagne gold
  static const Color accentDeep = Color(0xFF8C6B3F); // #8C6B3F bronze
  static const Color accentContainer = Color(0xFF2A2216); // #2A2216
  static const Color onAccent = Color(0xFF0B0905); // #0B0905
  static const Color textPrimary = Color(0xFFF4EFE6); // #F4EFE6 warm ivory
  static const Color textSecondary = Color(0xFFA39C90); // #A39C90
  static const Color textDisabled = Color(0xFF6A655C); // #6A655C
  static const Color error = Color(0xFFFF6B81); // #FF6B81 destructive actions only
  static const Color success = Color(0xFF4ADE80);
  static const Color warning = Color(0xFFFBBF24);
  static const Color goldHairline = Color(0x33D4AF6A); // ~20% opacity gold border

  // Backward compatibility aliases for existing views & widgets
  static const Color primaryBackground = background;
  static const Color secondaryBackground = surface;
  static const Color primarySurface = surface;
  static const Color elevatedSurface = surfaceRaised;
  static const Color secondaryElevatedSurface = Color(0xFF222226);
  static const Color secondarySurface = Color(0xFF222226);

  static const Color primaryText = textPrimary;
  static const Color porcelain = textPrimary;
  static const Color secondaryText = textSecondary;
  static const Color mutedText = textSecondary;

  static const Color silver = accent;
  static const Color softSilver = accent;
  static const Color darkSilver = accentDeep;
  static const Color mutedSilver = accentDeep;

  static const Color subtleBorder = divider;

  // Grayscale aliases
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color pureBlack = Color(0xFF000000);
  static const Color grey12 = Color(0xFF121214);
  static const Color grey1A = Color(0xFF1A1A1A);
  static const Color grey24 = Color(0xFF242424);
  static const Color grey33 = Color(0xFF333333);
  static const Color grey66 = Color(0xFF666666);
  static const Color grey88 = Color(0xFF88888E);
  static const Color greyB3 = Color(0xFFB3B3B3);
  static const Color greyD9 = Color(0xFFD9D9D9);
  static const Color greyF5 = Color(0xFFF5F5F7);

  /// Generates a deterministic, vibrant avatar color for an artist based on their name hash.
  static Color deterministicColor(String name) {
    const palette = [
      Color(0xFF2EC4B6),
      Color(0xFF20C997),
      Color(0xFF0EA5E9),
      Color(0xFFFF922B),
      Color(0xFFF06595),
      Color(0xFF10B981),
      Color(0xFF38D9A9),
      Color(0xFFFF6B6B),
    ];
    final hash = name.codeUnits.fold(0, (acc, c) => acc + c);
    return palette[hash.abs() % palette.length];
  }

  /// Extracts readable uppercase 1-2 letter initials from a name.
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

/// Centralized spatial scale strictly based on an 8px grid (8, 16, 24, 32).
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
  static const double screenMargin = 16.0;
}

/// Centralized corner radius tokens (16-20px for modern cards).
class AppRadius {
  AppRadius._();

  static const double xs = 6.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double card = 16.0;
  static const double lg = 18.0;
  static const double xl = 20.0;
  static const double dialog = 16.0;
  static const double bottomSheet = 24.0;
}

/// Motion timings for subtle, rhythmic micro-interactions.
class AppMotion {
  AppMotion._();

  static const Duration micro = Duration(milliseconds: 140);
  static const Duration standard = Duration(milliseconds: 240);
  static const Duration expressive = Duration(milliseconds: 340);

  static const Curve defaultCurve = Curves.easeOutCubic;
  static const Curve smooth = Curves.easeInOutCubic;
}

/// Strict typography scale adhering to the active ThemePack:
/// Heading font for titles, album names & big numerals.
/// Inter clean sans for body, captions, labels, with offline Noto Sans Malayalam fallback.
class AppTypography {
  AppTypography._();

  static const String serifFont = 'Fraunces';
  static const String bodyFont = 'Inter';

  static const List<String> fontFallbacks = [
    'Noto Sans Malayalam',
    'Roboto',
    'sans-serif',
  ];

  static double get headingLetterSpacing {
    final packId = ThemeManager.instance.activePack.id;
    if (packId == 'synthwave_80s') return 1.8;
    if (packId == 'bloodmoon_horror') return 1.2;
    if (packId == 'matrix_hacker') return -0.4;
    if (packId == 'nordic_frost') return -0.4;
    return -0.3;
  }

  static FontStyle get headingFontStyle {
    return ThemeManager.instance.activePack.id == 'sweetheart_romance'
        ? FontStyle.italic
        : FontStyle.normal;
  }

  static TextStyle get display => TextStyle(
    fontFamily: ThemeManager.instance.activePack.headingFontFamily,
    fontStyle: headingFontStyle,
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: headingLetterSpacing,
    height: 1.2,
    fontFamilyFallback: fontFallbacks,
  );

  static TextStyle get titleLarge => TextStyle(
    fontFamily: ThemeManager.instance.activePack.headingFontFamily,
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.25,
    fontFamilyFallback: fontFallbacks,
  );

  static TextStyle get titleMedium => TextStyle(
    fontFamily: ThemeManager.instance.activePack.headingFontFamily,
    color: AppColors.textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.3,
    fontFamilyFallback: fontFallbacks,
  );

  static TextStyle get body => TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    fontFamilyFallback: fontFallbacks,
  );

  static TextStyle get secondary => TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textSecondary,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    fontFamilyFallback: fontFallbacks,
  );

  static TextStyle get caption => TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textDisabled,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    fontFamilyFallback: fontFallbacks,
  );

  // Backward compatibility aliases
  static TextStyle get largeHeading => display;
  static TextStyle get screenHeading => titleLarge;
  static TextStyle get sectionHeading => titleMedium;
  static TextStyle get songTitle => TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textPrimary,
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    fontFamilyFallback: fontFallbacks,
  );
  static TextStyle get smallLabel => caption;

  /// Tabular numeral styling for continuous playback counters and time durations.
  static TextStyle get durationNumbers => TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textSecondary,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    fontFeatures: const [FontFeature.tabularFigures()],
    fontFamilyFallback: fontFallbacks,
  );

  /// Outlined or prominent accent numbers for ranked sections
  static TextStyle get rankedNumber => TextStyle(
    fontFamily: ThemeManager.instance.activePack.headingFontFamily,
    color: AppColors.accent,
    fontSize: 26,
    fontWeight: FontWeight.w800,
    fontFamilyFallback: fontFallbacks,
  );
}

/// Complete application theme definitions for Dark and Light modes.
class AppTheme {
  AppTheme._();

  static ThemeData themeForWorld(ThemedWorld world) {
    return themeForPack(ThemePacks.byId(world.id), ThemeManager.instance.skinLevel);
  }

  static ThemeData themeForPack(ThemePack pack, [SkinLevel skinLevel = SkinLevel.fullWorld]) {
    final isDark = pack.isDark;
    final brightness = pack.brightness;

    final systemOverlay = isDark
        ? const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.light,
          )
        : const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: pack.background,
      canvasColor: pack.background,
      cardColor: pack.surfaceRaised,
      dividerColor: pack.border,
      splashFactory: InkRipple.splashFactory,
      fontFamily: pack.bodyFontFamily,
      fontFamilyFallback: AppTypography.fontFallbacks,
      extensions: [
        SoniqoTheme.fromPack(pack, skinLevel),
      ],
      textTheme: buildTextTheme(pack),
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: pack.accent,
        onPrimary: pack.onAccent,
        primaryContainer: pack.accentDeep,
        onPrimaryContainer: pack.textPrimary,
        secondary: pack.accent,
        onSecondary: pack.onAccent,
        secondaryContainer: pack.surfaceRaised,
        onSecondaryContainer: pack.textPrimary,
        tertiary: pack.secondaryAccent ?? pack.accent,
        onTertiary: pack.onAccent,
        tertiaryContainer: pack.surfaceRaised,
        onTertiaryContainer: pack.textPrimary,
        surface: pack.surface,
        onSurface: pack.textPrimary,
        surfaceContainerLowest: pack.background,
        surfaceContainerLow: pack.surface,
        surfaceContainer: pack.surface,
        surfaceContainerHigh: pack.surfaceRaised,
        surfaceContainerHighest: pack.surfaceRaised,
        onSurfaceVariant: pack.textSecondary,
        outline: pack.border,
        outlineVariant: pack.border,
        shadow: isDark ? const Color(0xFF000000) : const Color(0x1A000000),
        scrim: isDark ? const Color(0xFF000000) : const Color(0x33000000),
        inverseSurface: pack.textPrimary,
        onInverseSurface: pack.background,
        inversePrimary: pack.textSecondary,
        error: const Color(0xFFFF6B81),
        onError: Colors.white,
        errorContainer: const Color(0xFF3B151C),
        onErrorContainer: const Color(0xFFFF6B81),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: pack.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: systemOverlay,
        iconTheme: IconThemeData(color: pack.textPrimary, size: 22),
        titleTextStyle: AppTypography.titleLarge.copyWith(
          color: pack.textPrimary,
          fontFamily: pack.headingFontFamily,
        ),
      ),
      iconTheme: IconThemeData(
        color: pack.textPrimary,
        size: 22,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: pack.accent,
        inactiveTrackColor: pack.surfaceRaised,
        thumbColor: pack.accent,
        overlayColor: pack.accent.withValues(alpha: 0.15),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        trackHeight: 3,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return pack.onAccent;
          }
          return pack.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return pack.accent;
          }
          return pack.surfaceRaised;
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: pack.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
          side: BorderSide(color: pack.border, width: 1.0),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: pack.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.bottomSheet)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: pack.surfaceRaised,
        contentTextStyle: TextStyle(color: pack.textPrimary, fontFamily: pack.bodyFontFamily),
        actionTextColor: pack.accent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: pack.border, width: 1.0),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: pack.surfaceRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: pack.border, width: 1.0),
        ),
        textStyle: TextStyle(color: pack.textPrimary, fontSize: 12, fontFamily: pack.bodyFontFamily),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: pack.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: pack.border, width: 1.0),
        ),
        textStyle: TextStyle(color: pack.textPrimary, fontFamily: pack.bodyFontFamily),
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.all(pack.accent.withAlpha(120)),
        radius: const Radius.circular(8),
        thickness: WidgetStateProperty.all(4),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: pack.accent,
        selectionColor: pack.accent.withAlpha(80),
        selectionHandleColor: pack.accent,
      ),
    );
  }

  /// Builds the authoritative TextTheme dynamically for the active ThemePack,
  /// ensuring heading styles consume [pack.headingFontFamily] and body styles consume [pack.bodyFontFamily]
  /// with [AppTypography.fontFallbacks] for Malayalam rendering across all themes.
  static TextTheme buildTextTheme(ThemePack pack) {
    final headingFont = pack.headingFontFamily;
    final bodyFont = pack.bodyFontFamily;
    const fallbacks = AppTypography.fontFallbacks;

    final double headingTracking = (pack.id == 'synthwave_80s')
        ? 1.8
        : (pack.id == 'bloodmoon_horror')
            ? 1.2
            : (pack.id == 'matrix_hacker')
                ? -0.4
                : (pack.id == 'nordic_frost')
                    ? -0.4
                    : -0.3;

    final fontStyle = (pack.id == 'sweetheart_romance')
        ? FontStyle.italic
        : FontStyle.normal;

    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: headingFont,
        fontStyle: fontStyle,
        color: pack.textPrimary,
        fontSize: 34,
        fontWeight: FontWeight.w800,
        letterSpacing: headingTracking,
        fontFamilyFallback: fallbacks,
      ),
      displayMedium: TextStyle(
        fontFamily: headingFont,
        fontStyle: fontStyle,
        color: pack.textPrimary,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        letterSpacing: headingTracking,
        fontFamilyFallback: fallbacks,
      ),
      displaySmall: TextStyle(
        fontFamily: headingFont,
        fontStyle: fontStyle,
        color: pack.textPrimary,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: headingTracking,
        fontFamilyFallback: fallbacks,
      ),
      headlineLarge: TextStyle(
        fontFamily: headingFont,
        fontStyle: fontStyle,
        color: pack.textPrimary,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: headingTracking,
        fontFamilyFallback: fallbacks,
      ),
      headlineMedium: TextStyle(
        fontFamily: headingFont,
        fontStyle: fontStyle,
        color: pack.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: headingTracking,
        fontFamilyFallback: fallbacks,
      ),
      headlineSmall: TextStyle(
        fontFamily: headingFont,
        fontStyle: fontStyle,
        color: pack.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: headingTracking,
        fontFamilyFallback: fallbacks,
      ),
      titleLarge: TextStyle(
        fontFamily: headingFont,
        fontStyle: fontStyle,
        color: pack.textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: headingTracking * 0.8,
        fontFamilyFallback: fallbacks,
      ),
      titleMedium: TextStyle(
        fontFamily: headingFont,
        fontStyle: fontStyle,
        color: pack.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: headingTracking * 0.6,
        fontFamilyFallback: fallbacks,
      ),
      titleSmall: TextStyle(
        fontFamily: headingFont,
        fontStyle: fontStyle,
        color: pack.textPrimary,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        fontFamilyFallback: fallbacks,
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFont,
        color: pack.textPrimary,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.1,
        fontFamilyFallback: fallbacks,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFont,
        color: pack.textPrimary,
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.1,
        fontFamilyFallback: fallbacks,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFont,
        color: pack.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        fontFamilyFallback: fallbacks,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFont,
        color: pack.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        fontFamilyFallback: fallbacks,
      ),
      labelMedium: TextStyle(
        fontFamily: bodyFont,
        color: pack.textSecondary,
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
        fontFamilyFallback: fallbacks,
      ),
      labelSmall: TextStyle(
        fontFamily: bodyFont,
        color: pack.textDisabled,
        fontSize: 10.5,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.2,
        fontFamilyFallback: fallbacks,
      ),
    );
  }
}
