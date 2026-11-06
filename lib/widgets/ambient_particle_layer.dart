import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';

/// Single particle definition.
class _Particle {
  double x; // 0.0 to 1.0 normalized
  double y; // 0.0 to 1.0 normalized
  double size;
  double speed;
  double opacity;
  double drift;
  String? char; // For Matrix code rain

  _Particle({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.opacity,
    required this.drift,
    this.char,
  });
}

/// Ambient background effect layer rendered behind screen content.
/// Respects 'Reduce effects' setting, system reduce motion, and background lifecycle.
class AmbientParticleLayer extends StatefulWidget {
  final ThemedWorld world;
  final bool reduceEffects;
  final Widget? child;

  const AmbientParticleLayer({
    super.key,
    required this.world,
    this.reduceEffects = false,
    this.child,
  });

  @override
  State<AmbientParticleLayer> createState() => _AmbientParticleLayerState();
}

class _AmbientParticleLayerState extends State<AmbientParticleLayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _animController;
  final List<_Particle> _particles = [];
  static const int _maxParticles = 32;
  final math.Random _rng = math.Random(42);
  bool _isBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..addListener(_tick);

    _initParticles();

    final shouldAnimate = !widget.reduceEffects &&
        ThemeManager.instance.skinLevel != SkinLevel.minimal &&
        widget.world.ambientEffect != AmbientEffectType.none;
    if (shouldAnimate) {
      _animController.repeat();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _isBackgrounded = true;
      _animController.stop();
    } else if (state == AppLifecycleState.resumed) {
      _isBackgrounded = false;
      final shouldAnimate = !widget.reduceEffects &&
          ThemeManager.instance.skinLevel != SkinLevel.minimal &&
          widget.world.ambientEffect != AmbientEffectType.none;
      if (shouldAnimate && mounted) {
        _animController.repeat();
      }
    }
  }

  @override
  void didUpdateWidget(AmbientParticleLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.world.ambientEffect != widget.world.ambientEffect) {
      _initParticles();
    }
    final shouldAnimate = !widget.reduceEffects &&
        ThemeManager.instance.skinLevel != SkinLevel.minimal &&
        widget.world.ambientEffect != AmbientEffectType.none;
    if (!shouldAnimate) {
      _animController.stop();
    } else if (!_isBackgrounded && !_animController.isAnimating) {
      _animController.repeat();
    }
  }

  void _initParticles() {
    _particles.clear();
    const matrixChars = ['0', '1', '7', 'X', 'Z', '9', 'A', 'F'];

    for (int i = 0; i < _maxParticles; i++) {
      _particles.add(
        _Particle(
          x: _rng.nextDouble(),
          y: _rng.nextDouble(),
          size: 1.5 + _rng.nextDouble() * 3.5,
          speed: 0.001 + _rng.nextDouble() * 0.002,
          opacity: 0.10 + _rng.nextDouble() * 0.22,
          drift: (_rng.nextDouble() - 0.5) * 0.0008,
          char: matrixChars[_rng.nextInt(matrixChars.length)],
        ),
      );
    }
  }

  void _tick() {
    if (!mounted || widget.reduceEffects) return;

    for (final p in _particles) {
      switch (widget.world.ambientEffect) {
        case AmbientEffectType.goldDust:
        case AmbientEffectType.driftingSmoke:
          p.y -= p.speed * 0.8;
          p.x += p.drift;
          if (p.y < 0) p.y = 1.0;
          if (p.x < 0) p.x = 1.0;
          if (p.x > 1) p.x = 0.0;
          break;

        case AmbientEffectType.snowflakes:
        case AmbientEffectType.codeRain:
          p.y += p.speed * 1.5;
          p.x += p.drift * 0.5;
          if (p.y > 1.0) p.y = 0.0;
          break;

        case AmbientEffectType.risingPetals:
          p.y -= p.speed * 1.2;
          p.x += math.sin(p.y * 10) * 0.0015;
          if (p.y < 0) p.y = 1.0;
          break;

        case AmbientEffectType.waterRipples:
        case AmbientEffectType.perspectiveGrid:
        case AmbientEffectType.filmGrain:
        case AmbientEffectType.creepingFog:
        case AmbientEffectType.auroraRibbons:
        case AmbientEffectType.none:
          // Controlled by shader or pulse in CustomPainter
          break;
      }
    }
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final systemDisableAnim = MediaQuery.of(context).disableAnimations;
    final shouldPause = widget.reduceEffects || systemDisableAnim;

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _AmbientPainter(
                world: widget.world,
                particles: _particles,
                progress: shouldPause ? 0.0 : _animController.value,
                reduceEffects: shouldPause,
              ),
            ),
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _AmbientPainter extends CustomPainter {
  final ThemedWorld world;
  final List<_Particle> particles;
  final double progress;
  final bool reduceEffects;

  // Cached Paint objects
  static final Paint _particlePaint = Paint()..isAntiAlias = true;
  static final Paint _gridPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;

  _AmbientPainter({
    required this.world,
    required this.particles,
    required this.progress,
    required this.reduceEffects,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (reduceEffects ||
        ThemeManager.instance.skinLevel == SkinLevel.minimal ||
        world.ambientEffect == AmbientEffectType.none) {
      return;
    }

    final accent = world.accent;

    switch (world.ambientEffect) {
      case AmbientEffectType.goldDust:
      case AmbientEffectType.driftingSmoke:
      case AmbientEffectType.snowflakes:
      case AmbientEffectType.filmGrain:
        for (final p in particles) {
          _particlePaint.color = accent.withValues(alpha: p.opacity);
          canvas.drawCircle(Offset(p.x * size.width, p.y * size.height), p.size, _particlePaint);
        }
        break;

      case AmbientEffectType.risingPetals:
        for (final p in particles) {
          _particlePaint.color = (world.secondaryAccent ?? accent).withValues(alpha: p.opacity);
          // Small stylized petal/heart oval
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(p.x * size.width, p.y * size.height),
              width: p.size * 1.5,
              height: p.size * 2.2,
            ),
            _particlePaint,
          );
        }
        break;

      case AmbientEffectType.codeRain:
        final textStyle = TextStyle(
          color: accent.withValues(alpha: 0.16),
          fontSize: 10,
          fontFamily: 'monospace',
          fontWeight: FontWeight.w700,
        );
        for (final p in particles) {
          final tp = TextPainter(
            text: TextSpan(text: p.char ?? '1', style: textStyle),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset(p.x * size.width, p.y * size.height));
        }
        break;

      case AmbientEffectType.perspectiveGrid:
        // Slow-scrolling perspective grid at bottom third
        final horizonY = size.height * 0.70;
        _gridPaint.color = accent.withValues(alpha: 0.14);

        // Horizontal perspective lines
        for (int i = 0; i < 7; i++) {
          final ratio = math.pow((i + (progress * 0.5)) / 7.0, 2.0);
          final y = horizonY + (size.height - horizonY) * ratio;
          canvas.drawLine(Offset(0, y), Offset(size.width, y), _gridPaint);
        }
        // Radiating vertical lines
        for (int i = -6; i <= 6; i++) {
          final xBottom = (size.width / 2) + (i * size.width * 0.15);
          canvas.drawLine(Offset(size.width / 2, horizonY), Offset(xBottom, size.height), _gridPaint);
        }
        break;

      case AmbientEffectType.waterRipples:
        // Subtle concentric caustics
        final rippleCenter = Offset(size.width * 0.5, size.height * 0.35);
        for (int i = 0; i < 4; i++) {
          final r = (size.width * 0.25 * ((i + progress) % 4)) + 30;
          final alpha = (1.0 - (((i + progress) % 4) / 4.0)) * 0.10;
          _gridPaint.color = accent.withValues(alpha: alpha);
          canvas.drawCircle(rippleCenter, r, _gridPaint);
        }
        break;

      case AmbientEffectType.creepingFog:
        // Slow crimson ambient glow at the top center (red moon glow)
        final pulse = 0.08 + (math.sin(progress * 2 * math.pi) * 0.04);
        final moonPaint = Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.0, -0.75),
            radius: 0.8,
            colors: [
              accent.withValues(alpha: pulse),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
        canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), moonPaint);
        break;

      case AmbientEffectType.auroraRibbons:
        final ribbonY = size.height * 0.28 + math.sin(progress * 2 * math.pi) * 18.0;
        final auroraPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withValues(alpha: 0.12),
              (world.secondaryAccent ?? accent).withValues(alpha: 0.18),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, ribbonY - 60, size.width, 140));
        canvas.drawRect(Rect.fromLTWH(0, ribbonY - 60, size.width, 140), auroraPaint);
        break;

      case AmbientEffectType.none:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.world.id != world.id;
  }
}

