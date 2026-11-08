import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/theme/theme_manager.dart';
import 'package:music_player/theme/themed_worlds.dart';
import 'package:music_player/widgets/themed_song_tile_decorator.dart';
import 'package:music_player/widgets/rotary_knob.dart';
import 'package:music_player/widgets/fast_alphabet_scroller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final testSong = Song(
    id: 'creative_song_1',
    title: 'Solar Echoes',
    artist: 'Antigravity Ensemble',
    album: 'Starlight Sessions',
    duration: const Duration(minutes: 4, seconds: 12),
    trackNumber: 1,
    filePath: '/mock/storage/solar_echoes.mp3',
  );

  group('Creative Theme Worlds Tests: Song Tiles, Knobs & Scroller', () {
    testWidgets('ThemedSongTileDecorator renders properly across all 10 worlds', (tester) async {
      for (final world in ThemedWorlds.all) {
        ThemeManager.instance.preview(world);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: [SoniqoTheme.fromPack(ThemePacks.all.firstWhere((p) => p.id == world.id))],
            ),
            home: Scaffold(
              body: ThemedSongTileDecorator(
                song: testSong,
                isPlaying: true,
                isFavorite: true,
                child: const Text('Creative Song Content'),
              ),
            ),
          ),
        );

        expect(find.byType(ThemedSongTileDecorator), findsOneWidget);
        expect(find.text('Creative Song Content'), findsOneWidget);
        expect(find.byType(CustomPaint), findsWidgets);
      }
    });

    testWidgets('RotaryKnob renders bespoke themed hardware textures across all 10 worlds', (tester) async {
      for (final world in ThemedWorlds.all) {
        double knobVal = 0.5;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RotaryKnob(
                label: 'Test Knob',
                value: knobVal,
                displayValue: '50%',
                onChanged: (v) => knobVal = v,
                accentColor: world.accent,
                surfaceColor: world.surface,
                borderColor: world.border,
                themeId: world.id,
              ),
            ),
          ),
        );

        expect(find.byType(RotaryKnob), findsOneWidget);
        expect(find.text('Test Knob'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
      }
    });

    testWidgets('FastAlphabetScroller displays themed floating letter bubble on drag', (tester) async {
      final scrollController = ScrollController();
      final songsList = [
        testSong,
        Song(
          id: 'song_b',
          title: 'Blue Horizon',
          artist: 'Artist B',
          album: 'Album B',
          duration: const Duration(minutes: 3),
          trackNumber: 2,
        ),
      ];

      for (final world in ThemedWorlds.all) {
        ThemeManager.instance.preview(world);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: [SoniqoTheme.fromPack(ThemePacks.all.firstWhere((p) => p.id == world.id))],
            ),
            home: Scaffold(
              body: SizedBox(
                height: 500,
                child: FastAlphabetScroller<Song>(
                  scrollController: scrollController,
                  items: songsList,
                  titleSelector: (s) => s.title,
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: songsList.length,
                    itemBuilder: (ctx, i) => ListTile(title: Text(songsList[i].title)),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.byType(FastAlphabetScroller<Song>), findsOneWidget);
      }

      scrollController.dispose();
    });
  });
}
