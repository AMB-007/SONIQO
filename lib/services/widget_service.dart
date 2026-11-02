import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/song.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';

/// Service syncing active track metadata, playback state, and theme tokens
/// to Android Home Screen Widgets (4x1 Pill, 4x2 Turntable, and 2x2 Cube).
class WidgetService {
  WidgetService._();
  static final WidgetService instance = WidgetService._();

  static const MethodChannel _channel = MethodChannel('com.soniqo.widget');

  static String _colorToHex(Color c) {
    final argb = c.toARGB32().toRadixString(16).padLeft(8, '0');
    // Extract RGB portion
    return '#${argb.substring(2)}';
  }

  /// Sends updated track and theme data to native Android AppWidgets.
  Future<void> syncWidget({
    required Song? song,
    required bool isPlaying,
    ThemedWorld? world,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;

    try {
      final activeWorld = world ?? ThemeManager.instance.activeWorld;

      await _channel.invokeMethod('updateWidget', {
        'title': song?.title ?? 'SONIQO Hi-Fi',
        'artist': song?.artist ?? 'Offline Music Player',
        'isPlaying': isPlaying,
        'accentHex': _colorToHex(activeWorld.accent),
        'bgHex': _colorToHex(activeWorld.surface),
        'textHex': _colorToHex(activeWorld.textPrimary),
        'artworkPath': song?.artworkPath,
        'themeName': activeWorld.displayName,
      });
    } catch (e) {
      debugPrint('[WidgetService] Notice syncing home screen widget: $e');
    }
  }
}
