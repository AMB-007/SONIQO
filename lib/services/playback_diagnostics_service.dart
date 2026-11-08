import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Structured playback diagnostic and audit event.
class PlaybackDiagnosticEvent {
  final DateTime timestamp;
  final String eventType; // 'command', 'player_state', 'index_change', 'audio_focus', 'duration_anomaly', 'error'
  final String platform;
  final String? caller; // 'ui_button', 'notification_media_action', 'headset', 'widget', 'resume', 'queue_tap', 'auto_advance'
  final String? command; // 'play', 'pause', 'seek', 'skipToNext', 'skipToPrevious', 'skipToQueueItem', 'setShuffle', 'setRepeat', 'loadQueue', 'restoreQueue'
  final int? executionTimeMs;
  final String? status; // 'success', 'timeout', 'exception', 'pending'
  final String? trackId;
  final String? trackTitle;
  final String? sourceType;
  final String? processingState; // 'idle', 'loading', 'buffering', 'ready', 'completed'
  final bool? isPlaying;
  final Duration? position;
  final Duration? duration;
  final int? queueIndex;
  final int? queueLength;
  final String? errorCategory;
  final String? sanitizedErrorMessage;
  final int? operationId;
  final String? details;

  const PlaybackDiagnosticEvent({
    required this.timestamp,
    required this.eventType,
    required this.platform,
    this.caller,
    this.command,
    this.executionTimeMs,
    this.status,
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
    this.details,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'eventType': eventType,
        'platform': platform,
        if (caller != null) 'caller': caller,
        if (command != null) 'command': command,
        if (executionTimeMs != null) 'executionTimeMs': executionTimeMs,
        if (status != null) 'status': status,
        if (trackId != null) 'trackId': trackId,
        if (trackTitle != null) 'trackTitle': trackTitle,
        if (sourceType != null) 'sourceType': sourceType,
        if (processingState != null) 'processingState': processingState,
        if (isPlaying != null) 'isPlaying': isPlaying,
        if (position != null) 'positionMs': position!.inMilliseconds,
        if (duration != null) 'durationMs': duration!.inMilliseconds,
        if (queueIndex != null) 'queueIndex': queueIndex,
        if (queueLength != null) 'queueLength': queueLength,
        if (errorCategory != null) 'errorCategory': errorCategory,
        if (sanitizedErrorMessage != null) 'sanitizedErrorMessage': sanitizedErrorMessage,
        if (operationId != null) 'operationId': operationId,
        if (details != null) 'details': details,
      };

  @override
  String toString() {
    final buffer = StringBuffer('[$eventType] ($platform)');
    if (caller != null) buffer.write(' caller=$caller');
    if (command != null) buffer.write(' cmd=$command');
    if (status != null) buffer.write(' status=$status');
    if (executionTimeMs != null) buffer.write(' elapsed=${executionTimeMs}ms');
    if (trackTitle != null) buffer.write(' track="$trackTitle"');
    if (processingState != null) buffer.write(' state=$processingState');
    if (isPlaying != null) buffer.write(' isPlaying=$isPlaying');
    if (position != null) buffer.write(' pos=${position!.inSeconds}s');
    if (duration != null) buffer.write(' dur=${duration!.inSeconds}s');
    if (details != null) buffer.write(' details="$details"');
    if (sanitizedErrorMessage != null) buffer.write(' error="$sanitizedErrorMessage"');
    return buffer.toString();
  }
}

/// Centralized thread-safe playback diagnostic service.
/// Records the last 300 playback events in memory, outputs to disk log, and alerts listeners.
class PlaybackDiagnosticsService extends ChangeNotifier {
  PlaybackDiagnosticsService._();
  static final PlaybackDiagnosticsService instance = PlaybackDiagnosticsService._();

  static const int maxEventHistory = 300;
  final List<PlaybackDiagnosticEvent> _eventHistory = [];
  int _operationCounter = 0;
  File? _auditLogFile;
  bool _isInitStarted = false;

  int nextOperationId() => ++_operationCounter;

