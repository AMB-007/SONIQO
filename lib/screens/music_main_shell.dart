import 'package:flutter/material.dart';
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

        final destinations = [
          HomeView(key: ValueKey('home_${theme.pack.id}_${theme.skinLevel.name}')),
          LibraryView(key: ValueKey('library_${theme.pack.id}_${theme.skinLevel.name}')),
          PlaylistsView(key: ValueKey('playlists_${theme.pack.id}_${theme.skinLevel.name}')),
          EqualizerView(key: ValueKey('equalizer_${theme.pack.id}_${theme.skinLevel.name}')),
          ProfileView(key: ValueKey('profile_${theme.pack.id}_${theme.skinLevel.name}')),
        ];

        final isEqualizerTab = navIndex == 3;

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
            body: IndexedStack(
              index: navIndex,
              children: destinations,
            ),
            miniPlayer: (!isEqualizerTab && currentSong != null)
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
            bottomNavigationBar: !isEqualizerTab
                ? PremiumBottomNavigation(
                    currentIndex: navIndex,
                    onTap: (index) {
                      controller.setNavIndex(index);
                    },
                  )
                : null,
          ),
        );
      },
    );
  }
}
