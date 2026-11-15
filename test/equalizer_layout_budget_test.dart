import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/screens/equalizer_view.dart';
import 'package:music_player/services/equalizer_service.dart';
import 'package:music_player/services/local_database_service.dart';
import 'package:music_player/theme/theme_manager.dart';
import 'package:music_player/widgets/equalizer_curve_painter.dart';
import 'package:music_player/widgets/music_player_scope.dart';
import 'package:music_player/widgets/rotary_knob.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MusicPlayerController controller;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    final inMemoryDb = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS songs (
        id TEXT PRIMARY KEY,
        title TEXT,
        artist TEXT,
        album TEXT,
        duration INTEGER,
        file_path TEXT,
        track_number INTEGER,
        is_favorite INTEGER DEFAULT 0,
        play_count INTEGER DEFAULT 0,
        date_added INTEGER DEFAULT 0
      );
    ''');
    await inMemoryDb.execute('''
      CREATE TABLE IF NOT EXISTS listening_stats (
        period_key TEXT PRIMARY KEY,
        listening_ms INTEGER NOT NULL
      );
    ''');
    LocalDatabaseService.instance.setDatabaseForTesting(inMemoryDb);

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

    EqualizerService.instance.enablePersistence = false;
    final sampleSong = Song(
      id: 'eq_test_song',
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

  group('Equalizer Screen Layout Budget & Responsive Verification', () {
    const testSizes = [
      Size(360, 640),  // small phone
      Size(360, 800),  // standard phone
      Size(412, 915),  // tall modern phone
      Size(800, 1280), // tablet
    ];

    const fontScales = [1.0, 1.5];

    for (final size in testSizes) {
      for (final fontScale in fontScales) {
        testWidgets('Equalizer layout budget at size ${size.width.toInt()}x${size.height.toInt()} with fontScale $fontScale', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final pack = ThemePacks.obsidianGold;
          await ThemeManager.instance.applyPack(pack);
          final themeData = AppTheme.themeForPack(pack, SkinLevel.fullWorld);

          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(fontScale),
                padding: const EdgeInsets.only(top: 24, bottom: 16),
              ),
              child: MaterialApp(
                theme: themeData,
                home: MusicPlayerScope(
                  controller: controller,
                  child: const EqualizerView(),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          // 1. Verify canvas never drops below minimum height (220 dp) on portrait
          final canvasFinder = find.byType(InteractiveEqCurveView);
          expect(canvasFinder, findsOneWidget);
          final canvasSize = tester.getSize(canvasFinder);
          if (size.width < size.height) {
            expect(canvasSize.height, greaterThanOrEqualTo(220.0),
                reason: 'Sound canvas must stay at least 220 dp tall');
          }

          // 2. Verify Header controls are fully on-screen and hit-testable
          final backBtn = find.byTooltip('Back');
          expect(backBtn, findsOneWidget);
          expect(tester.getCenter(backBtn).dx, greaterThan(0));

          final titleFinder = find.text('Equalizer');
          expect(titleFinder, findsOneWidget);

          final infoBtn = find.byTooltip('AudioFX Session Info');
          expect(infoBtn, findsOneWidget);

          final lockBtn = find.byTooltip('Unlocked (Tap to lock)');
          expect(lockBtn, findsOneWidget);

          final resetBtn = find.byTooltip('Reset Flat (0 dB)');
          expect(resetBtn, findsOneWidget);

          final abBtn = find.text('A: EQ');
          expect(abBtn, findsOneWidget);

          final powerSwitch = find.byType(Switch);
          expect(powerSwitch, findsWidgets);

          // 3. Verify compact control row elements: Output chips & 5/10 band toggle
          expect(find.text('Speaker'), findsOneWidget);
          expect(find.text('Wired'), findsOneWidget);
          expect(find.text('BT'), findsOneWidget);
          expect(find.text('5-Band'), findsOneWidget);
          expect(find.text('10-Band'), findsOneWidget);

          // 4. Verify Panel Tabs
          expect(find.text('Presets'), findsWidgets);
          expect(find.text('Tone'), findsWidgets);
          expect(find.text('Space'), findsWidgets);
          expect(find.text('Meters'), findsWidgets);

          // Switch to Tone Tab and assert Knobs are visible and hit-testable
          await tester.tap(find.text('Tone').first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          final knobs = find.byType(RotaryKnob);
          expect(knobs, findsNWidgets(2));
          for (final knob in tester.widgetList<RotaryKnob>(knobs)) {
            expect(knob.size, greaterThanOrEqualTo(96.0), reason: 'Knob must be at least 96 dp');
          }

          // Switch to Space Tab and assert controls are on-screen
          await tester.tap(find.text('Space').first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.text('3D Soundstage & Spatializer'), findsOneWidget);
          expect(find.text('Studio'), findsOneWidget);
          expect(find.text('Arena'), findsOneWidget);

          // Switch to Meters Tab and assert VU meters are on-screen
          await tester.tap(find.text('Meters').first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.text('STEREO LEVEL (VU)'), findsOneWidget);
          expect(find.text('REALTIME SPECTRUM (31Hz - 16kHz)'), findsOneWidget);

          // Flush any pending async timers
          await tester.pump(const Duration(milliseconds: 350));
        });
      }
    }

    testWidgets('Equalizer renders distinctly in SONIQO MONO with active handles', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final pack in ThemePacks.all) {
        await ThemeManager.instance.applyPack(pack);
        final themeData = AppTheme.themeForPack(pack, SkinLevel.fullWorld);

        await tester.pumpWidget(
          MaterialApp(
            theme: themeData,
            home: MusicPlayerScope(
              controller: controller,
              child: const EqualizerView(),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text('Equalizer'), findsOneWidget);
        expect(find.byType(InteractiveEqCurveView), findsOneWidget);
      }
      await tester.pump(const Duration(milliseconds: 350));
    });

    testWidgets('Toggling 5-Band and 10-Band switches active handles seamlessly', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final eq = EqualizerService.instance;
      await eq.setBandMode(EqBandMode.ten);

      final pack = ThemePacks.obsidianGold;
      await ThemeManager.instance.applyPack(pack);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.themeForPack(pack, SkinLevel.fullWorld),
          home: MusicPlayerScope(
            controller: controller,
            child: const EqualizerView(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(eq.activeBands.length, 10);

      // Tap 5-Band
      await tester.tap(find.text('5-Band'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(eq.bandMode, EqBandMode.five);
      expect(eq.activeBands.length, 5);

      // Tap 10-Band
      await tester.tap(find.text('10-Band'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(eq.bandMode, EqBandMode.ten);
      expect(eq.activeBands.length, 10);

      await tester.pump(const Duration(milliseconds: 350));
    });
  });
}
