import 'package:flutter/material.dart';
import 'theme_manager.dart';
import 'themed_worlds.dart';

/// Design tokens conforming to the SONIQO Obsidian Hi-Fi Design System.
/// Dark palette with champagne gold (#D4AF6A) & bronze (#8C6B3F) on obsidian (#09090A).
class AppColors {
  AppColors._();

  // Dark Theme Tokens (Obsidian Hi-Fi)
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

  // Light Theme Tokens (Warm paper & bronze)
  static const Color lightBackground = Color(0xFFF9F7F4);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceRaised = Color(0xFFEFECE6);
  static const Color lightDivider = Color(0xFFDFD9CE);
  static const Color lightTextPrimary = Color(0xFF1F1C18);
  static const Color lightTextSecondary = Color(0xFF6E685E);
  static const Color lightTextDisabled = Color(0xFFA39C90);
  static const Color lightAccent = Color(0xFF8C6B3F);
  static const Color lightAccentContainer = Color(0xFFF2E9DA);
  static const Color lightOnAccent = Color(0xFFFFFFFF);
  static const Color lightError = Color(0xFFE03131);

  // Backward compatibility aliases for existing views & widgets
  static const Color primaryBackground = background;
  static const Color secondaryBackground = surface;
  static const Color primarySurface = surface;
  static const Color elevatedSurface = surfaceRaised;
  static const Color secondaryElevatedSurface = Color(0xFF222226);
  static const Color secondarySurface = surfaceRaised;

  static const Color primaryText = textPrimary;
  static const Color porcelain = textPrimary;
  static const Color secondaryText = textSecondary;
  static const Color mutedText = textDisabled;

  static const Color silver = accent;
  static const Color softSilver = accent;
  static const Color darkSilver = accentContainer;
  static const Color mutedSilver = accentDeep;

  static const Color subtleBorder = goldHairline;

  // Legacy grayscale compatibility aliases
  static const Color pureBlack = background;
  static const Color pureWhite = textPrimary;
  static const Color grey12 = surface;
  static const Color grey1A = surfaceRaised;
  static const Color grey24 = surfaceRaised;
  static const Color grey33 = divider;
  static const Color grey66 = textDisabled;
  static const Color grey88 = textSecondary;
  static const Color greyB3 = accent;
  static const Color greyD9 = divider;
  static const Color greyF5 = surface;

