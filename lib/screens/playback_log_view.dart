import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/playback_diagnostics_service.dart';
import '../theme/theme_manager.dart';

/// Developer Diagnostics: Real-time Playback Event Log Viewer.
/// Displays the last 300 structured playback commands, state transitions, audio-focus events,
/// and anomalies with instant copy-to-clipboard functionality.
class PlaybackLogView extends StatefulWidget {
  const PlaybackLogView({super.key});

  @override
  State<PlaybackLogView> createState() => _PlaybackLogViewState();
}

class _PlaybackLogViewState extends State<PlaybackLogView> {
  String _selectedFilter = 'all'; // 'all', 'command', 'player_state', 'audio_focus', 'error'

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;

    return Scaffold(
      backgroundColor: theme.background,
      appBar: AppBar(
        backgroundColor: theme.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: theme.textPrimary, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Playback Event Log',
          style: TextStyle(
            color: theme.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: theme.textSecondary, size: 22),
            tooltip: 'Clear Log',
            onPressed: () {
              PlaybackDiagnosticsService.instance.clearHistory();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Playback event log cleared'),
                  duration: Duration(seconds: 1),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.copy_all_rounded, color: theme.accent, size: 22),
            tooltip: 'Copy Log',
            onPressed: _copyLogToClipboard,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: PlaybackDiagnosticsService.instance,
        builder: (context, _) {
          final allEvents = PlaybackDiagnosticsService.instance.recentEvents;
          final filteredEvents = _selectedFilter == 'all'
              ? allEvents.reversed.toList()
              : allEvents.where((e) {
                  if (_selectedFilter == 'error') {
                    return e.eventType == 'error' ||
                        e.status == 'exception' ||
                        e.eventType == 'duration_anomaly';
                  }
                  return e.eventType == _selectedFilter;
                }).toList().reversed.toList();

          return Column(
            children: [
              // Summary and Action Bar
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                color: theme.surface,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${allEvents.length} events logged (300 max buffer)',
                          style: TextStyle(
                            color: theme.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        FilledButton.icon(
                          icon: const Icon(Icons.content_copy_rounded, size: 14),
                          label: const Text('Copy Log'),
                          style: FilledButton.styleFrom(
                            backgroundColor: theme.accent,
                            foregroundColor: theme.onAccent,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: _copyLogToClipboard,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('All', 'all', theme),
                          const SizedBox(width: 8),
                          _buildFilterChip('Commands', 'command', theme),
                          const SizedBox(width: 8),
                          _buildFilterChip('States', 'player_state', theme),
                          const SizedBox(width: 8),
                          _buildFilterChip('Audio Focus', 'audio_focus', theme),
                          const SizedBox(width: 8),
                          _buildFilterChip('Errors & Anomalies', 'error', theme),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: theme.border),

              // Events List
              Expanded(
                child: filteredEvents.isEmpty
                    ? Center(
                        child: Text(
                          'No events recorded for current filter',
                          style: TextStyle(color: theme.textDisabled, fontSize: 14),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        itemCount: filteredEvents.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (context, idx) {
                          final event = filteredEvents[idx];
                          return _buildEventCard(context, event, theme);
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, SoniqoTheme theme) {
    final isSelected = _selectedFilter == value;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => setState(() => _selectedFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? theme.accent.withAlpha(40) : theme.surfaceRaised,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? theme.accent : theme.border,
            width: isSelected ? 1.4 : 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? theme.accent : theme.textSecondary,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildEventCard(BuildContext context, PlaybackDiagnosticEvent event, SoniqoTheme theme) {
    final timeStr = event.timestamp.toIso8601String().substring(11, 23);
    final isError = event.eventType == 'error' ||
        event.status == 'exception' ||
        event.eventType == 'duration_anomaly';

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.surfaceRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isError ? theme.accent : theme.border.withAlpha(120),
          width: isError ? 1.2 : 0.7,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isError ? theme.accent.withAlpha(40) : theme.surface,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      event.eventType.toUpperCase(),
                      style: TextStyle(
                        color: isError ? theme.accent : theme.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  if (event.caller != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      'caller: ${event.caller}',
                      style: TextStyle(
                        color: theme.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
              Text(
                timeStr,
                style: TextStyle(
                  color: theme.textDisabled,
                  fontSize: 11,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (event.command != null) ...[
            Text(
              'Command: ${event.command} (${event.status}) [${event.executionTimeMs ?? 0}ms]',
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
          ],
          if (event.trackTitle != null) ...[
            Text(
              'Track: "${event.trackTitle}" (ID: ${event.trackId})',
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
          ],
          if (event.processingState != null || event.isPlaying != null) ...[
            Text(
              'State: ${event.processingState} | isPlaying: ${event.isPlaying}',
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 11.5,
              ),
            ),
            const SizedBox(height: 2),
          ],
          if (event.position != null || event.duration != null) ...[
            Text(
              'Time: ${_formatDuration(event.position)} / ${_formatDuration(event.duration)}',
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 11.5,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 2),
          ],
          if (event.details != null) ...[
            Text(
              event.details!,
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ],
          if (event.sanitizedErrorMessage != null) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'Error: ${event.sanitizedErrorMessage}',
                style: TextStyle(
                  color: theme.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _copyLogToClipboard() {
    final logText = PlaybackDiagnosticsService.instance.exportLogText();
    Clipboard.setData(ClipboardData(text: logText));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Playback event log copied to clipboard!'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static String _formatDuration(Duration? d) {
    if (d == null) return '--:--';
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
