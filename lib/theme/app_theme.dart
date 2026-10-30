import 'package:flutter/material.dart';

/// Design tokens conforming to the SONIQO Design System.
/// Dark palette with refined teal accent (#2EC4B6) on deep obsidian (#0A0C0D).
class AppColors {
  AppColors._();

  // Dark Theme Tokens (Mandatory Phase 2 Palette: Teal Obsidian)
  static const Color background = Color(0xFF0A0C0D); // #0A0C0D
  static const Color surface = Color(0xFF141719); // #141719
  static const Color surfaceRaised = Color(0xFF1C2023); // #1C2023
  static const Color divider = Color(0xFF2A2F33); // #2A2F33
  static const Color textPrimary = Color(0xFFF2F5F5); // #F2F5F5
  static const Color textSecondary = Color(0xFF9AA4A8); // #9AA4A8
  static const Color textDisabled = Color(0xFF5F696D); // #5F696D
  static const Color accent = Color(0xFF2EC4B6); // #2EC4B6 (Teal primary)
  static const Color accentContainer = Color(0xFF12302D); // #12302D
  static const Color onAccent = Color(0xFF04110F); // #04110F
  static const Color error = Color(0xFFFF6B81); // #FF6B81
  static const Color success = Color(0xFF4ADE80);
  static const Color warning = Color(0xFFFBBF24);

  // Light Theme Tokens (Teal on crisp paper)
  static const Color lightBackground = Color(0xFFF5F8F8);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceRaised = Color(0xFFE8ECEE);
  static const Color lightDivider = Color(0xFFD6DBDE);
  static const Color lightTextPrimary = Color(0xFF141719);
  static const Color lightTextSecondary = Color(0xFF5F696D);
  static const Color lightTextDisabled = Color(0xFF9AA4A8);
  static const Color lightAccent = Color(0xFF008B7D);
  static const Color lightAccentContainer = Color(0xFFC2F2EC);
  static const Color lightOnAccent = Color(0xFFFFFFFF);
  static const Color lightError = Color(0xFFE03131);

  // Backward compatibility aliases for existing views & widgets
  static const Color primaryBackground = background;
  static const Color secondaryBackground = surface;
  static const Color primarySurface = surface;
  static const Color elevatedSurface = surfaceRaised;
  static const Color secondaryElevatedSurface = Color(0xFF23282C);
  static const Color secondarySurface = surfaceRaised;

  static const Color primaryText = textPrimary;
  static const Color porcelain = textPrimary;
  static const Color secondaryText = textSecondary;
  static const Color mutedText = textDisabled;

  static const Color silver = accent;
  static const Color softSilver = Color(0xFF5CE1D6);
  static const Color darkSilver = accentContainer;
  static const Color mutedSilver = Color(0xFF1B4E49);

  static const Color subtleBorder = divider;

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

/// Strict typography scale adhering to the design system with offline Indic/Malayalam fallback.
class AppTypography {
  AppTypography._();

  static const List<String> fontFallbacks = [
    'Noto Sans Malayalam',
    'Roboto',
    'sans-serif',
  ];

  static const TextStyle display = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    height: 1.2,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle titleLarge = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 1.25,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle titleMedium = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 1.3,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle secondary = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    fontFamilyFallback: fontFallbacks,
  );

  static const TextStyle caption = TextStyle(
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
    color: AppColors.textPrimary,
    fontSize: 14.5,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    fontFamilyFallback: fontFallbacks,
  );
  static const TextStyle smallLabel = caption;

  /// Tabular numeral styling for continuous playback counters and time durations.
  static const TextStyle durationNumbers = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    fontFeatures: [FontFeature.tabularFigures()],
    fontFamilyFallback: fontFallbacks,
  );
}

/// Complete application theme definitions for Dark and Light modes.
class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.background,
      canvasColor: AppColors.background,
      cardColor: AppColors.surfaceRaised,
      dividerColor: AppColors.divider,
      splashFactory: InkRipple.splashFactory,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: AppColors.accent,
        onPrimary: AppColors.onAccent,
        primaryContainer: AppColors.accentContainer,
        onPrimaryContainer: AppColors.textPrimary,
        secondary: AppColors.accent,
        onSecondary: AppColors.onAccent,
        secondaryContainer: AppColors.surfaceRaised,
        onSecondaryContainer: AppColors.textPrimary,
        tertiary: Color(0xFF5CE1D6),
        onTertiary: AppColors.onAccent,
        tertiaryContainer: AppColors.accentContainer,
        onTertiaryContainer: AppColors.textPrimary,
        surface: AppColors.surface,
        onSurface: AppColors.textPrimary,
        surfaceContainerLowest: AppColors.background,
        surfaceContainerLow: AppColors.surface,
        surfaceContainer: AppColors.surface,
        surfaceContainerHigh: AppColors.surfaceRaised,
        surfaceContainerHighest: Color(0xFF23282C),
        onSurfaceVariant: AppColors.textSecondary,
        outline: AppColors.divider,
        outlineVariant: Color(0xFF202528),
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: AppColors.textPrimary,
        onInverseSurface: AppColors.background,
        inversePrimary: AppColors.textDisabled,
        error: AppColors.error,
        onError: AppColors.onAccent,
        errorContainer: Color(0xFF3B151C),
        onErrorContainer: AppColors.error,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.textPrimary, size: 22),
        titleTextStyle: AppTypography.titleLarge,
      ),
      iconTheme: const IconThemeData(
        color: AppColors.textPrimary,
        size: 22,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.accent,
        inactiveTrackColor: AppColors.surfaceRaised,
        thumbColor: AppColors.accent,
        overlayColor: AppColors.accent.withAlpha(30),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        trackHeight: 3,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.onAccent;
          }
          return AppColors.textDisabled;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.accent;
          }
          return AppColors.surfaceRaised;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.accent;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(AppColors.onAccent),
        side: const BorderSide(color: AppColors.divider, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.accent,
        linearTrackColor: AppColors.surfaceRaised,
        circularTrackColor: AppColors.surfaceRaised,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textDisabled,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surfaceRaised,
        modalBackgroundColor: AppColors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.bottomSheet)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        textStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 13.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.surfaceRaised,
        contentTextStyle: const TextStyle(color: AppColors.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.divider, width: 1),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surfaceRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.divider, width: 0.8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 0.8,
        space: 1,
      ),
    );
  }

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
