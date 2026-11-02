import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Centralized runtime permission manager for Android 10, 11, 12, 13, and 14+.
/// Handles audio file access, legacy storage, and Android 13+ media/notification permissions.
class PermissionService {
  PermissionService._();

  /// Requests necessary audio read permissions depending on the active Android platform level.
  static Future<bool> requestStorageAndAudioPermissions() async {
    if (kIsWeb || !Platform.isAndroid) return true;

    try {
      // Android 13+ (API 33+) uses granular READ_MEDIA_AUDIO
      final audioStatus = await Permission.audio.status;
      if (audioStatus.isGranted) {
        return true;
      }

      // If audio permission is denied or not requested yet, request it
      final audioReq = await Permission.audio.request();
      if (audioReq.isGranted) {
        return true;
      }

      // Fallback for Android 12 and below (API <= 32): request standard storage
      final storageStatus = await Permission.storage.status;
      if (storageStatus.isGranted) {
        return true;
      }

      final storageReq = await Permission.storage.request();
      return storageReq.isGranted;
    } catch (e) {
      debugPrint('[PermissionService] Permission request notice: $e');
      // If permission handler fails on non-standard device, return true to let File access attempt proceed
      return true;
    }
  }

  /// Requests notification permission required for Android 13+ background playback controls.
  static Future<bool> requestNotificationPermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;

    try {
      final status = await Permission.notification.status;
      if (status.isGranted) return true;
      final req = await Permission.notification.request();
      return req.isGranted;
    } catch (e) {
      debugPrint('[PermissionService] Notification permission notice: $e');
      return true;
    }
  }

  /// Checks whether notification permission is granted for playback controls.
  static Future<bool> hasNotificationPermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      return await Permission.notification.isGranted;
    } catch (_) {
      return true;
    }
  }

  /// Directs the user to the system app settings to enable notifications or storage.
  static Future<bool> openAppSettingsPage() async {
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  /// Checks whether storage or audio permission is already granted.
  static Future<bool> hasAudioPermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      if (await Permission.audio.isGranted) return true;
      if (await Permission.storage.isGranted) return true;
      return false;
    } catch (_) {
      return true;
    }
  }
}

