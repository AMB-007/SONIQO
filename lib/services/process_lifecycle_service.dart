import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'playback_diagnostics_service.dart';

/// Represents a single historical process termination event captured by Android ActivityManager
/// or local app lifecycle monitoring.
class ProcessExitRecord {
  final String reason;
  final int reasonCode;
  final DateTime timestamp;
  final String description;
  final int importance;
  final int status;
  final int pss; // in KB
  final int rss; // in KB
  final String processName;

  const ProcessExitRecord({
    required this.reason,
    required this.reasonCode,
    required this.timestamp,
    required this.description,
    required this.importance,
    required this.status,
    required this.pss,
    required this.rss,
    required this.processName,
  });

  bool get isAbnormal {
    final r = reason.toUpperCase();
    return r.contains('CRASH') ||
        r.contains('ANR') ||
        r.contains('LOW_MEMORY') ||
        r.contains('EXCESSIVE');
  }

  String get formattedMemory {
    if (pss > 0) {
      final mb = (pss / 1024.0).toStringAsFixed(1);
      return '$mb MB';
    }
    return 'N/A';
  }

  String get formattedTime {
    final local = timestamp.toLocal();
    final d = '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
    final t = '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}:${local.second.toString().padLeft(2, '0')}';
    return '$d $t';
  }

  Map<String, dynamic> toMap() => {
        'reason': reason,
        'reasonCode': reasonCode,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'description': description,
        'importance': importance,
        'status': status,
        'pss': pss,
        'rss': rss,
        'processName': processName,
      };

  factory ProcessExitRecord.fromMap(Map<dynamic, dynamic> map) {
    DateTime ts;
    final rawTs = map['timestamp'];
    if (rawTs is int) {
      ts = DateTime.fromMillisecondsSinceEpoch(rawTs);
    } else if (rawTs is String) {
      ts = DateTime.tryParse(rawTs) ?? DateTime.now();
    } else {
      ts = DateTime.now();
    }

    return ProcessExitRecord(
      reason: (map['reason'] as String?) ?? 'UNKNOWN',
      reasonCode: (map['reasonCode'] as num?)?.toInt() ?? 0,
      timestamp: ts,
      description: (map['description'] as String?) ?? '',
      importance: (map['importance'] as num?)?.toInt() ?? 0,
      status: (map['status'] as num?)?.toInt() ?? 0,
      pss: (map['pss'] as num?)?.toInt() ?? 0,
      rss: (map['rss'] as num?)?.toInt() ?? 0,
      processName: (map['processName'] as String?) ?? '',
    );
  }

  String toFormattedLogLine() {
    return '[$formattedTime] REASON: $reason (code $reasonCode) | MEM: $formattedMemory | IMPORTANCE: $importance | STATUS: $status | DESC: ${description.isNotEmpty ? description : "None"}';
  }
}

/// Manages historical process exit reasons from Android 11+ ActivityManager,
/// native crash logs, and safe start mode orchestration.
class ProcessLifecycleService extends ChangeNotifier {
  static final ProcessLifecycleService instance = ProcessLifecycleService._internal();
  ProcessLifecycleService._internal();

  static const _channel = MethodChannel('com.soniqo.diagnostics');
  final List<ProcessExitRecord> _exitRecords = [];
  bool _isSafeMode = false;
  String? _safeModeReason;
  Timer? _safeModeTimer;
  bool _initialized = false;

  List<ProcessExitRecord> get exitRecords => List.unmodifiable(_exitRecords);
  bool get isSafeMode => _isSafeMode;
  String? get safeModeReason => _safeModeReason;