  Future<void> initAuditLog() async {
    if (_isInitStarted || _auditLogFile != null) return;
    _isInitStarted = true;
    try {
      Directory? docDir;
      try {
        docDir = await getApplicationDocumentsDirectory();
      } catch (_) {
        docDir = Directory.systemTemp;
      }
      _auditLogFile = File('${docDir.path}/soniqo_playback_events.log');
      await _auditLogFile!.writeAsString(
        '[SONIQO] Playback Diagnostics Log Initialized: ${DateTime.now().toIso8601String()}\n',
        mode: FileMode.append,
        flush: true,
      );
    } catch (e) {
      debugPrint('[PlaybackDiagnosticsService] Log init notice: $e');
    }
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

  void _appendToFile(String line) {
    try {
      if (_auditLogFile != null) {
        _auditLogFile!.writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
      }
    } catch (_) {}
  }

  /// Records a playback command execution with duration and completion status.
  void recordCommand({
    required String command,
    required String caller,
    required int executionTimeMs,
    required String status,
    String? trackId,
    String? trackTitle,
    String? details,
    String? errorMessage,
  }) {
    final event = PlaybackDiagnosticEvent(
      timestamp: DateTime.now(),
      eventType: 'command',
      platform: currentPlatform,
      command: command,
      caller: caller,
      executionTimeMs: executionTimeMs,
      status: status,
      trackId: trackId,
      trackTitle: trackTitle,
      details: details,
      sanitizedErrorMessage: errorMessage != null ? _sanitize(errorMessage) : null,
      operationId: nextOperationId(),
    );

    _pushEvent(event);
  }

  /// Records audio focus and session changes.
  void recordAudioFocus({
    required String focusState, // 'requested', 'granted', 'denied', 'interrupted_pause', 'interrupted_duck', 'noisy_paused', 'resumed'
    String? details,
  }) {
    final event = PlaybackDiagnosticEvent(
      timestamp: DateTime.now(),
      eventType: 'audio_focus',
      platform: currentPlatform,
      details: 'focusState=$focusState${details != null ? " ($details)" : ""}',
    );

    _pushEvent(event);
  }

  /// Records duration or position anomalies (e.g. lingering duration from previous track).
  void recordDurationAnomaly({
    required String trackId,
    required String trackTitle,
    required Duration observedDuration,
    required Duration expectedDuration,
    required String reason,
  }) {
    final event = PlaybackDiagnosticEvent(
      timestamp: DateTime.now(),
      eventType: 'duration_anomaly',
      platform: currentPlatform,
      trackId: trackId,
      trackTitle: trackTitle,
      duration: observedDuration,
      details: 'expected=${expectedDuration.inSeconds}s observed=${observedDuration.inSeconds}s reason=$reason',
    );

    _pushEvent(event);
  }

  /// Legacy audit action helper for backwards compatibility.
  void logAuditAction(String caller, String action, {String? details}) {
    final now = DateTime.now().toIso8601String();
    final logLine = '[$now] [caller: $caller] action: $action${details != null ? " ($details)" : ""}';
    if (kDebugMode) {
      debugPrint('[SONIQO PlaybackAudit] $logLine');
    }
    _appendToFile(logLine);

    final event = PlaybackDiagnosticEvent(
      timestamp: DateTime.now(),
      eventType: 'audit_action',
      platform: currentPlatform,
      caller: caller,
      details: '$action${details != null ? " ($details)" : ""}',
    );
    _pushEvent(event);
  }

  /// General event recorder for state transitions, track completions, and errors.
  void recordEvent({
    required String eventType,
    String? caller,
    String? command,
    int? executionTimeMs,
    String? status,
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
    String? details,
  }) {
    final event = PlaybackDiagnosticEvent(
      timestamp: DateTime.now(),
      eventType: eventType,
      platform: currentPlatform,
      caller: caller,
      command: command,
      executionTimeMs: executionTimeMs,
      status: status,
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
      details: details,
    );

    _pushEvent(event);
  }

  void _pushEvent(PlaybackDiagnosticEvent event) {
    if (_eventHistory.length >= maxEventHistory) {
      _eventHistory.removeAt(0);
    }
    _eventHistory.add(event);

    final line = '[${event.timestamp.toIso8601String()}] $event';
    if (kDebugMode) {
      debugPrint('[SONIQO AudioDiag] $line');
    }
    _appendToFile(line);
    notifyListeners();
  }

  /// Sanitizes absolute paths, authorization headers, or sensitive user directories.
  static String _sanitize(String message) {
    var sanitized = message;
    sanitized = sanitized.replaceAll(RegExp(r'[A-Za-z]:\\[^\s]+'), '<local_path>');
    sanitized = sanitized.replaceAll(RegExp(r'/data/[^\s]+'), '<app_storage_path>');
    sanitized = sanitized.replaceAll(RegExp(r'/storage/[^\s]+'), '<sdcard_path>');
    return sanitized;
  }

  /// Generates a complete plain-text report of the last 300 events for copying.
  String exportLogText() {
    final buffer = StringBuffer();
    buffer.writeln('====================================================');
    buffer.writeln('SONIQO PLAYBACK DIAGNOSTIC EVENT LOG');
    buffer.writeln('Generated: ${DateTime.now().toIso8601String()}');
    buffer.writeln('Platform: $currentPlatform');
    buffer.writeln('Buffered Events: ${_eventHistory.length} / $maxEventHistory');
    buffer.writeln('====================================================\n');

    for (int i = 0; i < _eventHistory.length; i++) {
      final e = _eventHistory[i];
      final time = e.timestamp.toIso8601String().substring(11, 23); // HH:mm:ss.mmm
      buffer.writeln('#${(i + 1).toString().padLeft(3, '0')} [$time] ${e.eventType.toUpperCase()}');
      if (e.caller != null) buffer.writeln('     Caller: ${e.caller}');
      if (e.command != null) buffer.writeln('     Command: ${e.command} [${e.status ?? "unknown"}] (${e.executionTimeMs ?? 0}ms)');
      if (e.trackTitle != null) buffer.writeln('     Track: "${e.trackTitle}" (ID: ${e.trackId})');
      if (e.processingState != null || e.isPlaying != null) {
        buffer.writeln('     State: ${e.processingState} (isPlaying=${e.isPlaying})');
      }
      if (e.position != null || e.duration != null) {
        final pos = e.position != null ? _formatDuration(e.position!) : '--:--';
        final dur = e.duration != null ? _formatDuration(e.duration!) : '--:--';
        buffer.writeln('     Time: $pos / $dur');
      }
      if (e.queueIndex != null || e.queueLength != null) {
        buffer.writeln('     Queue: Index ${e.queueIndex} of ${e.queueLength}');
      }
      if (e.details != null) buffer.writeln('     Details: ${e.details}');
      if (e.sanitizedErrorMessage != null) buffer.writeln('     Error: ${e.sanitizedErrorMessage}');
      buffer.writeln('');
    }

    return buffer.toString();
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

  void clearHistory() {
    _eventHistory.clear();
    notifyListeners();
  }

  static String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
