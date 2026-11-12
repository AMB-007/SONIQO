import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/screens/equalizer_view.dart';
import 'package:music_player/services/equalizer_service.dart';
import 'package:music_player/theme/app_theme.dart';
import 'package:music_player/theme/theme_manager.dart';
import 'package:music_player/theme/themed_worlds.dart';
import 'package:music_player/widgets/music_player_scope.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MusicPlayerController controller;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.ryanheise.just_audio.methods'),
      (MethodCall methodCall) async {
        switch (methodCall.method) {
          case 'init':
            return {'id': methodCall.arguments['id'] ?? 'mock_player'};
          case 'load':
            return {'duration': 180000000};
          default:
            return {};
        }
      },
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => '.',
    );

    final sampleSong = Song(
      id: 'eq_golden_song',
      title: 'Aurora Chords',
      artist: 'Soniqo Artist',
      album: 'Resonance',
      duration: const Duration(minutes: 3, seconds: 45),
      trackNumber: 1,
    );
    controller = MusicPlayerController();
    controller.loadTestFixtureSongs([sampleSong]);
  });

  tearDownAll(() {
    controller.dispose();
  });

  group('Equalizer 10 Themes Visual Silhouette & Golden Verification', () {
    final capturedGrids = <String, List<List<double>>>{};

    testWidgets('Capture Equalizer in all 10 themes in 5-band and 10-band modes', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final outDir = Directory('docs/theme_screenshots/equalizer');
      if (!outDir.existsSync()) {
        outDir.createSync(recursive: true);
      }

      for (final bandMode in [EqBandMode.five, EqBandMode.ten]) {
        await EqualizerService.instance.setBandMode(bandMode);
        final modeLabel = bandMode == EqBandMode.five ? '5band' : '10band';

        for (final pack in ThemePacks.all) {
          await ThemeManager.instance.applyPack(pack);
          await ThemeManager.instance.setSkinLevel(SkinLevel.fullWorld);

          final themeData = AppTheme.themeForPack(pack, SkinLevel.fullWorld);
          final repaintKey = GlobalKey();

          await tester.pumpWidget(
            MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: themeData,
              home: ThemedWorldScope(
                world: ThemedWorlds.byId(pack.id),
                child: MusicPlayerScope(
                  controller: controller,
                  child: RepaintBoundary(
                    key: repaintKey,
                    child: const EqualizerView(),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));

          await tester.runAsync(() async {
            final boundary = repaintKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
            if (boundary != null) {
              final image = await boundary.toImage();
              // Save PNG image
              final pngBytes = await image.toByteData(format: ui.ImageByteFormat.png);
              if (pngBytes != null) {
                final filePath = 'docs/theme_screenshots/equalizer/${pack.id}_$modeLabel.png';
                await File(filePath).writeAsBytes(pngBytes.buffer.asUint8List());
              }

              // Extract 2D grayscale grid of the Sound Canvas for local-window MSSIM calculation
              if (bandMode == EqBandMode.five) {
                final rawBytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
                if (rawBytes != null) {
                  final buffer = rawBytes.buffer.asUint8List();
                  final width = image.width;
                  // Canvas vertical span on 844dp portrait
                  const startY = 126;
                  const endY = 440;
                  const canvasH = endY - startY;
                  final canvasW = width;

                  final grid = List<List<double>>.generate(
                    canvasH,
                    (y) => List<double>.generate(canvasW, (x) {
                      final idx = ((startY + y) * width + x) * 4;
                      if (idx + 2 < buffer.length) {
                        final r = buffer[idx] / 255.0;
                        final g = buffer[idx + 1] / 255.0;
                        final b = buffer[idx + 2] / 255.0;
                        return 0.299 * r + 0.587 * g + 0.114 * b;
                      }
                      return 0.0;
                    }),
                  );
                  capturedGrids[pack.id] = grid;
                }
              }
            }
          });
        }
      }

      await tester.pump(const Duration(seconds: 11));

      // Assert all 10 themes were captured
      expect(capturedGrids.length, 10);

      // Verify pair-wise structural distinction across all 45 combinations
      final themeIds = ThemePacks.all.map((p) => p.id).toList();
      int pairCount = 0;
      double maxSimilarity = 0.0;
      String maxPair = '';

      for (int i = 0; i < themeIds.length; i++) {
        for (int j = i + 1; j < themeIds.length; j++) {
          final idA = themeIds[i];
          final idB = themeIds[j];
          final ssim = _computeMSSIM(capturedGrids[idA]!, capturedGrids[idB]!);
          pairCount++;
          if (ssim > maxSimilarity) {
            maxSimilarity = ssim;
            maxPair = '$idA vs $idB';
          }
          expect(
            ssim,
            lessThan(0.85),
            reason: 'Themes $idA and $idB must have distinct visual silhouettes (MSSIM was $ssim)',
          );
        }
      }

      expect(pairCount, 45, reason: 'Must verify all 45 theme pairs');
      // ignore: avoid_print
      print('[Equalizer Golden] All 45 theme pairs verified distinct. Max MSSIM: $maxSimilarity ($maxPair)');
    });
  });
}

/// Computes canonical Mean Structural Similarity Index (MSSIM) across 16x16 local windows
double _computeMSSIM(List<List<double>> a, List<List<double>> b) {
  final h = math.min(a.length, b.length);
  final w = math.min(a[0].length, b[0].length);
  const blockSize = 16;
  const c1 = 0.0001; // (0.01)^2
  const c2 = 0.0009; // (0.03)^2

  double totalSSIM = 0.0;
  int blockCount = 0;

  for (int y = 0; y + blockSize <= h; y += blockSize) {
    for (int x = 0; x + blockSize <= w; x += blockSize) {
      double sumA = 0.0;
      double sumB = 0.0;
      const n = blockSize * blockSize;

      for (int dy = 0; dy < blockSize; dy++) {
        for (int dx = 0; dx < blockSize; dx++) {
          sumA += a[y + dy][x + dx];
          sumB += b[y + dy][x + dx];
        }
      }

      final meanA = sumA / n;
      final meanB = sumB / n;

      double varA = 0.0;
      double varB = 0.0;
      double covAB = 0.0;

      for (int dy = 0; dy < blockSize; dy++) {
        for (int dx = 0; dx < blockSize; dx++) {
          final da = a[y + dy][x + dx] - meanA;
          final db = b[y + dy][x + dx] - meanB;
          varA += da * da;
          varB += db * db;
          covAB += da * db;
        }
      }

      varA /= (n - 1);
      varB /= (n - 1);
      covAB /= (n - 1);

      // If both blocks are empty background with no silhouette content, skip
      if (meanA < 0.02 && meanB < 0.02 && varA < 1e-4 && varB < 1e-4) {
        continue;
      }

      final ssim = ((2 * meanA * meanB + c1) * (2 * covAB + c2)) /
          ((meanA * meanA + meanB * meanB + c1) * (varA + varB + c2));

      totalSSIM += ssim.clamp(0.0, 1.0);
      blockCount++;
    }
  }

  return blockCount > 0 ? (totalSSIM / blockCount) : 0.0;
}

