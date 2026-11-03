import 'package:flutter/material.dart';
import '../theme/theme_pack.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/soniqo_brand_assets.dart';
import 'music_main_shell.dart';

/// The authoritative SONIQO 2.0 branded opening experience.
/// An intentional, rhythmic startup animation where the harmonic sound emblem
/// unfolds quietly, resolving into the wordmark, then smoothly fading into the app.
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
    // Short themed splash animation (650ms)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _emblemProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.70, curve: Curves.easeOutCubic),
    );

    _wordmarkOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.40, 0.85, curve: Curves.easeIn),
    );

    _wordmarkSpacing = Tween<double>(begin: 7.0, end: 4.5).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.40, 0.90, curve: Curves.easeOutCubic),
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
        transitionDuration: const Duration(milliseconds: 240),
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
    final soniqo = context.soniqo;
    final mediaQuery = MediaQuery.of(context);

    // Skip immediately under system reduce motion or in-app reduce effects
    bool skipEffects = mediaQuery.disableAnimations;
    try {
      if (MusicPlayerScope.of(context).reduceMotion) {
        skipEffects = true;
      }
    } catch (_) {}

    if (skipEffects && !_hasNavigated) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _navigateToApp());
    }

    return Scaffold(
      backgroundColor: soniqo.background,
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
                  color: soniqo.accent,
                  progress: _emblemProgress.value,
                  showOrbitalRing: true,
                ),
                const SizedBox(height: 28),

                // Animated Wordmark
                Opacity(
                  opacity: _wordmarkOpacity.value,
                  child: SoniqoWordmark(
                    fontSize: 22,
                    color: soniqo.textPrimary,
                    letterSpacing: _wordmarkSpacing.value,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),

                // Minimal Brand Ethos
                Opacity(
                  opacity: (_wordmarkOpacity.value * 0.7).clamp(0.0, 1.0),
                  child: Text(
                    'SOUND IN ITS PUREST FORM',
                    style: TextStyle(
                      fontFamily: soniqo.bodyFont,
                      fontSize: 9.5,
                      letterSpacing: 2.4,
                      color: soniqo.textSecondary,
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

