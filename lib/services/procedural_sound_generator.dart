import 'dart:math';
import 'dart:typed_data';

/// Procedural audio synthesis engine generating seamless looping 16-bit PCM WAV audio.
/// Generates realistic ambient soundscapes (Rain, Campfire, Coffee Shop, Waves) and
/// precise binaural/sine focus tones without any external assets or network calls.
class ProceduralSoundGenerator {
  ProceduralSoundGenerator._();

  static const int sampleRate = 22050; // Optimized sample rate for light CPU/memory footprint

  /// Synthesizes a seamless looping Rain soundscape (filtered pink noise + droplets).
  static Uint8List generateRainWav({double durationSeconds = 5.0}) {
    final int totalSamples = (sampleRate * durationSeconds).toInt();
    final Int16List pcmSamples = Int16List(totalSamples * 2); // Stereo

    final Random rng = Random(42);
    double b0 = 0.0, b1 = 0.0, b2 = 0.0; // Pink noise filter states

    for (int i = 0; i < totalSamples; i++) {
      // 1. Continuous pink noise for soft rain hiss
      final white = (rng.nextDouble() * 2.0 - 1.0);
      b0 = 0.99886 * b0 + white * 0.0555179;
      b1 = 0.99332 * b1 + white * 0.0750759;
      b2 = 0.96900 * b2 + white * 0.1538520;
      final pink = (b0 + b1 + b2 + white * 0.5362) * 0.25;

      // 2. Random soft droplet impacts
      double droplet = 0.0;
      if (rng.nextDouble() < 0.008) {
        droplet = (rng.nextDouble() * 2.0 - 1.0) * 0.6;
      }

      // Smooth loop boundary window (fade in/out over 0.2s)
      final envelope = _calculateLoopEnvelope(i, totalSamples, fadeSamples: (sampleRate * 0.2).toInt());
      final sampleL = ((pink + droplet) * envelope).clamp(-1.0, 1.0);
      final sampleR = ((pink * 0.9 + droplet * 0.8) * envelope).clamp(-1.0, 1.0);

      pcmSamples[i * 2] = (sampleL * 24000).toInt();
      pcmSamples[i * 2 + 1] = (sampleR * 24000).toInt();
    }

    return _encodeWav(pcmSamples, numChannels: 2, sampleRate: sampleRate);
  }

  /// Synthesizes a cozy Campfire soundscape (low wood rumble + intermittent crackles & pops).
  static Uint8List generateCampfireWav({double durationSeconds = 5.0}) {
    final int totalSamples = (sampleRate * durationSeconds).toInt();
    final Int16List pcmSamples = Int16List(totalSamples * 2);

    final Random rng = Random(101);
    double lowRumble = 0.0;

    for (int i = 0; i < totalSamples; i++) {
      // Low frequency warm rumble
      final white = (rng.nextDouble() * 2.0 - 1.0) * 0.15;
      lowRumble = lowRumble * 0.98 + white * 0.02;

      // Intermittent wood pops and ember sizzles
      double crackle = 0.0;
      if (rng.nextDouble() < 0.003) {
        // Sharp snap
        crackle = (rng.nextDouble() > 0.5 ? 0.85 : -0.85) * (0.5 + rng.nextDouble() * 0.5);
      } else if (rng.nextDouble() < 0.015) {
        // Ember sizzle
        crackle = (rng.nextDouble() * 2.0 - 1.0) * 0.3;
      }

      final envelope = _calculateLoopEnvelope(i, totalSamples, fadeSamples: (sampleRate * 0.2).toInt());
      final outL = ((lowRumble + crackle) * envelope).clamp(-1.0, 1.0);
      final outR = ((lowRumble + crackle * 0.85) * envelope).clamp(-1.0, 1.0);

      pcmSamples[i * 2] = (outL * 26000).toInt();
      pcmSamples[i * 2 + 1] = (outR * 26000).toInt();
    }

    return _encodeWav(pcmSamples, numChannels: 2, sampleRate: sampleRate);
  }

  /// Synthesizes an ambient Coffee Shop murmur (diffuse acoustic room resonance + warm murmur).
  static Uint8List generateCoffeeShopWav({double durationSeconds = 6.0}) {
    final int totalSamples = (sampleRate * durationSeconds).toInt();
    final Int16List pcmSamples = Int16List(totalSamples * 2);

    final Random rng = Random(777);
    double filter1 = 0.0, filter2 = 0.0;

    for (int i = 0; i < totalSamples; i++) {
      final t = i / sampleRate;
      // Multi-layer warm vowel hums
      final hum = sin(2 * pi * 130 * t) * 0.08 +
          sin(2 * pi * 220 * t) * 0.05 +
          sin(2 * pi * 330 * t) * 0.03;

      final noise = (rng.nextDouble() * 2.0 - 1.0) * 0.2;
      filter1 = filter1 * 0.94 + noise * 0.06;
      filter2 = filter2 * 0.90 + filter1 * 0.10;

      final envelope = _calculateLoopEnvelope(i, totalSamples, fadeSamples: (sampleRate * 0.25).toInt());
      final outL = ((filter2 * 1.5 + hum) * envelope).clamp(-1.0, 1.0);
      final outR = ((filter2 * 1.4 + hum * 0.9) * envelope).clamp(-1.0, 1.0);

      pcmSamples[i * 2] = (outL * 22000).toInt();
      pcmSamples[i * 2 + 1] = (outR * 22000).toInt();
    }

    return _encodeWav(pcmSamples, numChannels: 2, sampleRate: sampleRate);
  }

