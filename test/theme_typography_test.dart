import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/theme/app_theme.dart';
import 'package:music_player/theme/theme_manager.dart';

void main() {
  group('Part B1: Theme Typography & Heading Font Resolution', () {
    test('All 10 themes have configured heading fonts and resolve properly in TextTheme', () {
      final packs = ThemePacks.all;
      expect(packs.length, 10, reason: 'Expected exactly 10 curated ThemePacks');

      final headingFonts = <String>{};

      for (final pack in packs) {
        final textTheme = AppTheme.buildTextTheme(pack);

        expect(textTheme.displayLarge?.fontFamily, pack.headingFontFamily,
            reason: '${pack.displayName} displayLarge must use ${pack.headingFontFamily}');
        expect(textTheme.titleLarge?.fontFamily, pack.headingFontFamily,
            reason: '${pack.displayName} titleLarge must use ${pack.headingFontFamily}');
        expect(textTheme.bodyLarge?.fontFamily, 'Inter',
            reason: '${pack.displayName} bodyLarge must use Inter body font');

        // Font fallback for Malayalam must be preserved across all text styles
        expect(textTheme.displayLarge?.fontFamilyFallback, contains('Noto Sans Malayalam'));
        expect(textTheme.bodyLarge?.fontFamilyFallback, contains('Noto Sans Malayalam'));

        headingFonts.add(pack.headingFontFamily);

        // Print debug information for verification
        // ignore: avoid_print
        print('[Typography Verification] ${pack.displayName}: heading="${pack.headingFontFamily}" '
            'tracking=${textTheme.displayLarge?.letterSpacing} '
            'style=${textTheme.displayLarge?.fontStyle}');
      }

      // Assert heading font coverage:
      // Fraunces (Obsidian Gold), Playfair Display (Midnight Jazz & Sweetheart Romance),
      // Space Grotesk (Nordic Frost), Quicksand (Deep Ocean), Orbitron (80s Synthwave),
      // Fredoka (Vintage Lo-Fi), Cinzel (Bloodmoon Horror), JetBrains Mono (Matrix Hacker),
      // Sora (Platinum Aurora).
      // Note: Sweetheart Romance and Midnight Jazz share Playfair Display with Romance using italic styling.
      expect(headingFonts.contains('Fraunces'), isTrue);
      expect(headingFonts.contains('Playfair Display'), isTrue);
      expect(headingFonts.contains('Space Grotesk'), isTrue);
      expect(headingFonts.contains('Quicksand'), isTrue);
      expect(headingFonts.contains('Orbitron'), isTrue);
      expect(headingFonts.contains('Fredoka'), isTrue);
      expect(headingFonts.contains('Cinzel'), isTrue);
      expect(headingFonts.contains('JetBrains Mono'), isTrue);
      expect(headingFonts.contains('Sora'), isTrue);

      // Verify specific letter tracking requirements
      final synthwave = AppTheme.buildTextTheme(ThemePacks.synthwave80s);
      expect(synthwave.displayLarge?.letterSpacing, 1.8, reason: 'Orbitron wide tracking');

      final bloodmoon = AppTheme.buildTextTheme(ThemePacks.bloodmoonHorror);
      expect(bloodmoon.displayLarge?.letterSpacing, 1.2, reason: 'Cinzel tracking');

      final romance = AppTheme.buildTextTheme(ThemePacks.sweetheartRomance);
      expect(romance.displayLarge?.fontStyle, isNotNull);
    });
  });
}
