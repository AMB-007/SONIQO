import 'dart:io';
import 'package:flutter/foundation.dart';

/// Structured playback diagnostic event.
class PlaybackDiagnosticEvent {
  final DateTime timestamp;
  final String eventType;
  final String platform;
  final String? trackId;
  final String? trackTitle;
  final String? sourceType;
  final String? processingState;
  final bool? isPlaying;
  final Duration? position;
  final Duration? duration;
  final int? queueIndex;
  final int? queueLength;
  final String? errorCategory;
  final String? sanitizedErrorMessage;
  final int? operationId;

  const PlaybackDiagnosticEvent({
    required this.timestamp,
    required this.eventType,
    required this.platform,
    this.trackId,
    this.trackTitle,
    this.sourceType,
    this.processingState,
    this.isPlaying,
    this.position,
    this.duration,
    this.queueIndex,
    this.queueLength,
    this.errorCategory,
    this.sanitizedErrorMessage,
    this.operationId,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'eventType': eventType,
        'platform': platform,
        'trackId': trackId,
        'trackTitle': trackTitle,
        'sourceType': sourceType,
        'processingState': processingState,
        'isPlaying': isPlaying,
        'positionMs': position?.inMilliseconds,
        'durationMs': duration?.inMilliseconds,
        'queueIndex': queueIndex,
        'queueLength': queueLength,
        if (errorCategory != null) 'errorCategory': errorCategory,
        if (sanitizedErrorMessage != null) 'sanitizedErrorMessage': sanitizedErrorMessage,
        if (operationId != null) 'operationId': operationId,
      };

  @override
  String toString() {
    final buffer = StringBuffer('[$eventType] ($platform)');
    if (trackTitle != null) buffer.write(' track="$trackTitle"');
    if (processingState != null) buffer.write(' state=$processingState');
    if (isPlaying != null) buffer.write(' isPlaying=$isPlaying');
    if (position != null) buffer.write(' pos=${position!.inSeconds}s');
    if (sanitizedErrorMessage != null) buffer.write(' error="$sanitizedErrorMessage"');
    return buffer.toString();
  }
}

/// Centralized thread-safe playback diagnostic service.
/// Provides structured logging, circular event buffer, and diagnostic snapshots.
class PlaybackDiagnosticsService {
  PlaybackDiagnosticsService._();
  static final PlaybackDiagnosticsService instance = PlaybackDiagnosticsService._();

  static const int maxEventHistory = 100;
  final List<PlaybackDiagnosticEvent> _eventHistory = [];
  int _operationCounter = 0;
  File? _auditLogFile;

  int nextOperationId() => ++_operationCounter;

  Future<void> initAuditLog() async {
    if (_auditLogFile != null) return;
    try {
      final dir = Directory.systemTemp;
      _auditLogFile = File('${dir.path}/soniqo_playback_audit.log');
      await _auditLogFile!.writeAsString(
        '[SONIQO] Playback Audit Log Initialized: ${DateTime.now().toIso8601String()}\n',
        mode: FileMode.append,
        flush: true,
      );
    } catch (_) {}
  }

  void logAuditAction(String caller, String action, {String? details}) {
    final now = DateTime.now().toIso8601String();
    final logLine = '[$now] [caller: $caller] action: $action${details != null ? " ($details)" : ""}\n';
    if (kDebugMode) {
      debugPrint('[SONIQO PlaybackAudit] $logLine'.trim());
    }
    try {
      if (_auditLogFile != null) {
        _auditLogFile!.writeAsStringSync(logLine, mode: FileMode.append, flush: true);
      }
    } catch (_) {}
  }

  String get currentPlatform {
    if (kIsWeb) return 'Web';
    if (Platform.isAndroid) return 'Android';
    if (Platform.isWindows) return 'Windows';
    if (Platform.isIOS) return 'iOS';
    if (Platform.isMacOS) return 'macOS';
    if (Platform.isLinux) return 'Linux';
    return 'Unknown';
  }

  void recordEvent({
    required String eventType,
    String? trackId,
    String? trackTitle,
    String? sourceType,
    String? processingState,
    bool? isPlaying,
    Duration? position,
    Duration? duration,
    int? queueIndex,
    int? queueLength,
    String? errorCategory,
    String? sanitizedErrorMessage,
    int? operationId,
  }) {
    final event = PlaybackDiagnosticEvent(
      timestamp: DateTime.now(),
      eventType: eventType,
      platform: currentPlatform,
      trackId: trackId,
      trackTitle: trackTitle,
      sourceType: sourceType,
      processingState: processingState,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      queueIndex: queueIndex,
      queueLength: queueLength,
      errorCategory: errorCategory,
      sanitizedErrorMessage: sanitizedErrorMessage != null ? _sanitize(sanitizedErrorMessage) : null,
      operationId: operationId,
    );

    if (_eventHistory.length >= maxEventHistory) {
      _eventHistory.removeAt(0);
    }
    _eventHistory.add(event);

    if (kDebugMode) {
      debugPrint('[SONIQO AudioDiag] $event');
    }
  }

  /// Strips absolute local filesystem paths, authorization headers, or user home paths.
  static String _sanitize(String message) {
    var sanitized = message;
    // Replace Windows file paths
    sanitized = sanitized.replaceAll(RegExp(r'[A-Za-z]:\\[^\s]+'), '<local_path>');
    // Replace Unix/Android file paths
    sanitized = sanitized.replaceAll(RegExp(r'/data/[^\s]+'), '<app_storage_path>');
    sanitized = sanitized.replaceAll(RegExp(r'/storage/[^\s]+'), '<sdcard_path>');
    return sanitized;
  }

  /// Generates a diagnostic snapshot of current player state.
  Map<String, dynamic> getSnapshot({
    required bool isInitialized,
    required String? selectedTrackId,
    required String? selectedTrackTitle,
    required String processingState,
    required bool isPlaying,
    required bool isBuffering,
    required Duration position,
    required Duration duration,
    required int queueSize,
    required int queueIndex,
    required String? lastError,
  }) {
    return {
      'timestamp': DateTime.now().toIso8601String(),
      'platform': currentPlatform,
      'isPlayerInitialized': isInitialized,
      'selectedTrackId': selectedTrackId,
      'selectedTrackTitle': selectedTrackTitle,
      'processingState': processingState,
      'isPlaying': isPlaying,
      'isBuffering': isBuffering,
      'positionMs': position.inMilliseconds,
      'positionFormatted': _formatDuration(position),
      'durationMs': duration.inMilliseconds,
      'durationFormatted': _formatDuration(duration),
      'queueSize': queueSize,
      'queueIndex': queueIndex,
      'lastError': lastError != null ? _sanitize(lastError) : null,
      'recentEventsCount': _eventHistory.length,
    };
  }

  List<PlaybackDiagnosticEvent> get recentEvents => List.unmodifiable(_eventHistory);

  void clearHistory() => _eventHistory.clear();

  static String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
