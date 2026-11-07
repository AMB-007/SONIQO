import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:path_provider/path_provider.dart';

/// Performance snapshot data for an isolated route or screen context.
class ScreenPerformanceRecord {
  final String screenName;
  int frameCount = 0;
  int jankyFrameCount = 0; // > 16.6ms
  int droppedFrameCount = 0; // > 100ms
  double totalBuildMs = 0;
  double totalRasterMs = 0;
  double totalFrameMs = 0;
  double worstFrameMs = 0;
  final List<double> _recentFrameDurations = [];

  ScreenPerformanceRecord(this.screenName);

  void recordTiming(FrameTiming timing) {
    frameCount++;
    final buildMs = timing.buildDuration.inMicroseconds / 1000.0;
    final rasterMs = timing.rasterDuration.inMicroseconds / 1000.0;
    final totalMs = timing.totalSpan.inMicroseconds / 1000.0;

    totalBuildMs += buildMs;
    totalRasterMs += rasterMs;
    totalFrameMs += totalMs;

    if (totalMs > worstFrameMs) {
      worstFrameMs = totalMs;
    }

    if (totalMs > 16.66) {
      jankyFrameCount++;
    }
    if (totalMs > 100.0) {
      droppedFrameCount++;
    }

    _recentFrameDurations.add(totalMs);
    if (_recentFrameDurations.length > 500) {
      _recentFrameDurations.removeAt(0);
    }
  }

  double get avgBuildMs => frameCount > 0 ? totalBuildMs / frameCount : 0.0;
  double get avgRasterMs => frameCount > 0 ? totalRasterMs / frameCount : 0.0;
  double get avgTotalMs => frameCount > 0 ? totalFrameMs / frameCount : 0.0;
  double get jankyPercentage => frameCount > 0 ? (jankyFrameCount / frameCount) * 100.0 : 0.0;

  double get p90Ms {
    if (_recentFrameDurations.isEmpty) return 0.0;
    final sorted = List<double>.from(_recentFrameDurations)..sort();
    final idx = (sorted.length * 0.90).floor().clamp(0, sorted.length - 1);
    return sorted[idx];
  }

  double get p99Ms {
    if (_recentFrameDurations.isEmpty) return 0.0;
    final sorted = List<double>.from(_recentFrameDurations)..sort();
    final idx = (sorted.length * 0.99).floor().clamp(0, sorted.length - 1);
    return sorted[idx];
  }
}

/// Central frame monitor and developer telemetry harness for SONIQO.
/// Automatically collects frame build/raster timings, tracks per-screen budgets,
/// manages `perfSafeMode` (bypassing visual shaders/particles for diagnosis),
/// and exports plaintext benchmark logs.
class PerformanceMonitorService extends ChangeNotifier {
  static final PerformanceMonitorService instance = PerformanceMonitorService._();
  PerformanceMonitorService._();

  bool _isMonitoring = false;
  bool _perfSafeMode = false;
  String _currentScreen = 'Home';
  TimingsCallback? _timingsCallback;

  final Map<String, ScreenPerformanceRecord> _screenRecords = {};
  final List<FrameTiming> _rollingTimings = [];
  static const int _maxRollingTimings = 18000; // ~5 mins @ 60fps

  bool get isMonitoring => _isMonitoring;
  bool get isPerfSafeMode => _perfSafeMode;
  String get currentScreen => _currentScreen;
  Map<String, ScreenPerformanceRecord> get screenRecords => Map.unmodifiable(_screenRecords);

  /// Starts frame timings collection via SchedulerBinding.
  void startMonitoring() {
    if (_isMonitoring) return;
    _isMonitoring = true;

    _timingsCallback = (List<FrameTiming> timings) {
      if (!_isMonitoring) return;
      for (final timing in timings) {
        _rollingTimings.add(timing);
        if (_rollingTimings.length > _maxRollingTimings) {
          _rollingTimings.removeAt(0);
        }

        final record = _screenRecords.putIfAbsent(
          _currentScreen,
          () => ScreenPerformanceRecord(_currentScreen),
        );
        record.recordTiming(timing);
      }
      notifyListeners();
    };

    SchedulerBinding.instance.addTimingsCallback(_timingsCallback!);
    notifyListeners();
  }

  /// Stops frame timings collection.
  void stopMonitoring() {
    if (!_isMonitoring) return;
    _isMonitoring = false;
    if (_timingsCallback != null) {
      SchedulerBinding.instance.removeTimingsCallback(_timingsCallback!);
      _timingsCallback = null;
    }
    notifyListeners();
  }

  /// Toggles frame timings collection.
  void toggleMonitoring() {
    if (_isMonitoring) {
      stopMonitoring();
    } else {
      startMonitoring();
    }
  }

  /// Sets the currently active screen context for granular metrics grouping.
  void setCurrentScreen(String screen) {
    if (_currentScreen == screen) return;
    _currentScreen = screen;
  }

  /// Toggles Performance Safe Mode (disables textures, particles, shaders, blur, and tilt).
  void setPerfSafeMode(bool enabled) {
    if (_perfSafeMode == enabled) return;
    _perfSafeMode = enabled;
    notifyListeners();
  }

  /// Clears recorded frame data.
  void resetMetrics() {
    _screenRecords.clear();
    _rollingTimings.clear();
    notifyListeners();
  }

  /// Generates a structured markdown/plaintext performance report table.
  String generateReport() {
    final buffer = StringBuffer();
    buffer.writeln('================================================================');
    buffer.writeln('SONIQO PERFORMANCE DIAGNOSTIC REPORT');
    buffer.writeln('Timestamp: ${DateTime.now().toIso8601String()}');
    buffer.writeln('Perf Safe Mode: ${_perfSafeMode ? "ON" : "OFF"}');
    buffer.writeln('Total Sampled Frames: ${_rollingTimings.length}');
    buffer.writeln('================================================================');
    buffer.writeln('');
    buffer.writeln(
      'Screen/Route'.padRight(20) +
      'Frames'.padLeft(8) +
      'Avg(ms)'.padLeft(10) +
      'p90(ms)'.padLeft(10) +
      'p99(ms)'.padLeft(10) +
      'Worst'.padLeft(10) +
      '>16.6ms%'.padLeft(10) +
      '>100ms'.padLeft(8),
    );
    buffer.writeln('-' * 86);

    for (final entry in _screenRecords.entries) {
      final rec = entry.value;
      buffer.writeln(
        rec.screenName.padRight(20) +
        rec.frameCount.toString().padLeft(8) +
        rec.avgTotalMs.toStringAsFixed(1).padLeft(10) +
        rec.p90Ms.toStringAsFixed(1).padLeft(10) +
        rec.p99Ms.toStringAsFixed(1).padLeft(10) +
        rec.worstFrameMs.toStringAsFixed(1).padLeft(10) +
        '${rec.jankyPercentage.toStringAsFixed(1)}%'.padLeft(10) +
        rec.droppedFrameCount.toString().padLeft(8),
      );
    }
    buffer.writeln('================================================================');
    return buffer.toString();
  }

  /// Persists the report to local device file storage and returns the destination path.
  Future<String> saveReportToFile() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/soniqo_performance_report.txt');
      final report = generateReport();
      await file.writeAsString(report, flush: true);
      return file.path;
    } catch (e) {
      return 'Failed to save: $e';
    }
  }
}

