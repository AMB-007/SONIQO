import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/theme/theme_pack.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WorldKit Architecture & Structural World Distinction Tests', () {
    test('All 10 ThemePacks have distinct WorldKit implementations', () {
      final packs = ThemePacks.all;
      expect(packs.length, 10);

      final kitIds = <String>{};
      for (final pack in packs) {
        final kit = pack.kit;
        expect(kit, isNotNull);
        expect(kit.id, pack.id);
        expect(kitIds.contains(kit.id), isFalse, reason: 'Duplicate kit ID found: ${kit.id}');
        kitIds.add(kit.id);
      }
      expect(kitIds.length, 10);
    });

    testWidgets('Each WorldKit builds distinct bottom navigation bars', (tester) async {
      for (final pack in ThemePacks.all) {
        final kit = pack.kit;
        int tappedIndex = -1;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: [SoniqoTheme.fromPack(pack)],
            ),
            home: Scaffold(
              bottomNavigationBar: Builder(
                builder: (context) => kit.buildBottomNavigation(
                  context,
                  currentIndex: 0,
                  onTap: (idx) => tappedIndex = idx,
                ),
              ),
              body: Builder(
                builder: (context) => kit.buildCardFrame(
                  context,
                  child: const Text('World Content'),
                ),
              ),
            ),
          ),
        );

        // Verify bottom bar renders
        expect(find.byType(InkWell), findsWidgets);
        expect(find.text('World Content'), findsOneWidget);

        // Tap a tab
        await tester.tap(find.byType(InkWell).at(1));
        await tester.pump();
        expect(tappedIndex, 1);
      }
    });

    testWidgets('Each WorldKit builds distinct mini-player without errors', (tester) async {
      final sampleSong = Song(
        id: 'test_1',
        title: 'Song One',
        artist: 'Artist One',
        album: 'Album One',
        trackNumber: 1,
        duration: const Duration(seconds: 180),
        filePath: '/test/1.mp3',
      );

      for (final pack in ThemePacks.all) {
        final kit = pack.kit;

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark().copyWith(
              extensions: [SoniqoTheme.fromPack(pack)],
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => kit.buildMiniPlayer(
                  context,
                  song: sampleSong,
                  isPlaying: true,
                  position: const Duration(seconds: 45),
                  duration: const Duration(seconds: 180),
                  isShuffle: false,
                  onPlayPause: () {},
                  onNext: () {},
                  onTap: () {},
                  onShuffleToggle: () {},
                ),
              ),
            ),
          ),
        );

        expect(find.text('Song One'), findsOneWidget);
        expect(find.text('Artist One'), findsOneWidget);
      }
    });
  });
}
