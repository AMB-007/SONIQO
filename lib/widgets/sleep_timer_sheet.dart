import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../theme/theme_manager.dart';

/// Bottom sheet allowing users to set or cancel an offline sleep timer.
class SleepTimerSheet extends StatelessWidget {
  final MusicPlayerController controller;

  const SleepTimerSheet({super.key, required this.controller});

  static Future<void> show(BuildContext context, MusicPlayerController controller) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => SleepTimerSheet(controller: controller),
    );
  }

  void _safeHaptic() {
    try {
      _safeHaptic();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final isTimerActive = controller.isSleepTimerActive;
    final remaining = controller.sleepTimerRemaining;
    final isEndOfTrack = controller.isSleepTimerEndOfTrack;

    String? statusSubtitle;
    if (isEndOfTrack) {
      statusSubtitle = 'Playback will pause after current track ends';
    } else if (remaining != null && remaining.inSeconds > 0) {
      final mins = remaining.inMinutes;
      final secs = remaining.inSeconds % 60;
      statusSubtitle = 'Stopping in ${mins}m ${secs}s';
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.surfaceRaised,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: theme.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title and Active Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sleep Timer',
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (statusSubtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          statusSubtitle,
                          style: TextStyle(
                            color: theme.accent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (isTimerActive)
                    TextButton(
                      onPressed: () {
                        _safeHaptic();
                        controller.cancelSleepTimer();
                        Navigator.of(context).pop();
                      },
                      child: Text(
                        'Turn Off',
                        style: TextStyle(
                          color: theme.accentDeep,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(color: theme.border, height: 1),
              const SizedBox(height: 10),

              // Timer Options
              _buildOption(context, '15 Minutes', const Duration(minutes: 15)),
              _buildOption(context, '30 Minutes', const Duration(minutes: 30)),
              _buildOption(context, '45 Minutes', const Duration(minutes: 45)),
              _buildOption(context, '60 Minutes', const Duration(minutes: 60)),
              _buildEndOfTrackOption(context),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOption(BuildContext context, String title, Duration duration) {
    final theme = context.soniqo;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.timer_outlined, color: theme.textSecondary, size: 22),
      title: Text(
        title,
        style: TextStyle(
          color: theme.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: () {
        _safeHaptic();
        controller.setSleepTimer(duration);
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sleep timer set for $title'),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  Widget _buildEndOfTrackOption(BuildContext context) {
    final theme = context.soniqo;
    final isSelected = controller.isSleepTimerEndOfTrack;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        Icons.music_off_outlined,
        color: isSelected ? theme.accent : theme.textSecondary,
        size: 22,
      ),
      title: Text(
        'End of Current Track',
        style: TextStyle(
          color: isSelected ? theme.accent : theme.textPrimary,
          fontSize: 15,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      onTap: () {
        _safeHaptic();
        controller.setSleepTimerEndOfTrack();
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sleep timer set: pause after current track'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }
}

