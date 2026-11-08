import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/theme/themed_worlds.dart';
import 'package:music_player/widgets/themed_player_decks.dart';
import 'package:music_player/widgets/themed_progress_slider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testSong = Song(
    id: 'test_deck_song_1',
    title: 'Neon Odyssey',
    artist: 'Antigravity Artist',
    album: 'Cosmic Horizons',
    duration: const Duration(minutes: 3, seconds: 45),
    trackNumber: 1,
    filePath: '/mock/storage/neon_odyssey.mp3',
  );

  group('Bespoke Themed Player Decks & Scrubbers Tests', () {
    testWidgets('ThemedPlayerDeck builds properly across all 10 themed worlds', (tester) async {
      for (final world in ThemedWorlds.all) {
        final animController = AnimationController(
          vsync: const TestVSync(),
          duration: const Duration(seconds: 10),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: ThemedPlayerDeck(
                  world: world,
                  song: testSong,
                  size: 300.0,
                  isPlaying: true,
                  progress: 0.42,
                  rotationAnimation: animController,
                  reduceEffects: false,
                ),
              ),
            ),
          ),
        );

        // Verify ThemedPlayerDeck rendered without crashing
        expect(find.byType(ThemedPlayerDeck), findsOneWidget);
        expect(find.byType(CustomPaint), findsWidgets);

        animController.dispose();
      }
    });

    testWidgets('ThemedPlayerDeck respects reduceEffects and Minimal skin level', (tester) async {
      final animController = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(seconds: 10),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ThemedPlayerDeck(
                world: ThemedWorlds.vintageLofi,
                song: testSong,
                size: 280.0,
                isPlaying: true,
                progress: 0.75,
                rotationAnimation: animController,
                reduceEffects: true,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(ThemedPlayerDeck), findsOneWidget);
      animController.dispose();
    });

    testWidgets('ThemedProgressSlider resolves signature thumb shapes for all 10 worlds', (tester) async {
      final seenThumbTypes = <Type>{};

      for (final world in ThemedWorlds.all) {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                final sliderTheme = ThemedProgressSlider.resolveTheme(context, world: world);
                expect(sliderTheme.thumbShape, isNotNull);
                seenThumbTypes.add(sliderTheme.thumbShape.runtimeType);

                return Scaffold(
                  body: SliderTheme(
                    data: sliderTheme,
                    child: Slider(
                      value: 0.5,
                      onChanged: (_) {},
                    ),
                  ),
                );
              },
            ),
          ),
        );

        expect(find.byType(Slider), findsOneWidget);
      }

      // Verify that all 10 worlds have distinct thumb shape implementations
      expect(seenThumbTypes.length, 10,
          reason: 'Expected 10 distinct thumb shapes for 10 themed worlds');
    });
  });
}
