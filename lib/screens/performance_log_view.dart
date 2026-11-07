import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/performance_monitor_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';
import '../widgets/premium_components.dart';
import '../widgets/themed_surface.dart';

/// Screen displaying runtime frame build & raster times, p90/p99 latency,
/// per-screen frame tables, and diagnostic controls.
class PerformanceLogView extends StatelessWidget {
  const PerformanceLogView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final monitor = PerformanceMonitorService.instance;

    return ThemedBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: PremiumAppBar(
          title: 'Performance Telemetry',
          subtitle: 'Hardware Frame Budget & Jank Profiler',
          actions: [
            IconButton(
              icon: Icon(Icons.delete_sweep_rounded, color: theme.accent),
              tooltip: 'Reset Log',
              onPressed: () {
                monitor.resetMetrics();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Performance metrics reset.')),
                );
              },
            ),
          ],
        ),
        body: ListenableBuilder(
          listenable: monitor,
          builder: (context, _) {
            final records = monitor.screenRecords.values.toList();

            return ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                // 1. Controls & Mode Switches
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.surfaceRaised,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.border, width: 0.8),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        value: monitor.isMonitoring,
                        activeThumbColor: theme.onAccent,
                        activeTrackColor: theme.accent,
                        title: Text(
                          'Frame Timings Monitor',
                          style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: Text(
                          'Records SchedulerBinding build & raster execution times across routes',
                          style: TextStyle(color: theme.textSecondary, fontSize: 12),
                        ),
                        onChanged: (val) {
                          monitor.toggleMonitoring();
                        },
                      ),
                      const Divider(height: 12),
                      SwitchListTile.adaptive(
                        value: monitor.isPerfSafeMode,
                        activeThumbColor: theme.onAccent,
                        activeTrackColor: theme.accent,
                        title: Text(
                          'Performance Safe Mode',
                          style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: Text(
                          'Bypasses particle layers, shaders, blur, and tilt to isolate UI vs Data lag',
                          style: TextStyle(color: theme.textSecondary, fontSize: 12),
                        ),
                        onChanged: (val) {
                          monitor.setPerfSafeMode(val);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Action Buttons (Copy Report & Save to File)
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.accent,
                          foregroundColor: theme.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copy Report', style: TextStyle(fontWeight: FontWeight.w700)),
                        onPressed: () {
                          final report = monitor.generateReport();
                          Clipboard.setData(ClipboardData(text: report));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Performance report copied to clipboard.')),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.textPrimary,
                          side: BorderSide(color: theme.border, width: 1),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        icon: Icon(Icons.save_alt_rounded, color: theme.accent, size: 18),
                        label: const Text('Save to File', style: TextStyle(fontWeight: FontWeight.w600)),
                        onPressed: () async {
                          final path = await monitor.saveReportToFile();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Saved report to $path')),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 3. Screen Metrics Header
                Text(
                  'SCREEN-BY-SCREEN FRAME BUDGETS',
                  style: TextStyle(
                    color: theme.accent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),

                if (records.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: theme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.border, width: 0.8),
                    ),
                    child: Center(
                      child: Text(
                        monitor.isMonitoring
                            ? 'Monitoring active. Navigate across SONIQO to collect frame metrics.'
                            : 'Frame monitor is currently paused. Enable it above to record frame statistics.',
                        style: TextStyle(color: theme.textSecondary, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...records.map((rec) => _buildRecordCard(context, rec, theme)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildRecordCard(BuildContext context, ScreenPerformanceRecord rec, SoniqoTheme theme) {
    final isHealthy = rec.jankyPercentage < 5.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHealthy ? theme.border : theme.accent.withAlpha(120),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                rec.screenName,
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isHealthy ? AppColors.success.withAlpha(30) : theme.accent.withAlpha(30),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${rec.jankyPercentage.toStringAsFixed(1)}% Janky',
                  style: TextStyle(
                    color: isHealthy ? AppColors.success : theme.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _metricCol('Frames', rec.frameCount.toString(), theme),
              _metricCol('Avg Time', '${rec.avgTotalMs.toStringAsFixed(1)} ms', theme),
              _metricCol('p90', '${rec.p90Ms.toStringAsFixed(1)} ms', theme),
              _metricCol('p99', '${rec.p99Ms.toStringAsFixed(1)} ms', theme),
              _metricCol('Worst', '${rec.worstFrameMs.toStringAsFixed(1)} ms', theme),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricCol(String label, String value, SoniqoTheme theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: theme.textSecondary, fontSize: 10.5, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

