import 'package:flutter/material.dart';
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

  static const List<Widget> _destinations = [
    HomeView(),
    LibraryView(),
    PlaylistsView(),
    EqualizerView(),
    ProfileView(),
  ];

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final currentSong = controller.currentSong;
    final navIndex = controller.navIndex.clamp(0, 4);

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
          children: _destinations,
        ),
        miniPlayer: currentSong != null
            ? PremiumMiniPlayer(
                song: currentSong,
                isPlaying: controller.isPlaying,
                position: controller.currentPosition,
                duration: controller.currentDuration,
                onPlayPause: () => controller.togglePlayPause(),
                onNext: () => controller.nextSong(),
                onTap: () {
                  Navigator.of(context).push(
                    PageRouteBuilder(
                      pageBuilder: (ctx, anim, secAnim) => const NowPlayingView(),
                      transitionsBuilder: (ctx, anim, secAnim, child) {
                        return SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.0, 1.0),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                          child: child,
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
  }
}
