import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/theme/app_theme.dart';
import 'package:music_player/widgets/themed_icon.dart';

void main() {
  group('SoniqoIcon Sheet & Recognizability Tests', () {
    testWidgets('Renders all SoniqoIcon variants at 24dp and 48dp in Dark and Light themes', (tester) async {
      final appearances = [
        ('Black (Dark)', SoniqoTheme.black()),
        ('White (Light)', SoniqoTheme.white()),
      ];

      final sizes = [24.0, 48.0];

      for (final (themeName, theme) in appearances) {
        for (final iconSize in sizes) {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(
                extensions: [theme],
              ),
              home: Scaffold(
                backgroundColor: theme.surface,
                body: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: SoniqoIcon.values.map((icon) {
                      return SizedBox(
                        key: ValueKey('icon_${icon.name}_${iconSize.toInt()}'),
                        width: iconSize,
                        height: iconSize,
                        child: ThemedIcon(
                          icon: icon,
                          size: iconSize,
                          color: theme.textPrimary,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          // Verify every single icon rendered successfully with non-zero bounds
          for (final icon in SoniqoIcon.values) {
            final finder = find.byKey(ValueKey('icon_${icon.name}_${iconSize.toInt()}'));
            expect(finder, findsOneWidget, reason: 'Icon ${icon.name} at size $iconSize in $themeName');

            final RenderBox renderBox = tester.renderObject(finder);
            expect(renderBox.size.width, equals(iconSize));
            expect(renderBox.size.height, equals(iconSize));
            expect(renderBox.paintBounds.isEmpty, isFalse);
          }
        }
      }
    });

    testWidgets('ThemedIconButton enforces minimum 48x48dp touch target', (tester) async {
      final blackTheme = SoniqoTheme.black();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: [blackTheme],
          ),
          home: Scaffold(
            body: Center(
              child: ThemedIconButton(
                key: const ValueKey('test_icon_button'),
                icon: SoniqoIcon.play,
                size: 22.0,
                onPressed: () {},
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final buttonFinder = find.byKey(const ValueKey('test_icon_button'));
      expect(buttonFinder, findsOneWidget);

      final RenderBox renderBox = tester.renderObject(buttonFinder);
      expect(renderBox.size.width, greaterThanOrEqualTo(48.0));
      expect(renderBox.size.height, greaterThanOrEqualTo(48.0));
    });

    testWidgets('Key transport controls render custom vector painter', (tester) async {
      final blackTheme = SoniqoTheme.black();
      final keyIcons = [
        SoniqoIcon.play,
        SoniqoIcon.pause,
        SoniqoIcon.playCircle,
        SoniqoIcon.pauseCircle,
        SoniqoIcon.next,
        SoniqoIcon.previous,
        SoniqoIcon.shuffle,
        SoniqoIcon.repeat,
        SoniqoIcon.repeatOne,
        SoniqoIcon.favorite,
        SoniqoIcon.favoriteFilled,
        SoniqoIcon.equalizer,
        SoniqoIcon.playlist,
        SoniqoIcon.queue,
        SoniqoIcon.home,
        SoniqoIcon.library,
        SoniqoIcon.search,
        SoniqoIcon.settings,
        SoniqoIcon.album,
        SoniqoIcon.artist,
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            extensions: [blackTheme],
          ),
          home: Scaffold(
            body: Wrap(
              children: keyIcons.map((icon) {
                return ThemedIcon(
                  key: ValueKey('key_${icon.name}'),
                  icon: icon,
                  size: 24.0,
                );
              }).toList(),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      for (final icon in keyIcons) {
        final finder = find.byKey(ValueKey('key_${icon.name}'));
        expect(finder, findsOneWidget);
        // CustomPaint must be present for all custom vectors
        expect(
          find.descendant(of: finder, matching: find.byType(CustomPaint)),
          findsOneWidget,
          reason: 'Custom vector expected for ${icon.name}',
        );
      }
    });
  });
}
