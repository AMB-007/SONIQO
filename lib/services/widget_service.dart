import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/song.dart';
import '../theme/theme_manager.dart';

/// Service syncing active track metadata and playback state to Android Home Screen Widgets.
class WidgetService {
  WidgetService._();
  static final WidgetService instance = WidgetService._();

  static const MethodChannel _channel = MethodChannel('com.soniqo.widget');

  static String _colorToHex(Color c) {
    final argb = c.toARGB32().toRadixString(16).padLeft(8, '0');
    return '#${argb.substring(2)}';
  }

  /// Sends updated track and mono theme data to native Android AppWidgets.
  Future<void> syncWidget({
    required Song? song,
    required bool isPlaying,
    SoniqoTheme? theme,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;

    try {
      final activeTheme = theme ?? ThemeManager.instance.activeTheme;

      await _channel.invokeMethod('updateWidget', {
        'title': song?.title ?? 'SONIQO',
        'artist': song?.artist ?? 'Offline Music Player',
        'isPlaying': isPlaying,
        'accentHex': _colorToHex(activeTheme.inverse),
        'bgHex': _colorToHex(activeTheme.background),
        'textHex': _colorToHex(activeTheme.textPrimary),
        'artworkPath': song?.artworkPath,
      });
    } catch (e) {
      debugPrint('[WidgetService] Notice syncing home screen widget: $e');
    }
  }
}
