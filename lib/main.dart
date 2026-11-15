import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:audio_service/audio_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';
import 'services/artwork_cache_service.dart';
import 'services/local_database_service.dart';
import 'services/playback_diagnostics_service.dart';
import 'services/soniqo_audio_handler.dart';
import 'theme/app_theme.dart';
import 'theme/theme_manager.dart';

/// Appends a crash or diagnostic message to the local offline crash log file.
Future<void> _logErrorToLocalFile(String message, [StackTrace? stackTrace]) async {
  try {
    final docDir = await getApplicationDocumentsDirectory();
    final logFile = File('${docDir.path}/soniqo_crash.log');
    final timestamp = DateTime.now().toIso8601String();
    final entry = '[$timestamp] $message\n${stackTrace ?? ''}\n----------------------------------------\n';
    await logFile.writeAsString(entry, mode: FileMode.append, flush: true);
  } catch (_) {
    // Failsafe: avoid cascading errors
  }
}

Future<void> main() async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    unawaited(PlaybackDiagnosticsService.instance.initAuditLog().catchError((_) {}));

    // Global Flutter framework error handling
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      final msg = 'FlutterError: ${details.exceptionAsString()}';
      debugPrint('[SONIQO CrashLogger] $msg');
      unawaited(_logErrorToLocalFile(msg, details.stack));
    };

    // Platform dispatcher error handling (asynchronous unhandled errors)
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      final msg = 'PlatformDispatcher Error: $error';
      debugPrint('[SONIQO CrashLogger] $msg');
      unawaited(_logErrorToLocalFile(msg, stack));
      return true; // Handled
    };

    // Initialize SQLite FFI on Windows and Linux desktop
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // Initialize background audio playback and Android MediaSession notification service
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        // Pre-cache fallback artwork so Android MediaSession always has a valid artwork cover
        unawaited(ArtworkCacheService.ensureDefaultArtworkFile().catchError((_) => null));

        await AudioService.init(
          builder: () => SoniqoAudioHandler(),
          config: const AudioServiceConfig(
            androidNotificationChannelId: 'com.soniqo.playback.audio_v4',
            androidNotificationChannelName: 'SONIQO Playback',
            androidNotificationChannelDescription: 'SONIQO Music Player background playback controls',
            androidNotificationIcon: 'drawable/ic_stat_soniqo',
            notificationColor: AppColors.accent,
            artDownscaleWidth: 512,
            artDownscaleHeight: 512,
            androidShowNotificationBadge: false,
            androidNotificationOngoing: false,
            androidStopForegroundOnPause: true,
            androidNotificationClickStartsActivity: true,
          ),
        );
      } catch (e, st) {
        debugPrint('[SONIQO] AudioService initialization notice: $e');
        unawaited(_logErrorToLocalFile('AudioService.init error: $e', st));
      }
    }

    // Synchronously restore theme and skin level BEFORE first frame to eliminate color flashing
    try {
      final db = LocalDatabaseService.instance;
      final themeId = await db.getSetting('soniqo_active_theme_world');
      final skinExplicit = await db.getSetting('soniqo_skin_level_explicit');
      String? skinLevel = await db.getSetting('soniqo_skin_level');
      if (skinExplicit != 'true') {
        skinLevel = 'fullWorld';
        await db.setSetting('soniqo_skin_level', 'fullWorld');
      }
      final iconSwitch = await db.getSetting('soniqo_dynamic_icon_switch');
      final nightSwitch = await db.getSetting('soniqo_auto_night_switch');
      await ThemeManager.instance.init(
        initialThemeId: themeId,
        skinLevel: skinLevel,
        iconSwitch: iconSwitch == 'true',
        nightSwitch: nightSwitch == 'true',
      );
    } catch (_) {}

    runApp(const MusicPlayerApp());
  }, (error, stack) {
    debugPrint('[SONIQO Uncaught Zone Error] $error');
    unawaited(_logErrorToLocalFile('Zone error: $error', stack));
  });
}
