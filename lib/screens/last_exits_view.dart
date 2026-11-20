import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/process_lifecycle_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/themed_surface.dart';

/// Screen displaying the last 20 Android process exit records
/// (ANR, crash, low-memory kill, user-requested, etc.) with full details and 1-tap clipboard export.
class LastExitsView extends StatefulWidget {
  const LastExitsView({super.key});

  @override
  State<LastExitsView> createState() => _LastExitsViewState();
}

class _LastExitsViewState extends State<LastExitsView> {
  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final lifecycleService = ProcessLifecycleService.instance;

    return ThemedBackground(
      showAmbient: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: theme.background,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: theme.textPrimary),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Last Exits',
            style: TextStyle(
              color: theme.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(color: theme.border, height: 0.8),
          ),
          actions: [
            TextButton.icon(
              icon: Icon(Icons.copy_rounded, size: 16, color: theme.textPrimary),
              label: Text(
                'Copy',
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () async {
                final log = lifecycleService.exportLogAsString();
                await Clipboard.setData(ClipboardData(text: log));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Exit logs copied to clipboard'),
                      duration: const Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: theme.surfaceRaised,
                    ),
                  );
                }
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: ListenableBuilder(
          listenable: lifecycleService,
          builder: (context, _) {
            final records = lifecycleService.exitRecords;
            if (records.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_outline_rounded, size: 48, color: theme.textSecondary),
                      const SizedBox(height: 16),
                      Text(
                        'No Exit Records',
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Android ActivityManager historical exit reasons will appear here after process termination events.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: theme.textSecondary,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: records.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final record = records[index];
                final isAbnormal = record.isAbnormal;

                return Container(
                  decoration: BoxDecoration(
                    color: theme.surfaceRaised,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(
                      color: isAbnormal ? theme.textPrimary : theme.border,
                      width: isAbnormal ? 1.4 : 0.8,
                    ),
                  ),
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isAbnormal ? theme.textPrimary : theme.surface,
                              borderRadius: BorderRadius.zero,
                              border: Border.all(color: theme.border, width: 0.8),
                            ),
                            child: Text(
                              record.reason,
                              style: TextStyle(
                                color: isAbnormal ? theme.background : theme.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '#${index + 1}',
                            style: TextStyle(
                              color: theme.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            record.formattedTime,
                            style: TextStyle(
                              color: theme.textSecondary,
                              fontSize: 11,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildMetric(theme, 'MEM', record.formattedMemory),
                          const SizedBox(width: 14),
                          _buildMetric(theme, 'IMPORTANCE', '${record.importance}'),
                          const SizedBox(width: 14),
                          _buildMetric(theme, 'STATUS', '${record.status}'),
                        ],
                      ),
                      if (record.description.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: theme.surface,
                            borderRadius: BorderRadius.zero,
                            border: Border.all(color: theme.border, width: 0.6),
                          ),
                          child: Text(
                            record.description,
                            style: TextStyle(
                              color: theme.textPrimary,
                              fontSize: 11,
                              fontFamily: 'monospace',
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildMetric(dynamic theme, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: theme.textSecondary,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          value,
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            fontFamily: 'monospace',
          ),
        ),
      ],
    );
  }
}
