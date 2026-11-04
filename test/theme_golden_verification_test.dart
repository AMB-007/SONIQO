import 'dart:io';
import 'dart:ui' as ui;
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/screens/equalizer_view.dart';
import 'package:music_player/screens/home_view.dart';
import 'package:music_player/screens/now_playing_view.dart';
import 'package:music_player/screens/settings_view.dart';
import 'package:music_player/theme/app_theme.dart';
import 'package:music_player/theme/theme_manager.dart';
import 'package:music_player/theme/themed_worlds.dart';
import 'package:music_player/widgets/music_player_scope.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late MusicPlayerController controller;

  setUpAll(() async {
    controller = MusicPlayerController();
    final sampleSongs = List<Song>.generate(
      10,
      (i) => Song(
        id: 'test_song_$i',
        title: 'Track Title $i',
        artist: 'Artist Name $i',
        album: 'Album Title $i',
        filePath: 'test_path_$i.mp3',
        duration: Duration(minutes: 3, seconds: 15 + i),
        trackNumber: i + 1,
      ),
    );
    await controller.playSong(sampleSongs.first, queueContext: sampleSongs);
  });

  tearDownAll(() {
    controller.dispose();
  });

  group('Part B6: Visual Theme Verification & Golden Screenshot Generation', () {
    final homeHashes = <String, String>{};

    for (final pack in ThemePacks.all) {
      for (final skinLevel in [SkinLevel.fullWorld, SkinLevel.minimal]) {
        final levelName = skinLevel.isFullWorld ? 'full' : 'minimal';

        testWidgets('Render and capture ${pack.displayName} ($levelName) across core screens', (tester) async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await ThemeManager.instance.applyPack(pack);
          await ThemeManager.instance.setSkinLevel(skinLevel);

          final themeData = AppTheme.themeForPack(pack, skinLevel);

          // 1. Render HomeView
          final homeKey = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: themeData,
              home: ThemedWorldScope(
                world: ThemedWorlds.byId(pack.id),
                child: MusicPlayerScope(
                  controller: controller,
                  child: RepaintBoundary(
                    key: homeKey,
                    child: const HomeView(),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          await tester.runAsync(() async {
            final boundary = homeKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
            if (boundary != null) {
              final image = await boundary.toImage();
              final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
              if (byteData != null) {
                final bytes = byteData.buffer.asUint8List();
                final outDir = Directory('docs/theme_screenshots');
                if (!outDir.existsSync()) outDir.createSync(recursive: true);

                final filePath = 'docs/theme_screenshots/${pack.id}_home_$levelName.png';
                await File(filePath).writeAsBytes(bytes);

                if (skinLevel.isFullWorld) {
                  final hash = sha256.convert(bytes).toString();
                  homeHashes[pack.id] = hash;
                  // ignore: avoid_print
                  print('[Screenshot Captured] $filePath (hash: ${hash.substring(0, 10)})');
                }
              }
            }
          });

          // 2. Render NowPlayingView
          final npKey = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: themeData,
              home: ThemedWorldScope(
                world: ThemedWorlds.byId(pack.id),
                child: MusicPlayerScope(
                  controller: controller,
                  child: RepaintBoundary(
                    key: npKey,
                    child: const NowPlayingView(),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          await tester.runAsync(() async {
            final npBoundary = npKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
            if (npBoundary != null) {
              final image = await npBoundary.toImage();
              final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
              if (byteData != null) {
                final filePath = 'docs/theme_screenshots/${pack.id}_nowplaying_$levelName.png';
                await File(filePath).writeAsBytes(byteData.buffer.asUint8List());
              }
            }
          });

          // 3. Render EqualizerView
          final eqKey = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: themeData,
              home: ThemedWorldScope(
                world: ThemedWorlds.byId(pack.id),
                child: MusicPlayerScope(
                  controller: controller,
                  child: RepaintBoundary(
                    key: eqKey,
                    child: const EqualizerView(),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          await tester.runAsync(() async {
            final eqBoundary = eqKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
            if (eqBoundary != null) {
              final image = await eqBoundary.toImage();
              final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
              if (byteData != null) {
                final filePath = 'docs/theme_screenshots/${pack.id}_equalizer_$levelName.png';
                await File(filePath).writeAsBytes(byteData.buffer.asUint8List());
              }
            }
          });

          // 4. Render SettingsView
          final setKey = GlobalKey();
          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: themeData,
              home: ThemedWorldScope(
                world: ThemedWorlds.byId(pack.id),
                child: MusicPlayerScope(
                  controller: controller,
                  child: RepaintBoundary(
                    key: setKey,
                    child: const SettingsView(),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          await tester.runAsync(() async {
            final setBoundary = setKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
            if (setBoundary != null) {
              final image = await setBoundary.toImage();
              final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
              if (byteData != null) {
                final filePath = 'docs/theme_screenshots/${pack.id}_settings_$levelName.png';
                await File(filePath).writeAsBytes(byteData.buffer.asUint8List());
              }
            }
          });
          await tester.pump(const Duration(seconds: 11));
        });
      }
    }

    test('All 10 Full World Home screenshots have visually distinct hashes', () {
      expect(homeHashes.length, 10, reason: 'Expected all 10 theme screenshots captured');

      final uniqueHashes = homeHashes.values.toSet();
      expect(uniqueHashes.length, 10,
          reason: 'All 10 themes must generate visually distinct screenshots with unique pixel hashes. '
              'Found duplicate hashes in: $homeHashes');
    });
  });
}
