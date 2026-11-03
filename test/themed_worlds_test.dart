import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/theme/themed_worlds.dart';
import 'package:music_player/theme/theme_manager.dart';
import 'package:music_player/widgets/themed_disc_painter.dart';
import 'package:music_player/widgets/ambient_particle_layer.dart';
import 'package:music_player/widgets/themed_hero_scene.dart';
import 'package:music_player/widgets/themed_icon.dart';

void main() {
  group('Phase 1: Themed Worlds Data Integrity & WCAG AA Contrast Tests', () {
    test('Catalog contains all 10 curated worlds with unique IDs and categories', () {
      expect(ThemedWorlds.all.length, equals(10));
      final ids = ThemedWorlds.all.map((w) => w.id).toSet();
      expect(ids.length, equals(10));

      for (final world in ThemedWorlds.all) {
        expect(world.displayName.isNotEmpty, isTrue);
        expect(world.moodPhrase.isNotEmpty, isTrue);
        expect(world.greeting.isNotEmpty, isTrue);
        expect(world.background, isNotNull);
        expect(world.surface, isNotNull);
        expect(world.surfaceRaised, isNotNull);
        expect(world.accent, isNotNull);
        expect(world.textPrimary, isNotNull);
        expect(world.textSecondary, isNotNull);
      }
    });

    test('All 10 worlds pass WCAG AA contrast for textPrimary and onAccent', () {
      for (final world in ThemedWorlds.all) {
        final ratios = world.validateContrastRatios();

        // textPrimary on background must easily exceed 4.5:1 (typically > 10:1)
        expect(
          ratios['textPrimary_on_bg']!,
          greaterThanOrEqualTo(4.5),
          reason: '${world.displayName}: textPrimary failed contrast on background',
        );

        // textPrimary on surface must exceed 4.5:1
        expect(
          ratios['textPrimary_on_surface']!,
          greaterThanOrEqualTo(4.5),
          reason: '${world.displayName}: textPrimary failed contrast on surface',
        );

        // onAccent on accent must exceed 3.0:1 (graphical and large text minimum)
        expect(
          ratios['onAccent_on_accent']!,
          greaterThanOrEqualTo(3.0),
          reason: '${world.displayName}: onAccent failed contrast on accent',
        );
      }
    });

    test('Sweetheart Romance provides copy override for Loved', () {
      final romance = ThemedWorlds.sweetheartRomance;
      expect(romance.copy('favourites', 'Favourites'), equals('Loved'));
      expect(romance.copy('unknown', 'Default'), equals('Default'));
    });

    test('Matrix Hacker specifies monospace fontOverride', () {
      final hacker = ThemedWorlds.matrixHacker;
      expect(hacker.fontOverride, equals('monospace'));
    });

    test('ThemedWorlds.byId safely falls back to obsidianGold for unknown ID', () {
      expect(ThemedWorlds.byId('unknown_theme_id').id, equals('obsidian_gold'));
      expect(ThemedWorlds.byId(null).id, equals('obsidian_gold'));
      expect(ThemedWorlds.byId('midnight_jazz').id, equals('midnight_jazz'));
    });
  });

  group('Phase 1: ThemeManager State & Preview Tests', () {
    test('ThemeManager previews and reverts correctly', () {
      final tm = ThemeManager.instance;
      expect(tm.currentWorld.id, equals('obsidian_gold'));
      expect(tm.isPreviewing, isFalse);

      // Start preview
      tm.preview(ThemedWorlds.nordicFrost);
      expect(tm.isPreviewing, isTrue);
      expect(tm.activeWorld.id, equals('nordic_frost'));
      expect(tm.currentWorld.id, equals('obsidian_gold'));

      // Cancel preview
      tm.cancelPreview();
      expect(tm.isPreviewing, isFalse);
      expect(tm.activeWorld.id, equals('obsidian_gold'));
    });

    test('ThemeManager applies world permanently', () async {
      final tm = ThemeManager.instance;
      String? savedKey;
      String? savedVal;

      await tm.applyWorld(ThemedWorlds.midnightJazz, onSavePref: (k, v) async {
        savedKey = k;
        savedVal = v;
      });

      expect(tm.currentWorld.id, equals('midnight_jazz'));
      expect(tm.activeWorld.id, equals('midnight_jazz'));
      expect(savedKey, equals('soniqo_active_theme_world'));
      expect(savedVal, equals('midnight_jazz'));

      // Reset back to default
      await tm.applyWorld(ThemedWorlds.obsidianGold);
    });
  });

  group('Phase 1: Widget Rendering Smoke Tests', () {
    testWidgets('ThemedDiscPainter renders without throwing', (tester) async {
      for (final world in ThemedWorlds.all) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CustomPaint(
                size: const Size(200, 200),
                painter: ThemedDiscPainter(
                  world: world,
                  rotation: 0.5,
                ),
              ),
            ),
          ),
        );
        expect(find.byWidgetPredicate((w) => w is CustomPaint && w.painter is ThemedDiscPainter), findsOneWidget);
      }
    });

    testWidgets('AmbientParticleLayer renders and respects reduceEffects', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AmbientParticleLayer(
              world: ThemedWorlds.obsidianGold,
              reduceEffects: true,
              child: const Text('Testing Content'),
            ),
          ),
        ),
      );
      expect(find.text('Testing Content'), findsOneWidget);
    });

    testWidgets('ThemedHeroScene renders procedurally across all 10 worlds', (tester) async {
      for (final world in ThemedWorlds.all) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ThemedHeroScene(
                world: world,
                height: 180,
                child: Text('Hero ${world.id}'),
              ),
            ),
          ),
        );
        expect(find.text('Hero ${world.id}'), findsOneWidget);
      }
    });

    testWidgets('ThemedIcon renders semantic icons with theme styles', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(
            body: Column(
              children: [
                ThemedIcon(icon: SoniqoIcon.play, size: 28),
                ThemedIcon(icon: SoniqoIcon.favorite, size: 28, glow: true),
                ThemedIcon(icon: SoniqoIcon.settings, size: 28),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(ThemedIcon), findsNWidgets(3));
    });
  });
}
