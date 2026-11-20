import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../services/performance_monitor_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import 'equalizer_view.dart';
import 'home_view.dart';
import 'library_view.dart';
import 'now_playing_view.dart';
import 'playlists_view.dart';
import 'profile_view.dart';

/// Central mobile application shell coordinating 5-destination bottom navigation,
/// persistent luxury mini-player, state preservation via IndexedStack, and Android back button handling.
class MusicMainShell extends StatefulWidget {
  const MusicMainShell({super.key});

  @override
  State<MusicMainShell> createState() => _MusicMainShellState();
}

class _MusicMainShellState extends State<MusicMainShell> {
  DateTime? _lastBackPressTime;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeManager.instance,
      builder: (context, _) {
        final controller = MusicPlayerScope.of(context);
        final theme = context.soniqo;
        final currentSong = controller.currentSong;
        final navIndex = controller.navIndex.clamp(0, 4);
        const screenNames = ['Home', 'Library', 'Playlists', 'Equalizer', 'Profile'];
        PerformanceMonitorService.instance.setCurrentScreen(screenNames[navIndex]);

        final destinations = const [
          HomeView(key: ValueKey('home')),
          LibraryView(key: ValueKey('library')),
          PlaylistsView(key: ValueKey('playlists')),
          EqualizerView(key: ValueKey('equalizer')),
          ProfileView(key: ValueKey('profile')),
        ];

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;

            // If not on Home tab, navigate back to Home first
            if (controller.navIndex != 0) {
              controller.setNavIndex(0);
              return;
            }

            // Double back press to exit behavior on Android
            final now = DateTime.now();
            if (_lastBackPressTime == null || now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
              _lastBackPressTime = now;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Press back again to exit SONIQO'),
                  duration: Duration(seconds: 2),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            } else {
              Navigator.of(context).pop();
            }
          },
          child: PremiumAppScaffold(
            body: Column(
              children: [
                if (controller.isSafeMode)
                  InkWell(
                    onTap: () => _showSafeModeDialog(context, controller, theme),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.surfaceRaised,
                        border: Border(bottom: BorderSide(color: theme.border, width: 0.8)),
                      ),
                      child: SafeArea(
                        bottom: false,
                        child: Row(
                          children: [
                            Icon(Icons.shield_outlined, size: 16, color: theme.textPrimary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Safe mode: tap for details',
                                style: TextStyle(
                                  color: theme.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded, size: 16, color: theme.textSecondary),
                          ],
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: IndexedStack(
                    index: navIndex,
                    children: destinations,
                  ),
                ),
              ],
            ),
            miniPlayer: (currentSong != null)
                ? PremiumMiniPlayer(
                    song: currentSong,
                    isPlaying: controller.isPlaying,
                    position: controller.currentPosition,
                    positionListenable: controller.positionNotifier,
                    duration: controller.currentDuration,
                    isShuffle: controller.isShuffleEnabled,
                    onShuffleToggle: () {
                      controller.toggleShuffle();
                      ScaffoldMessenger.of(context).hideCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          behavior: SnackBarBehavior.floating,
                          duration: const Duration(seconds: 1),
                          backgroundColor: theme.surfaceRaised,
                          content: Text(
                            controller.isShuffleEnabled ? 'Shuffle on' : 'Shuffle off',
                            style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                      );
                    },
                    onPlayPause: () => controller.togglePlayPause(),
                    onNext: () => controller.nextSong(),
                    onTap: () {
                      Navigator.of(context).push(
                        PageRouteBuilder(
                          opaque: true,
                          transitionDuration: const Duration(milliseconds: 280),
                          reverseTransitionDuration: const Duration(milliseconds: 240),
                          pageBuilder: (ctx, anim, secAnim) => const NowPlayingView(),
                          transitionsBuilder: (ctx, anim, secAnim, child) {
                            final slide = Tween<Offset>(
                              begin: const Offset(0.0, 1.0),
                              end: Offset.zero,
                            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
                            final fade = Tween<double>(
                              begin: 0.0,
                              end: 1.0,
                            ).animate(CurvedAnimation(parent: anim, curve: const Interval(0.0, 0.65, curve: Curves.easeOut)));
                            return SlideTransition(
                              position: slide,
                              child: FadeTransition(opacity: fade, child: child),
                            );
                          },
                        ),
                      );
                    },
                  )
                : null,
            bottomNavigationBar: PremiumBottomNavigation(
              currentIndex: navIndex,
              onTap: (index) {
                controller.setNavIndex(index);
              },
            ),
          ),
        );
      },
    );
  }

  void _showSafeModeDialog(BuildContext context, MusicPlayerController controller, dynamic theme) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.surfaceRaised,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        title: Text(
          'Safe Mode Active',
          style: TextStyle(color: theme.textPrimary, fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Text(
          'SONIQO recovered from an abnormal exit (${controller.safeModeReason ?? "abnormal termination"}). Background scans and artwork regeneration are paused for 60 seconds to safeguard performance.',
          style: TextStyle(color: theme.textSecondary, fontSize: 13, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              controller.dismissSafeMode();
            },
            child: Text('Dismiss', style: TextStyle(color: theme.textPrimary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              controller.resetQueueAndState();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Playback queue reset')),
              );
            },
            child: Text('Reset Queue', style: TextStyle(color: theme.textPrimary)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              controller.resetDatabaseCorrupted();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Database reset')),
              );
            },
            child: Text('Reset Database', style: TextStyle(color: theme.textPrimary)),
          ),
        ],
      ),
    );
  }
}