  /// Synthesizes rhythmic Ocean Waves swell (low period sweeping noise).
  static Uint8List generateWavesWav({double durationSeconds = 8.0}) {
    final int totalSamples = (sampleRate * durationSeconds).toInt();
    final Int16List pcmSamples = Int16List(totalSamples * 2);

    final Random rng = Random(999);
    double lowPass = 0.0;

    for (int i = 0; i < totalSamples; i++) {
      final t = i / sampleRate;
      // 0.125 Hz wave swell period (one full 8-second wave rise and fall)
      final swell = (sin(2 * pi * 0.125 * t - pi / 2) + 1.0) / 2.0;

      final white = (rng.nextDouble() * 2.0 - 1.0);
      lowPass = lowPass * 0.92 + white * 0.08;

      final wave = lowPass * (0.2 + 0.8 * pow(swell, 1.6));
      final envelope = _calculateLoopEnvelope(i, totalSamples, fadeSamples: (sampleRate * 0.3).toInt());

      final outL = (wave * envelope).clamp(-1.0, 1.0);
      final outR = (wave * 0.95 * envelope).clamp(-1.0, 1.0);

      pcmSamples[i * 2] = (outL * 25000).toInt();
      pcmSamples[i * 2 + 1] = (outR * 25000).toInt();
    }

    return _encodeWav(pcmSamples, numChannels: 2, sampleRate: sampleRate);
  }

  /// Synthesizes a pure stereo Sine / Binaural tone.
  /// [baseFrequencyHz]: Carrier frequency (e.g. 200 Hz).
  /// [binauralBeatOffsetHz]: Difference in Hz between left & right ears (e.g. 5 Hz for Theta/Focus).
  static Uint8List generateBinauralToneWav({
    double baseFrequencyHz = 216.0,
    double binauralBeatOffsetHz = 6.0,
    double durationSeconds = 4.0,
  }) {
    final int totalSamples = (sampleRate * durationSeconds).toInt();
    final Int16List pcmSamples = Int16List(totalSamples * 2);

    final freqL = baseFrequencyHz;
    final freqR = baseFrequencyHz + binauralBeatOffsetHz;

    for (int i = 0; i < totalSamples; i++) {
      final t = i / sampleRate;
      final left = sin(2 * pi * freqL * t);
      final right = sin(2 * pi * freqR * t);

      final envelope = _calculateLoopEnvelope(i, totalSamples, fadeSamples: (sampleRate * 0.15).toInt());

      pcmSamples[i * 2] = (left * 18000 * envelope).toInt();
      pcmSamples[i * 2 + 1] = (right * 18000 * envelope).toInt();
    }

    return _encodeWav(pcmSamples, numChannels: 2, sampleRate: sampleRate);
  }

  // =========================================================================
  // Helper Methods
  // =========================================================================

  static double _calculateLoopEnvelope(int sampleIndex, int totalSamples, {required int fadeSamples}) {
    if (sampleIndex < fadeSamples) {
      return sampleIndex / fadeSamples;
    } else if (sampleIndex > totalSamples - fadeSamples) {
      return (totalSamples - sampleIndex) / fadeSamples;
    }
    return 1.0;
  }

  static Uint8List _encodeWav(Int16List pcmData, {required int numChannels, required int sampleRate}) {
    final int byteRate = sampleRate * numChannels * 2;
    final int blockAlign = numChannels * 2;
    final int dataSize = pcmData.length * 2;
    final int chunkSize = 36 + dataSize;

    final ByteData header = ByteData(44);
    // RIFF chunk descriptor
    header.setUint8(0, 0x52); // 'R'
    header.setUint8(1, 0x49); // 'I'
    header.setUint8(2, 0x46); // 'F'
    header.setUint8(3, 0x46); // 'F'
    header.setUint32(4, chunkSize, Endian.little);
    header.setUint8(8, 0x57); // 'W'
    header.setUint8(9, 0x41); // 'A'
    header.setUint8(10, 0x56); // 'V'
    header.setUint8(11, 0x45); // 'E'

    // 'fmt ' sub-chunk
    header.setUint8(12, 0x66); // 'f'
    header.setUint8(13, 0x6D); // 'm'
    header.setUint8(14, 0x74); // 't'
    header.setUint8(15, 0x20); // ' '
    header.setUint32(16, 16, Endian.little); // Subchunk1Size for PCM
    header.setUint16(20, 1, Endian.little); // AudioFormat (1 = PCM)
    header.setUint16(22, numChannels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(28, byteRate, Endian.little);
    header.setUint16(32, blockAlign, Endian.little);
    header.setUint16(34, 16, Endian.little); // BitsPerSample

    // 'data' sub-chunk
    header.setUint8(36, 0x64); // 'd'
    header.setUint8(37, 0x61); // 'a'
    header.setUint8(38, 0x74); // 't'
    header.setUint8(39, 0x61); // 'a'
    header.setUint32(40, dataSize, Endian.little);

    final Uint8List wavBytes = Uint8List(44 + dataSize);
    wavBytes.setRange(0, 44, header.buffer.asUint8List());

    final Uint8List pcmBytes = pcmData.buffer.asUint8List();
    wavBytes.setRange(44, 44 + dataSize, pcmBytes);

    return wavBytes;
  }
}

