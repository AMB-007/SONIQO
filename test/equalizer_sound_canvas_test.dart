import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/services/equalizer_service.dart';
import 'package:music_player/widgets/equalizer_curve_painter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Equalizer V2 Sound Canvas & Touch Safety Tests', () {
    late EqualizerService eq;

    setUp(() async {
      eq = EqualizerService.instance;
      await eq.setBandMode(EqBandMode.five);
      await eq.resetToFlat();
    });

    testWidgets('Touch outside 28dp does not trigger gain adjustment', (tester) async {
      int? changedIndex;
      double? changedGain;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                height: 240,
                child: InteractiveEqCurveView(
                  height: 240,
                  bands: eq.activeBands,
                  isEnabled: true,
                  accentColor: Colors.amber,
                  surfaceColor: Colors.black,
                  borderColor: Colors.grey,
                  onBandChanged: (data) {
                    changedIndex = data.index;
                    changedGain = data.gainDb;
                  },
                ),
              ),
            ),
          ),
        ),
      );

      // Perform a vertical drag in the empty space between band 0 and band 1
      // Band 0 is at x = 360 / 6 * 1 = 60; Band 1 is at x = 120
      // Midpoint is x = 90 (30 dp away from either handle, > 28 dp)
      final start = tester.getTopLeft(find.byType(InteractiveEqCurveView)).translate(90, 60);
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(0, 50));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Should not have altered any gains
      expect(changedIndex, isNull);
      expect(changedGain, isNull);
    });

    testWidgets('Drag directly on a band handle changes that band', (tester) async {
      int? changedIndex;
      double? changedGain;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                height: 240,
                child: InteractiveEqCurveView(
                  height: 240,
                  bands: eq.activeBands,
                  isEnabled: true,
                  accentColor: Colors.amber,
                  surfaceColor: Colors.black,
                  borderColor: Colors.grey,
                  onBandChanged: (data) {
                    changedIndex = data.index;
                    changedGain = data.gainDb;
                  },
                ),
              ),
            ),
          ),
        ),
      );

      // Band 0 is at x = 60, zero dB is around y = 24 + 0.5 * (240 - 60) = 114
      final handlePos = tester.getTopLeft(find.byType(InteractiveEqCurveView)).translate(60, 114);
      final gesture = await tester.startGesture(handlePos);
      await gesture.moveBy(const Offset(0, -40)); // drag upward for positive gain
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(changedIndex, 0);
      expect(changedGain, isNotNull);
      expect(changedGain! > 0, isTrue);
    });

    testWidgets('Locked mode blocks gain adjustments', (tester) async {
      int? changedIndex;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 360,
                height: 240,
                child: InteractiveEqCurveView(
                  height: 240,
                  bands: eq.activeBands,
                  isEnabled: true,
                  isLocked: true, // LOCKED!
                  accentColor: Colors.amber,
                  surfaceColor: Colors.black,
                  borderColor: Colors.grey,
                  onBandChanged: (data) {
                    changedIndex = data.index;
                  },
                ),
              ),
            ),
          ),
        ),
      );

      final handlePos = tester.getTopLeft(find.byType(InteractiveEqCurveView)).translate(60, 114);
      final gesture = await tester.startGesture(handlePos);
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(changedIndex, isNull);
    });
  });
}
