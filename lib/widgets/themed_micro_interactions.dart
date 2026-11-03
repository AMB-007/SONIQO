import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/theme_manager.dart';

/// Triggers the theme-specific tactile haptic feedback.
class ThemedHaptic {
  ThemedHaptic._();

  static void trigger(HapticPersonality personality, {bool reduceEffects = false}) {
    if (reduceEffects) {
      HapticFeedback.lightImpact();
      return;
    }

    switch (personality) {
      case HapticPersonality.heartbeat:
        // Double-beat sensation: Lub-dub
        HapticFeedback.mediumImpact();
        Future.delayed(const Duration(milliseconds: 140), () {
          HapticFeedback.lightImpact();
        });
        break;
      case HapticPersonality.cassetteClick:
      case HapticPersonality.vinylCrackle:
      case HapticPersonality.terminalGlitch:
        HapticFeedback.selectionClick();
        break;
      case HapticPersonality.heartBurst:
        HapticFeedback.mediumImpact();
        break;
      case HapticPersonality.subtleGold:
      case HapticPersonality.frostMelt:
      case HapticPersonality.waterRipple:
      case HapticPersonality.tonearmSweep:
      case HapticPersonality.auroraRipple:
        HapticFeedback.lightImpact();
        break;
    }
  }
}

/// Heart burst particle layer animated when a song is marked as favourite/loved in Sweetheart Romance.
class ThemedFavoriteBurst extends StatefulWidget {
  final Widget child;
  final bool isFavorite;
  final VoidCallback? onToggle;

  const ThemedFavoriteBurst({
    super.key,
    required this.child,
    required this.isFavorite,
    this.onToggle,
  });

  @override
  State<ThemedFavoriteBurst> createState() => _ThemedFavoriteBurstState();
}

class _ThemedFavoriteBurstState extends State<ThemedFavoriteBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _burstController;

  @override
  void initState() {
    super.initState();
    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
  }

  @override
  void didUpdateWidget(ThemedFavoriteBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isFavorite && widget.isFavorite) {
      final interaction = ThemeManager.instance.activePack.microInteraction;
      if (interaction == SignatureMicroInteraction.heartBurst) {
        _burstController.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _burstController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        widget.onToggle?.call();
      },
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          AnimatedBuilder(
            animation: _burstController,
            builder: (context, _) {
              if (!_burstController.isAnimating) return const SizedBox.shrink();
              return CustomPaint(
                size: const Size(64, 64),
                painter: _HeartBurstPainter(
                  progress: _burstController.value,
                  color: context.soniqo.accent,
                ),
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _HeartBurstPainter extends CustomPainter {
  final double progress;
  final Color color;

  _HeartBurstPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final count = 7;
    final r = progress * 28.0;
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final paint = Paint()
      ..color = color.withValues(alpha: alpha * 0.8)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < count; i++) {
      final angle = i * (2 * math.pi / count) + (progress * 0.4);
      final pt = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      canvas.drawCircle(pt, (1.0 - progress) * 3.5 + 1.0, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HeartBurstPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

/// Text wrapper that renders a subtle digital phosphor glitch in Matrix Hacker.
class ThemedGlitchText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final int maxLines;
  final TextOverflow overflow;

  const ThemedGlitchText({
    super.key,
    required this.text,
    required this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
  });

  @override
  State<ThemedGlitchText> createState() => _ThemedGlitchTextState();
}

class _ThemedGlitchTextState extends State<ThemedGlitchText> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  String _displayedText = '';

  @override
  void initState() {
    super.initState();
    _displayedText = widget.text;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    )..addListener(_applyGlitch);
  }

  @override
  void didUpdateWidget(ThemedGlitchText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      final interaction = ThemeManager.instance.activePack.microInteraction;
      if (interaction == SignatureMicroInteraction.terminalGlitch) {
        _controller.forward(from: 0.0);
      } else {
        _displayedText = widget.text;
      }
    }
  }

  void _applyGlitch() {
    if (_controller.value < 0.6) {
      final chars = widget.text.split('');
      final rng = math.Random();
      final glitched = chars.map((c) {
        if (c.trim().isEmpty) return c;
        return rng.nextDouble() < 0.25 ? String.fromCharCode(33 + rng.nextInt(30)) : c;
      }).join('');
      setState(() => _displayedText = glitched);
    } else {
      setState(() => _displayedText = widget.text);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _displayedText,
      style: widget.style,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );
  }
}

