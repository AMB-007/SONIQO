import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/theme/theme_manager.dart';

/// Calculates relative luminance according to WCAG 2.1 specifications.
double _relativeLuminance(Color color) {
  double channel(double value) {
    if (value <= 0.03928) {
      return value / 12.92;
    } else {
      return math.pow((value + 0.055) / 1.055, 2.4).toDouble();
    }
  }

  final r = channel(color.r);
  final g = channel(color.g);
  final b = channel(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// Calculates contrast ratio between two colors (L1 + 0.05) / (L2 + 0.05).
double _contrastRatio(Color c1, Color c2) {
  final l1 = _relativeLuminance(c1);
  final l2 = _relativeLuminance(c2);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Part 4: SONIQO MONO Design System & Token Integrity', () {
    test('Strict Greyscale Rule: All tokens MUST have identical Red, Green, and Blue values', () {
      for (final color in MonoTokens.allTokens) {
        final r = (color.r * 255.0).round();
        final g = (color.g * 255.0).round();
        final b = (color.b * 255.0).round();

        expect(r, equals(g), reason: 'Token $color has R != G ($r != $g)');
        expect(g, equals(b), reason: 'Token $color has G != B ($g != $b)');
        expect(MonoTokens.isGreyscale(color), isTrue);
      }
    });

    test('Greyscale Checker fails when an intentional colored token is passed', () {
      const colored1 = Color(0xFFD4AF6A); // Gold
      const colored2 = Color(0xFF2A2216); // Brown
      const colored3 = Color(0xFFFF6B81); // Red

      expect(MonoTokens.isGreyscale(colored1), isFalse);
      expect(MonoTokens.isGreyscale(colored2), isFalse);
      expect(MonoTokens.isGreyscale(colored3), isFalse);
    });

    test('WCAG AA Contrast: Black appearance meets minimum 4.5:1 ratio for body text', () {
      final black = SoniqoTheme.black();

      final primaryOnBg = _contrastRatio(black.textPrimary, black.background);
      final primaryOnSurface = _contrastRatio(black.textPrimary, black.surface);
      final primaryOnRaised = _contrastRatio(black.textPrimary, black.surfaceRaised);
      final secondaryOnBg = _contrastRatio(black.textSecondary, black.background);
      final secondaryOnSurface = _contrastRatio(black.textSecondary, black.surface);

      expect(primaryOnBg, greaterThanOrEqualTo(7.0), reason: 'Primary text must exceed AAA (7:1)');
      expect(primaryOnSurface, greaterThanOrEqualTo(7.0));
      expect(primaryOnRaised, greaterThanOrEqualTo(7.0));
      expect(secondaryOnBg, greaterThanOrEqualTo(4.5), reason: 'Secondary text must exceed AA (4.5:1)');
      expect(secondaryOnSurface, greaterThanOrEqualTo(4.5));
    });

    test('WCAG AA Contrast: White appearance meets minimum 4.5:1 ratio for body text', () {
      final white = SoniqoTheme.white();

      final primaryOnBg = _contrastRatio(white.textPrimary, white.background);
      final primaryOnSurface = _contrastRatio(white.textPrimary, white.surface);
      final primaryOnRaised = _contrastRatio(white.textPrimary, white.surfaceRaised);
      final secondaryOnBg = _contrastRatio(white.textSecondary, white.background);
      final secondaryOnSurface = _contrastRatio(white.textSecondary, white.surface);

      expect(primaryOnBg, greaterThanOrEqualTo(7.0), reason: 'Primary text must exceed AAA (7:1)');
      expect(primaryOnSurface, greaterThanOrEqualTo(7.0));
      expect(primaryOnRaised, greaterThanOrEqualTo(7.0));
      expect(secondaryOnBg, greaterThanOrEqualTo(4.5), reason: 'Secondary text must exceed AA (4.5:1)');
      expect(secondaryOnSurface, greaterThanOrEqualTo(4.5));
    });

    test('Lint Test: Bans colored hex literals outside token definitions', () {
      final libDir = Directory('lib');
      final dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('app_theme.dart'));

      final colorHexRegex = RegExp(r'Color\(0x[0-9a-fA-F]{8}\)');

      final violations = <String>[];
      for (final file in dartFiles) {
        final content = file.readAsStringSync();
        final matches = colorHexRegex.allMatches(content);
        for (final m in matches) {
          final hexStr = m.group(0)!;
          // Parse hex
          final hexInt = int.parse(hexStr.substring(6, 16));
          final color = Color(hexInt);
          if (!MonoTokens.isGreyscale(color)) {
            violations.add('${file.path}: Non-greyscale color found: $hexStr');
          }
        }
      }

      expect(violations, isEmpty, reason: 'Found non-greyscale color literals in code:\n${violations.join('\n')}');
    });

    test('Geometry Rule: Only Play/Pause has a non-zero radius', () {
      expect(AppRadius.zero, equals(0.0));
      expect(AppRadius.card, equals(0.0));
      expect(AppRadius.dialog, equals(0.0));
      expect(AppRadius.bottomSheet, equals(0.0));
      expect(AppRadius.button, equals(0.0));
      expect(AppRadius.chip, equals(0.0));
      expect(AppRadius.artwork, equals(0.0));
      expect(AppRadius.playPauseCircle, greaterThan(100.0));
    });

    test('ThemeManager switches appearances cleanly and notifies listeners', () async {
      final manager = ThemeManager.instance;
      await manager.init(initialAppearance: 'black');
      expect(manager.appearance, equals(MonoAppearance.black));
      expect(manager.activeTheme.isDark, isTrue);

      bool notified = false;
      manager.addListener(() => notified = true);

      await manager.setAppearance(MonoAppearance.white);
      expect(notified, isTrue);
      expect(manager.appearance, equals(MonoAppearance.white));
      expect(manager.activeTheme.isDark, isFalse);
      expect(manager.activeTheme.background, equals(const Color(0xFFFFFFFF)));

      await manager.setAppearance(MonoAppearance.black);
      expect(manager.appearance, equals(MonoAppearance.black));
      expect(manager.activeTheme.background, equals(const Color(0xFF000000)));
    });
  });
}

