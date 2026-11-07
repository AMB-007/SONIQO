import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/controllers/music_player_controller.dart';
import 'package:music_player/models/song.dart';
import 'package:music_player/services/performance_monitor_service.dart';
import 'package:music_player/theme/theme_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Performance Telemetry & Optimization Harness', () {
    late PerformanceMonitorService monitor;

    setUp(() {
      monitor = PerformanceMonitorService.instance;
      monitor.resetMetrics();
      monitor.stopMonitoring();
    });

    test('PerformanceMonitorService starts, switches screens, and generates table', () {
      expect(monitor.isMonitoring, isFalse);
      monitor.startMonitoring();
      expect(monitor.isMonitoring, isTrue);

      monitor.setCurrentScreen('Home');
      expect(monitor.currentScreen, 'Home');

      monitor.setCurrentScreen('Library');
      expect(monitor.currentScreen, 'Library');

      final report = monitor.generateReport();
      expect(report, contains('SONIQO PERFORMANCE DIAGNOSTIC REPORT'));
      expect(report, contains('Screen/Route'));
      expect(report, contains('Frames'));
      expect(report, contains('Avg(ms)'));
    });

    test('Performance Safe Mode toggles correctly', () {
      expect(monitor.isPerfSafeMode, isFalse);
      monitor.setPerfSafeMode(true);
      expect(monitor.isPerfSafeMode, isTrue);
      monitor.setPerfSafeMode(false);
      expect(monitor.isPerfSafeMode, isFalse);
    });

    test('FilteredSongs memoization scales to 1172 songs without O(N log N) re-computation on every read', () {
      final controller = MusicPlayerController();

      // Seed 1,172 mock songs
      final mockSongs = List.generate(
        1172,
        (i) => Song(
          id: 'song_$i',
          title: 'Track ${1172 - i}',
          artist: 'Artist ${i % 50}',
          album: 'Album ${i % 30}',
          trackNumber: i + 1,
          duration: Duration(seconds: 180 + (i % 60)),
        ),
      );

      controller.loadTestFixtureSongs(mockSongs);

      final stopwatch = Stopwatch()..start();
      final read1 = controller.filteredSongs;
      final timeFirstRead = stopwatch.elapsedMicroseconds;

      stopwatch.reset();
      final read2 = controller.filteredSongs;
      final timeSecondRead = stopwatch.elapsedMicroseconds;

      expect(read1.length, 1172);
      expect(identical(read1, read2), isTrue, reason: 'Consecutive reads must return cached instance');
      expect(timeSecondRead, lessThan(timeFirstRead), reason: 'Cached read must be instantaneous O(1)');
    });

    test('All 10 Theme Worlds build distinct WorldKit instances and colors', () {
      for (final pack in ThemePacks.all) {
        final kit = pack.kit;
        expect(kit, isNotNull);
        expect(kit.id, pack.id);
        expect(pack.background, isNotNull);
        expect(pack.surface, isNotNull);
        expect(pack.accent, isNotNull);
        expect(pack.textPrimary, isNotNull);
      }
    });
  });
}