  Future<void> initLifecycleDiagnostics() async {
    if (_initialized) return;
    _initialized = true;

    try {
      // 1. Ingest any native JVM/C++ crash logs left behind by UncaughtExceptionHandler
      await _checkNativeCrashLog();

      // 2. Fetch Android 11+ historical exit reasons via platform channel
      final platformExits = await _fetchPlatformExitReasons();

      // 3. Load locally persisted exit reasons from disk
      final localExits = await _loadLocalExitRecords();

      // 4. Merge, deduplicate by timestamp, and sort newest-first (limit to 20)
      final all = <int, ProcessExitRecord>{};
      for (final r in localExits) {
        all[r.timestamp.millisecondsSinceEpoch] = r;
      }
      for (final r in platformExits) {
        all[r.timestamp.millisecondsSinceEpoch] = r;
      }

      _exitRecords.clear();
      _exitRecords.addAll(all.values.toList()..sort((a, b) => b.timestamp.compareTo(a.timestamp)));
      if (_exitRecords.length > 20) {
        _exitRecords.removeRange(20, _exitRecords.length);
      }

      // Persist the combined top 20 records
      await _saveLocalExitRecords(_exitRecords);

      // 5. Evaluate if the previous exit was abnormal
      if (_exitRecords.isNotEmpty) {
        final lastExit = _exitRecords.first;
        if (lastExit.isAbnormal) {
          _isSafeMode = true;
          _safeModeReason = '${lastExit.reason} (${lastExit.formattedTime})';
          PlaybackDiagnosticsService.instance.recordEvent(
            eventType: 'safe_mode_activated',
            details: 'Safe start triggered by abnormal exit: ${lastExit.reason} at ${lastExit.formattedTime}',
          );

          // Safe mode automatically expires after 60 seconds
          _safeModeTimer?.cancel();
          _safeModeTimer = Timer(const Duration(seconds: 60), () {
            _isSafeMode = false;
            notifyListeners();
          });
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('[ProcessLifecycleService] initLifecycleDiagnostics notice: $e');
    }
  }

  Future<void> _checkNativeCrashLog() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final nativeCrash = await _channel.invokeMethod<String?>('getNativeCrashLog');
      if (nativeCrash != null && nativeCrash.trim().isNotEmpty) {
        final docDir = await getApplicationDocumentsDirectory();
        final crashFile = File('${docDir.path}/soniqo_crash.log');
        await crashFile.writeAsString(nativeCrash, mode: FileMode.append, flush: true);
        PlaybackDiagnosticsService.instance.recordEvent(
          eventType: 'native_crash_logged',
          details: 'Captured native/JVM crash: ${nativeCrash.split('\n').first}',
        );
      }
    } catch (_) {}
  }

  Future<List<ProcessExitRecord>> _fetchPlatformExitReasons() async {
    if (kIsWeb || !Platform.isAndroid) return [];
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getHistoricalExitReasons');
      if (raw == null) return [];
      return raw.map((item) => ProcessExitRecord.fromMap(Map<dynamic, dynamic>.from(item as Map))).toList();
    } catch (e) {
      debugPrint('[ProcessLifecycleService] fetchPlatformExitReasons: $e');
      return [];
    }
  }

  Future<File> _getExitLogFile() async {
    final docDir = await getApplicationDocumentsDirectory();
    return File('${docDir.path}/soniqo_exit_reasons.json');
  }

  Future<List<ProcessExitRecord>> _loadLocalExitRecords() async {
    try {
      final file = await _getExitLogFile();
      if (!file.existsSync()) return [];
      final content = await file.readAsString();
      if (content.trim().isEmpty) return [];
      final list = jsonDecode(content) as List<dynamic>;
      return list.map((item) => ProcessExitRecord.fromMap(item as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveLocalExitRecords(List<ProcessExitRecord> records) async {
    try {
      final file = await _getExitLogFile();
      final jsonList = records.map((r) => r.toMap()).toList();
      await file.writeAsString(jsonEncode(jsonList), flush: true);
    } catch (_) {}
  }

  void dismissSafeMode() {
    _isSafeMode = false;
    _safeModeTimer?.cancel();
    notifyListeners();
  }

  String exportLogAsString() {
    if (_exitRecords.isEmpty) {
      return 'No historical process exit records recorded.\n';
    }
    final buffer = StringBuffer();
    buffer.writeln('=== SONIQO HISTORICAL PROCESS EXITS (LAST 20) ===');
    for (int i = 0; i < _exitRecords.length; i++) {
      buffer.writeln('#${i + 1} ${_exitRecords[i].toFormattedLogLine()}');
    }
    return buffer.toString();
  }

  @visibleForTesting
  void setMockExitRecords(List<ProcessExitRecord> records) {
    _exitRecords.clear();
    _exitRecords.addAll(records);
    if (_exitRecords.isNotEmpty && _exitRecords.first.isAbnormal) {
      _isSafeMode = true;
      _safeModeReason = '${_exitRecords.first.reason} (${_exitRecords.first.formattedTime})';
    } else {
      _isSafeMode = false;
    }
    notifyListeners();
  }
}
