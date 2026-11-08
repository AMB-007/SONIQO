import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:music_player/screens/equalizer_view.dart';
import 'package:music_player/services/equalizer_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 6: 3D Virtual Soundstage & Room Effects Tests', () {
    final List<MethodCall> equalizerCalls = [];

    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('com.soniqo.equalizer'),
        (MethodCall call) async {
          equalizerCalls.add(call);
          if (call.method == 'attachEqualizer') {
            return {
              'supported': true,
              'numBands': 5,
              'minLevel': -1500,
              'maxLevel': 1500,
              'bands': [
                {'band': 0, 'centerFreq': 60000, 'currentLevel': 0},
                {'band': 1, 'centerFreq': 230000, 'currentLevel': 0},
                {'band': 2, 'centerFreq': 910000, 'currentLevel': 0},
                {'band': 3, 'centerFreq': 3600000, 'currentLevel': 0},
                {'band': 4, 'centerFreq': 14000000, 'currentLevel': 0},
              ],
              'bassBoostSupported': true,
              'virtualizerSupported': true,
              'reverbSupported': true,
            };
          }
          return true;
        },
      );
    });

    test('EqualizerService spatial properties initialize and update accurately', () async {
      final eq = EqualizerService.instance;

      expect(eq.spatialEnabled, isFalse);
      expect(eq.virtualizerStrength, equals(0.0));
      expect(eq.reverbPreset, equals('Off'));

      await eq.setSpatialEnabled(true);
      expect(eq.spatialEnabled, isTrue);

      await eq.setVirtualizerStrength(0.75);
      expect(eq.virtualizerStrength, equals(0.75));

      await eq.setReverbPreset('Concert Hall');
      expect(eq.reverbPreset, equals('Concert Hall'));

      // Check presets
      expect(EqualizerService.reverbPresets, containsAll(['Off', 'Studio', 'Jazz Cellar', 'Concert Hall', 'Arena']));
    });

    testWidgets('EqualizerView renders 3D Soundstage & Reverb controls cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: EqualizerView(),
        ),
      );

      // Tap Space tab to switch from default Presets tab
      final spaceTab = find.text('Space');
      if (spaceTab.evaluate().isNotEmpty) {
        await tester.tap(spaceTab);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      expect(find.text('3D Soundstage & Reverb'), findsOneWidget);
    });
  });
}
