import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'app.dart';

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
  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Global Flutter framework error handling
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      final msg = 'FlutterError: ${details.exceptionAsString()}';
      debugPrint('[SONIQO CrashLogger] $msg');
      _logErrorToLocalFile(msg, details.stack);
    };

    // Platform dispatcher error handling (asynchronous unhandled errors)
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      final msg = 'PlatformDispatcher Error: $error';
      debugPrint('[SONIQO CrashLogger] $msg');
      _logErrorToLocalFile(msg, stack);
      return true; // Handled
    };

    // Initialize SQLite FFI on Windows and Linux desktop
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // Initialize Android Media3 / ExoPlayer background audio playback notification service
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await JustAudioBackground.init(
          androidNotificationChannelId: 'com.soniqo.playback.channel.audio',
          androidNotificationChannelName: 'SONIQO Playback',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
          // Use mipmap/ic_launcher to guarantee valid bitmap resource resolution across all Android versions
          androidNotificationIcon: 'mipmap/ic_launcher',
        );
      } catch (e, st) {
        debugPrint('[SONIQO] Background audio initialization notice: $e');
        _logErrorToLocalFile('JustAudioBackground.init error: $e', st);
      }
    }

    runApp(const MusicPlayerApp());
  }, (error, stack) {
    debugPrint('[SONIQO Uncaught Zone Error] $error');
    _logErrorToLocalFile('Zone error: $error', stack);
  });
}
