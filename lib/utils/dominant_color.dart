import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Offline dominant color extractor that samples a downscaled version of artwork
/// to extract a vivid, pleasing ambient color for backgrounds and shadows.
class DominantColorExtractor {
  static final Map<String, Color> _cache = {};

  /// Returns cached or extracted dominant color from artwork.
  /// Falls back deterministically to AppColors if no artwork or on error.
  static Future<Color> extractColor({
    required String key,
    Uint8List? bytes,
    String? path,
  }) async {
    if (_cache.containsKey(key)) {
      return _cache[key]!;
    }

    try {
      Uint8List? rawBytes = bytes;
      if ((rawBytes == null || rawBytes.isEmpty) && path != null && path.isNotEmpty) {
        final file = File(path);
        if (await file.exists()) {
          rawBytes = await file.readAsBytes();
        }
      }

      if (rawBytes != null && rawBytes.isNotEmpty) {
        // Downscale to 16x16 thumbnail for instantaneous offline decoding
        final codec = await ui.instantiateImageCodec(
          rawBytes,
          targetWidth: 16,
          targetHeight: 16,
        );
        final frame = await codec.getNextFrame();
        final byteData = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);

        if (byteData != null) {
          int totalR = 0;
          int totalG = 0;
          int totalB = 0;
          int sampleCount = 0;

          // Loop over sampled pixels (RGBA)
          for (int i = 0; i < byteData.lengthInBytes; i += 4) {
            final r = byteData.getUint8(i);
            final g = byteData.getUint8(i + 1);
            final b = byteData.getUint8(i + 2);
            final a = byteData.getUint8(i + 3);

            if (a < 128) continue; // Skip transparent pixels

            // Perceived luminance
            final lum = (r * 299 + g * 587 + b * 114) ~/ 1000;
            // Ignore pure black/white to focus on chromatic tones
            if (lum > 24 && lum < 232) {
              totalR += r;
              totalG += g;
              totalB += b;
              sampleCount++;
            }
          }

          if (sampleCount > 0) {
            final avgR = (totalR / sampleCount).round().clamp(0, 255);
            final avgG = (totalG / sampleCount).round().clamp(0, 255);
            final avgB = (totalB / sampleCount).round().clamp(0, 255);
            final extracted = Color.fromARGB(255, avgR, avgG, avgB);
            _cache[key] = extracted;
            return extracted;
          }
        }
      }
    } catch (_) {
      // Fallback on decode failure
    }

    final fallback = AppColors.deterministicColor(key);
    _cache[key] = fallback;
    return fallback;
  }
}

