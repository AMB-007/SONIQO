import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/services/equalizer_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 4: Equalizer Expansion & DSP Architecture Tests', () {
    late EqualizerService eq;

    setUp(() {
      eq = EqualizerService.instance;
    });

    test('10-band default initialization is preserved with standard frequencies', () {
      expect(eq.bands.length, 10);
      expect(eq.bands.first.centerFreqHz, 31);
      expect(eq.bands.last.centerFreqHz, 16000);
      expect(eq.bandMode, EqBandMode.ten);
    });

    test('5-Band mode sliding toggle exposes 5 consolidated bands and maps gains', () async {
      await eq.setBandMode(EqBandMode.five);
      expect(eq.bandMode, EqBandMode.five);

      final fiveBands = eq.activeBands;
      expect(fiveBands.length, 5);
      expect(fiveBands[0].centerFreqHz, 60);
      expect(fiveBands[1].centerFreqHz, 250);
      expect(fiveBands[2].centerFreqHz, 1000);
      expect(fiveBands[3].centerFreqHz, 4000);
      expect(fiveBands[4].centerFreqHz, 16000);

      // Setting gain in 5-band mode sets pairs in the underlying 10-band array
      await eq.setFiveBandGain(0, 6.0); // 60 Hz -> affects 31 Hz (idx 0) and 62 Hz (idx 1)
      expect(eq.bands[0].gainDb, 6.0);
      expect(eq.bands[1].gainDb, 6.0);

      // Revert to 10-band
      await eq.setBandMode(EqBandMode.ten);
      expect(eq.activeBands.length, 10);
    });

    test('A/B Compare toggle engages Flat bypass and cleanly restores original curve', () async {
      await eq.resetToFlat();
      await eq.setBandGain(0, 7.5);
      await eq.setBandGain(4, -3.0);
      await eq.setBassBoost(0.8);
      await eq.setPreampDb(4.5);

      expect(eq.isAbComparing, false);
      expect(eq.bands[0].gainDb, 7.5);
      expect(eq.bassBoost, 0.8);

      // Engage A/B Compare (Switch from A to B: Flat Bypass)
      await eq.toggleAbCompare();
      expect(eq.isAbComparing, true);
      expect(eq.bands.every((b) => b.gainDb == 0.0), true);
      expect(eq.bassBoost, 0.0);
      expect(eq.preampDb, 0.0);

      // Disengage A/B Compare (Switch from B back to A: Restore curve)
      await eq.toggleAbCompare();
      expect(eq.isAbComparing, false);
      expect(eq.bands[0].gainDb, 7.5);
      expect(eq.bands[4].gainDb, -3.0);
      expect(eq.bassBoost, 0.8);
      expect(eq.preampDb, 4.5);
    });

    test('Audio Output Profiles maintain isolated settings per device profile', () async {
      await eq.setOutputProfile(AudioOutputProfile.speaker);
      expect(eq.currentProfile, AudioOutputProfile.speaker);
      await eq.setBassBoost(0.2);
      await eq.setBandGain(0, 2.0);

      // Switch to Wired
      await eq.setOutputProfile(AudioOutputProfile.wired);
      expect(eq.currentProfile, AudioOutputProfile.wired);
      await eq.setBassBoost(0.9);
      await eq.setBandGain(0, 8.0);
      expect(eq.bassBoost, 0.9);
      expect(eq.bands[0].gainDb, 8.0);

      // Switch back to Speaker and verify Speaker profile was restored
      await eq.setOutputProfile(AudioOutputProfile.speaker);
      expect(eq.currentProfile, AudioOutputProfile.speaker);
      expect(eq.bassBoost, 0.2);
      expect(eq.bands[0].gainDb, 2.0);
    });

    test('Loudness/Preamp clamps accurately between -12 dB and +12 dB', () async {
      await eq.setPreampDb(15.0);
      expect(eq.preampDb, 12.0);

      await eq.setPreampDb(-20.0);
      expect(eq.preampDb, -12.0);

      await eq.setPreampDb(3.5);
      expect(eq.preampDb, 3.5);
    });
  });
}
