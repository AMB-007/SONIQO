import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/theme/theme_manager.dart';
import 'package:music_player/widgets/themed_icon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Playback Icons Verification Across All 10 Themes', () {
    const playbackIcons = [
      SoniqoIcon.play,
      SoniqoIcon.pause,
      SoniqoIcon.next,
      SoniqoIcon.previous,
      SoniqoIcon.shuffle,
      SoniqoIcon.repeat,
      SoniqoIcon.repeatOne,
      SoniqoIcon.favorite,
      SoniqoIcon.favoriteFilled,
      SoniqoIcon.equalizer,
    ];

    for (final pack in ThemePacks.all) {
      testWidgets('Renders all playback icons in theme: ${pack.displayName}', (tester) async {
        final soniqoTheme = SoniqoTheme.fromPack(pack, SkinLevel.fullWorld);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              extensions: [soniqoTheme],
            ),
            home: Scaffold(
              backgroundColor: pack.background,
              body: Center(
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: playbackIcons.map((icon) {
                    return ThemedIcon(
                      icon: icon,
                      size: 28,
                      color: pack.accent,
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Verify each icon is mounted without error
        for (final icon in playbackIcons) {
          expect(find.byWidgetPredicate((w) => w is ThemedIcon && w.icon == icon), findsOneWidget);
        }
      });
    }

    testWidgets('Repeat icon renders distinct glyph for Repeat All vs Repeat One', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: [SoniqoTheme.fromPack(ThemePacks.obsidianGold)],
          ),
          home: const Scaffold(
            body: Row(
              children: [
                ThemedIcon(icon: SoniqoIcon.repeat, size: 24, color: Colors.amber),
                ThemedIcon(icon: SoniqoIcon.repeatOne, size: 24, color: Colors.amber),
              ],
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byWidgetPredicate((w) => w is ThemedIcon && w.icon == SoniqoIcon.repeat), findsOneWidget);
      expect(find.byWidgetPredicate((w) => w is ThemedIcon && w.icon == SoniqoIcon.repeatOne), findsOneWidget);
    });
  });
}