  /// Generates a deterministic, vibrant avatar color for an artist based on their name hash.
  static Color deterministicColor(String name) {
    const palette = [
      Color(0xFF2EC4B6), // Teal Accent
      Color(0xFF20C997), // Mint/Emerald
      Color(0xFF0EA5E9), // Sky Blue
      Color(0xFFFF922B), // Warm Amber
      Color(0xFFF06595), // Rose
      Color(0xFF10B981), // Emerald
      Color(0xFF38D9A9), // Aquamarine
      Color(0xFFFF6B6B), // Coral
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
  static const double lg = 16.0; // standard screen & component padding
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

/// Strict typography scale adhering to the Obsidian Hi-Fi system:
/// Fraunces refined serif for titles, album names & big numerals.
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

  static const TextStyle display = TextStyle(
    fontFamily: serifFont,
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    height: 1.2,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamily: serifFont,
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.25,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamily: serifFont,
    color: AppColors.textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.3,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle body = TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle secondary = TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textSecondary,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textDisabled,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
    fontFamilyFallback: fontFallbacks,
  );

  // Backward compatibility aliases
  static const TextStyle largeHeading = display;
  static const TextStyle screenHeading = titleLarge;
  static const TextStyle sectionHeading = titleMedium;
  static const TextStyle songTitle = TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textPrimary,
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    fontFamilyFallback: fontFallbacks,
  );
  static const TextStyle smallLabel = caption;

  /// Tabular numeral styling for continuous playback counters and time durations.
  static const TextStyle durationNumbers = TextStyle(
    fontFamily: bodyFont,
    color: AppColors.textSecondary,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    fontFeatures: [FontFeature.tabularFigures()],
    fontFamilyFallback: fontFallbacks,
  );

  /// Outlined or prominent gold numbers for ranked sections (e.g. Top 10, On Repeat)
  static const TextStyle rankedNumber = TextStyle(
    fontFamily: serifFont,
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
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: world.background,
      canvasColor: world.background,
      cardColor: world.surfaceRaised,
      dividerColor: world.border,
      splashFactory: InkRipple.splashFactory,
      colorScheme: ColorScheme(
        brightness: Brightness.dark,
        primary: world.accent,
        onPrimary: world.onAccent,
        primaryContainer: world.accentDeep,
        onPrimaryContainer: world.textPrimary,
        secondary: world.accent,
        onSecondary: world.onAccent,
        secondaryContainer: world.surfaceRaised,
        onSecondaryContainer: world.textPrimary,
        tertiary: world.secondaryAccent ?? world.accent,
        onTertiary: world.onAccent,
        tertiaryContainer: world.surfaceRaised,
        onTertiaryContainer: world.textPrimary,
        surface: world.surface,
        onSurface: world.textPrimary,
        surfaceContainerLowest: world.background,
        surfaceContainerLow: world.surface,
        surfaceContainer: world.surface,
        surfaceContainerHigh: world.surfaceRaised,
        surfaceContainerHighest: world.surfaceRaised,
        onSurfaceVariant: world.textSecondary,
        outline: world.border,
        outlineVariant: world.border,
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: world.textPrimary,
        onInverseSurface: world.background,
        inversePrimary: world.textSecondary,
        error: AppColors.error,
        onError: Colors.white,
        errorContainer: const Color(0xFF3B151C),
        onErrorContainer: AppColors.error,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: world.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: world.textPrimary, size: 22),
        titleTextStyle: AppTypography.titleLarge.copyWith(
          color: world.textPrimary,
          fontFamily: world.fontOverride ?? AppTypography.serifFont,
        ),
      ),
      iconTheme: IconThemeData(
        color: world.textPrimary,
        size: 22,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: world.accent,
        inactiveTrackColor: world.surfaceRaised,
        thumbColor: world.accent,
        overlayColor: world.accent.withValues(alpha: 0.15),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        trackHeight: 3,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return world.onAccent;
          }
          return world.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return world.accent;
          }
          return world.surfaceRaised;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return world.accent;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(world.onAccent),
        side: BorderSide(color: world.border, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: world.accent,
        linearTrackColor: world.surfaceRaised,
        circularTrackColor: world.surfaceRaised,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: world.surface,
        selectedItemColor: world.accent,
        unselectedItemColor: world.textSecondary.withValues(alpha: 0.5),
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: world.surfaceRaised,
        modalBackgroundColor: world.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.bottomSheet)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: world.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        textStyle: TextStyle(color: world.textPrimary, fontSize: 13.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: world.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: world.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.dialog),
          side: BorderSide(color: world.border, width: 1),
        ),
        titleTextStyle: AppTypography.titleMedium.copyWith(
          color: world.textPrimary,
          fontFamily: world.fontOverride ?? AppTypography.serifFont,
        ),
        contentTextStyle: TextStyle(color: world.textPrimary),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: world.surfaceRaised,
        contentTextStyle: TextStyle(color: world.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: world.border, width: 1),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      cardTheme: CardThemeData(
        color: world.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: world.border, width: 0.8),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: world.border,
        thickness: 0.8,
        space: 1,
      ),
    );
  }

  static ThemeData get darkTheme => themeForWorld(ThemeManager.instance.activeWorld);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBackground,
      canvasColor: AppColors.lightBackground,
      cardColor: AppColors.lightSurface,
      dividerColor: AppColors.lightDivider,
      splashFactory: InkRipple.splashFactory,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: AppColors.lightAccent,
        onPrimary: AppColors.lightOnAccent,
        primaryContainer: AppColors.lightAccentContainer,
        onPrimaryContainer: AppColors.lightTextPrimary,
        secondary: AppColors.lightAccent,
        onSecondary: AppColors.lightOnAccent,
        secondaryContainer: AppColors.lightSurfaceRaised,
        onSecondaryContainer: AppColors.lightTextPrimary,
        surface: AppColors.lightSurface,
        onSurface: AppColors.lightTextPrimary,
        error: AppColors.lightError,
        onError: AppColors.lightOnAccent,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.lightBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.lightTextPrimary, size: 22),
        titleTextStyle: AppTypography.titleLarge,
      ),
      iconTheme: const IconThemeData(
        color: AppColors.lightTextPrimary,
        size: 22,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.lightAccent,
        inactiveTrackColor: AppColors.lightDivider,
        thumbColor: AppColors.lightAccent,
        trackHeight: 3,
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.lightDivider, width: 0.8),
        ),
      ),
    );
  }
}
