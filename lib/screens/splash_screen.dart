import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/soniqo_brand_assets.dart';
import 'music_main_shell.dart';

/// The authoritative SONIQO 2.0 branded opening experience.
/// An intentional, rhythmic startup animation where the harmonic sound emblem
/// unfolds quietly from obsidian, resolving into the porcelain wordmark,
/// then seamlessly transitioning into the MusicMainShell.
class SoniqoSplashScreen extends StatefulWidget {
  const SoniqoSplashScreen({super.key});

  @override
  State<SoniqoSplashScreen> createState() => _SoniqoSplashScreenState();
}

class _SoniqoSplashScreenState extends State<SoniqoSplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _emblemProgress;
  late final Animation<double> _wordmarkOpacity;
  late final Animation<double> _wordmarkSpacing;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    // 1. Emblem harmonic unfold (0ms to 750ms)
    _emblemProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.70, curve: Curves.easeOutCubic),
    );

    // 2. Wordmark fade-in (550ms to 900ms)
    _wordmarkOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.50, 0.85, curve: Curves.easeIn),
    );

    // 3. Wordmark subtle typographic contraction (550ms to 950ms)
    _wordmarkSpacing = Tween<double>(begin: 8.0, end: 4.5).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.50, 0.90, curve: Curves.easeOutCubic),
      ),
    );

    _controller.forward();

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateToApp();
      }
    });
  }

  void _navigateToApp() {
    if (_hasNavigated || !mounted) return;
    _hasNavigated = true;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const MusicMainShell(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect user's reduced-motion preference
    final mediaQuery = MediaQuery.of(context);
    if (mediaQuery.disableAnimations && !_hasNavigated) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _navigateToApp());
    }

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated Sound Emblem
                SoniqoEmblem(
                  size: 80,
                  color: AppColors.primaryText,
                  progress: _emblemProgress.value,
                  showOrbitalRing: true,
                ),
                const SizedBox(height: 28),

                // Animated Wordmark
                Opacity(
                  opacity: _wordmarkOpacity.value,
                  child: SoniqoWordmark(
                    fontSize: 22,
                    color: AppColors.primaryText,
                    letterSpacing: _wordmarkSpacing.value,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),

                // Minimal Brand Ethos
                Opacity(
                  opacity: (_wordmarkOpacity.value * 0.7).clamp(0.0, 1.0),
                  child: const Text(
                    'SOUND IN ITS PUREST FORM',
                    style: TextStyle(
                      fontFamily: 'sans-serif',
                      fontSize: 9.5,
                      letterSpacing: 2.4,
                      color: AppColors.mutedText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

