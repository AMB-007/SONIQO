import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/services/ambient_sound_service.dart';
import 'package:music_player/services/procedural_sound_generator.dart';
import 'package:music_player/widgets/ambient_mixer_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.ryanheise.just_audio.methods'),
      (MethodCall call) async => {},
    );
  });

  group('Phase 5: Procedural Ambient Sound & Tone Generator Tests', () {
    test('ProceduralSoundGenerator produces valid RIFF WAVE 16-bit PCM binary headers', () {
      final rainWav = ProceduralSoundGenerator.generateRainWav(durationSeconds: 1.0);
      expect(rainWav.length, greaterThan(44));

      // RIFF header validation
      final riff = ascii.decode(rainWav.sublist(0, 4));
      final wave = ascii.decode(rainWav.sublist(8, 12));
      final fmt = ascii.decode(rainWav.sublist(12, 16));
      final data = ascii.decode(rainWav.sublist(36, 40));

      expect(riff, equals('RIFF'));
      expect(wave, equals('WAVE'));
      expect(fmt, equals('fmt '));
      expect(data, equals('data'));

      // Check campfire, coffee, waves, tone
      final campWav = ProceduralSoundGenerator.generateCampfireWav(durationSeconds: 1.0);
      final cafeWav = ProceduralSoundGenerator.generateCoffeeShopWav(durationSeconds: 1.0);
      final waveWav = ProceduralSoundGenerator.generateWavesWav(durationSeconds: 1.0);
      final toneWav = ProceduralSoundGenerator.generateBinauralToneWav(
        baseFrequencyHz: 200.0,
        binauralBeatOffsetHz: 5.0,
        durationSeconds: 1.0,
      );

      expect(campWav.length, greaterThan(44));
      expect(cafeWav.length, greaterThan(44));
      expect(waveWav.length, greaterThan(44));
      expect(toneWav.length, greaterThan(44));
    });

    test('AmbientSoundService manages volumes and presets accurately', () {
      final service = AmbientSoundService.instance;

      expect(service.isAnyAmbientActive, isFalse);

      service.setRainVolume(0.5);
      expect(service.rainVolume, equals(0.5));
      expect(service.isAnyAmbientActive, isTrue);

      service.setCampfireVolume(1.5); // Should clamp to 1.0
      expect(service.campfireVolume, equals(1.0));

      service.applyPreset(
        rain: 0.6,
        campfire: 0.2,
        coffeeShop: 0.0,
        waves: 0.0,
        tone: 0.4,
      );

      expect(service.rainVolume, equals(0.6));
      expect(service.campfireVolume, equals(0.2));
      expect(service.toneVolume, equals(0.4));
      expect(service.isAnyAmbientActive, isTrue);

      service.muteAll();
      expect(service.isAnyAmbientActive, isFalse);
      expect(service.rainVolume, equals(0.0));
      expect(service.campfireVolume, equals(0.0));
    });

    testWidgets('AmbientMixerSheet renders sliders and presets cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AmbientMixerSheet(),
          ),
        ),
      );

      expect(find.text('Ambience & Focus Mixer'), findsOneWidget);
      expect(find.text('Rainfall'), findsOneWidget);
      expect(find.text('Campfire'), findsOneWidget);
      expect(find.text('Coffee Shop'), findsOneWidget);
      expect(find.text('Ocean Waves'), findsOneWidget);
      expect(find.text('Binaural Tone Generator'), findsOneWidget);
      expect(find.text('Rainy Night'), findsOneWidget);
      expect(find.text('Deep Focus'), findsOneWidget);
    });
  });
}
