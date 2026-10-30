import 'package:flutter/material.dart';

/// Design tokens strictly conforming to the SONIQO Monochrome 2.0 Identity.
/// Obsidian background #080808, porcelain typography, silver accents, and tactile tonal separation.
/// 100% music-centric dark minimalism with zero gold, bronze, or yellow accents.
class AppColors {
  AppColors._();

  // Core Monochrome Surfaces
  static const Color primaryBackground = Color(0xFF080808); // Obsidian #080808
  static const Color secondaryBackground = Color(0xFF0E0E0E); // Deep Obsidian #0E0E0E
  static const Color primarySurface = Color(0xFF141414); // Primary Surface #141414
  static const Color elevatedSurface = Color(0xFF1B1B1B); // Elevated Surface #1B1B1B
  static const Color secondaryElevatedSurface = Color(0xFF232323); // Secondary Elevated Surface #232323
  static const Color secondarySurface = Color(0xFF232323); // Alias

  // Typography
  static const Color primaryText = Color(0xFFF4F3EF); // Porcelain primary #F4F3EF
  static const Color porcelain = primaryText; // Porcelain alias
  static const Color secondaryText = Color(0xFFAAA9A3); // Soft secondary #AAA9A3
  static const Color mutedText = Color(0xFF74746F); // Muted text #74746F

  // Monochrome Accents (Precision silver & metallic tones)
  static const Color silver = Color(0xFFC7C8C5); // Primary Silver #C7C8C5
  static const Color softSilver = Color(0xFFD9DAD6); // Light Silver #D9DAD6
  static const Color darkSilver = Color(0xFF8B8D89); // Muted Silver #8B8D89
  static const Color mutedSilver = darkSilver;

  // Borders & Dividers
  static const Color divider = Color(0xFF282825); // Border #282825
  static const Color subtleBorder = Color(0xFF20201E);

  // Semantic
  static const Color error = Color(0xFFCF6679);
  static const Color success = Color(0xFF81C784);
  static const Color warning = Color(0xFFFFB74D);

  // Legacy grayscale compatibility aliases
  static const Color pureBlack = primaryBackground;
  static const Color pureWhite = primaryText;
  static const Color grey12 = secondaryBackground;
  static const Color grey1A = elevatedSurface;
  static const Color grey24 = secondaryElevatedSurface;
  static const Color grey33 = divider;
  static const Color grey66 = mutedText;
  static const Color grey88 = secondaryText;
  static const Color greyB3 = silver;
  static const Color greyD9 = subtleBorder;
  static const Color greyF5 = primarySurface;
}

/// Centralized spatial scale for consistent mobile touch targets and padding.
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;
  static const double xxxl = 32.0;
  static const double screenMargin = 20.0;
}

/// Centralized corner radius tokens.
class AppRadius {
  AppRadius._();

  static const double xs = 6.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double card = 14.0;
  static const double lg = 16.0;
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

/// Refined typographic hierarchy for the SONIQO Monochrome aesthetic.
class AppTypography {
  AppTypography._();

  static const TextStyle largeHeading = TextStyle(
    color: AppColors.primaryText,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    height: 1.2,
  );

  static const TextStyle screenHeading = TextStyle(
    color: AppColors.primaryText,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  static const TextStyle sectionHeading = TextStyle(
    color: AppColors.primaryText,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
  );

  static const TextStyle songTitle = TextStyle(
    color: AppColors.primaryText,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.primaryText,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static const TextStyle secondary = TextStyle(
    color: AppColors.secondaryText,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle smallLabel = TextStyle(
    color: AppColors.mutedText,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  );

  /// Tabular numeral styling for continuous playback counters and time durations.
  static const TextStyle durationNumbers = TextStyle(
    color: AppColors.secondaryText,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

/// Application theme definitions configured strictly for the Monochrome Dark theme.
class AppTheme {
  AppTheme._();

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.primaryBackground,
      canvasColor: AppColors.primaryBackground,
      cardColor: AppColors.elevatedSurface,
      dividerColor: AppColors.divider,
      splashFactory: InkRipple.splashFactory,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: AppColors.silver,
        onPrimary: AppColors.primaryBackground,
        primaryContainer: AppColors.secondaryElevatedSurface,
        onPrimaryContainer: AppColors.primaryText,
        secondary: AppColors.softSilver,
        onSecondary: AppColors.primaryBackground,
        secondaryContainer: AppColors.elevatedSurface,
        onSecondaryContainer: AppColors.primaryText,
        tertiary: AppColors.darkSilver,
        onTertiary: AppColors.primaryBackground,
        tertiaryContainer: AppColors.elevatedSurface,
        onTertiaryContainer: AppColors.primaryText,
        surface: AppColors.primarySurface,
        onSurface: AppColors.primaryText,
        surfaceContainerLowest: AppColors.primaryBackground,
        surfaceContainerLow: AppColors.secondaryBackground,
        surfaceContainer: AppColors.primarySurface,
        surfaceContainerHigh: AppColors.elevatedSurface,
        surfaceContainerHighest: AppColors.secondaryElevatedSurface,
        onSurfaceVariant: AppColors.secondaryText,
        outline: AppColors.divider,
        outlineVariant: AppColors.subtleBorder,
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: AppColors.primaryText,
        onInverseSurface: AppColors.primaryBackground,
        inversePrimary: AppColors.mutedText,
        error: AppColors.error,
        onError: AppColors.primaryBackground,
        errorContainer: Color(0xFF3B151C),
        onErrorContainer: AppColors.error,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primaryBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.primaryText, size: 22),
        titleTextStyle: AppTypography.screenHeading,
      ),
      iconTheme: const IconThemeData(
        color: AppColors.primaryText,
        size: 22,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.silver,
        inactiveTrackColor: AppColors.secondaryElevatedSurface,
        thumbColor: AppColors.porcelain,
        overlayColor: AppColors.silver.withAlpha(25),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        trackHeight: 3,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.porcelain;
          }
          return AppColors.mutedText;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.silver.withAlpha(120);
          }
          return AppColors.secondarySurface;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.silver;
          }
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(AppColors.primaryBackground),
        side: const BorderSide(color: AppColors.mutedSilver, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.silver,
        linearTrackColor: AppColors.secondaryElevatedSurface,
        circularTrackColor: AppColors.secondaryElevatedSurface,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.primaryBackground,
        selectedItemColor: AppColors.silver,
        unselectedItemColor: AppColors.mutedText,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.elevatedSurface,
        modalBackgroundColor: AppColors.elevatedSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.bottomSheet)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.elevatedSurface,
        surfaceTintColor: Colors.transparent,
        textStyle: const TextStyle(color: AppColors.primaryText, fontSize: 13.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.subtleBorder, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.elevatedSurface,
        contentTextStyle: const TextStyle(color: AppColors.primaryText),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.subtleBorder, width: 1),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.elevatedSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.subtleBorder, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.elevatedSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: const BorderSide(color: AppColors.subtleBorder, width: 0.8),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 0.8,
        space: 1,
      ),
    );
  }
}
