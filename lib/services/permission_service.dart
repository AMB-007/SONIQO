import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Centralized runtime permission manager for Android 10, 11, 12, 13, and 14+.
/// Handles audio file access, legacy storage, Android 11+ All Files Access (MANAGE_EXTERNAL_STORAGE),
/// and Android 13+ media/notification permissions.
class PermissionService {
  PermissionService._();

  /// Requests necessary audio read permissions depending on the active Android platform level.
  static Future<bool> requestStorageAndAudioPermissions() async {
    if (kIsWeb || !Platform.isAndroid) return true;

    try {
      // 1. Check if we already have any form of storage access
      if (await hasAudioPermission()) {
        return true;
      }

      // 2. Android 13+ (API 33+) granular READ_MEDIA_AUDIO
      final audioStatus = await Permission.audio.status;
      if (!audioStatus.isGranted) {
        final audioReq = await Permission.audio.request();
        if (audioReq.isGranted) {
          return true;
        }
      } else {
        return true;
      }

      // 3. Android 12 and below (API <= 32) standard storage permission
      final storageStatus = await Permission.storage.status;
      if (!storageStatus.isGranted) {
        final storageReq = await Permission.storage.request();
        if (storageReq.isGranted) {
          return true;
        }
      } else {
        return true;
      }

      // 4. Android 11+ MANAGE_EXTERNAL_STORAGE check
      final manageStatus = await Permission.manageExternalStorage.status;
      if (manageStatus.isGranted) {
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('[PermissionService] Permission request notice: $e');
      // If permission handler fails on non-standard device, return true to let File access attempt proceed
      return true;
    }
  }

  /// Requests "All files access" (MANAGE_EXTERNAL_STORAGE) on Android 11+ (API 30+).
  /// This opens the system settings screen where the user can grant permission.
  static Future<bool> requestManageExternalStoragePermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      final status = await Permission.manageExternalStorage.status;
      if (status.isGranted) return true;
      final req = await Permission.manageExternalStorage.request();
      return req.isGranted;
    } catch (e) {
      debugPrint('[PermissionService] Manage external storage notice: $e');
      return false;
    }
  }

  /// Checks whether MANAGE_EXTERNAL_STORAGE is granted on Android 11+.
  static Future<bool> hasManageExternalStoragePermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      return await Permission.manageExternalStorage.isGranted;
    } catch (_) {
      return false;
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

  /// Checks whether storage, audio, or manage external storage permission is already granted.
  static Future<bool> hasAudioPermission() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      if (await Permission.audio.isGranted) return true;
      if (await Permission.storage.isGranted) return true;
      if (await Permission.manageExternalStorage.isGranted) return true;
      return false;
    } catch (_) {
      return true;
    }
  }

  /// Returns true if all relevant storage permissions are permanently denied,
  /// meaning the user must be guided to the system Settings page.
  static Future<bool> isStoragePermissionPermanentlyDenied() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final audioDenied = await Permission.audio.isPermanentlyDenied;
      final storageDenied = await Permission.storage.isPermanentlyDenied;
      final manageDenied = await Permission.manageExternalStorage.isPermanentlyDenied;

      // If either audio or storage is granted, we're not permanently blocked
      if (await hasAudioPermission()) return false;

      return audioDenied || storageDenied || manageDenied;
    } catch (_) {
      return false;
    }
  }
}
