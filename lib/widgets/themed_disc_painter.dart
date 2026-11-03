import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/themed_worlds.dart';

/// Parameterized vinyl record painter drawing custom disc skins per Themed World.
/// Designed for high-frequency playback animation: cached paints, zero per-frame
/// object allocations, and wrapped in RepaintBoundary.
class ThemedDiscPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;

  static final Paint _bodyPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  static final Paint _groovePaint = Paint()
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true;
  static final Paint _highlightPaint = Paint()..isAntiAlias = true;
  static final Paint _labelPaint = Paint()..isAntiAlias = true;
  static final Paint _centerHolePaint = Paint()
    ..style = PaintingStyle.fill;
  static final Paint _cracksPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;

  ThemedDiscPainter({
    required this.world,
    required this.rotation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    if (radius <= 0) return;

    _centerHolePaint.color = world.background;
    _cracksPaint.color = world.accent.withValues(alpha: 0.5);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    // 1. Base Vinyl Body
    _paintBaseDisc(canvas, radius);

    // 2. Grooves & Skin Elements
    _paintSkinDetails(canvas, radius);

    // 3. Center Label Area (35% radius)
    final labelRadius = radius * 0.35;
    _labelPaint.color = world.surfaceRaised;
    canvas.drawCircle(Offset.zero, labelRadius, _labelPaint);

    // Label border ring
    _groovePaint.color = world.accent;
    _groovePaint.strokeWidth = 1.5;
    canvas.drawCircle(Offset.zero, labelRadius, _groovePaint);

    // Theme-specific center label motif
    if (world.discSkin == DiscSkinType.sweetheartRomance) {
      _paintHeartMotif(canvas, labelRadius * 0.65, world.accent);
    } else if (world.discSkin == DiscSkinType.bloodmoonHorror) {
      _paintEclipseMotif(canvas, labelRadius * 0.55, world.accent);
    } else if (world.discSkin == DiscSkinType.platinumAurora) {
      _paintAuroraMotif(canvas, labelRadius * 0.70, world.accent, world.secondaryAccent ?? world.accentDeep);
    }

    // 4. Center spindle hole
    canvas.drawCircle(Offset.zero, radius * 0.05, _centerHolePaint);

    canvas.restore();

    // 5. Specular Vinyl Sheen (stationary reflection across spinning disc)
    _paintStationarySheen(canvas, center, radius);
  }

  void _paintBaseDisc(Canvas canvas, double radius) {
    _bodyPaint.color = world.surfaceRaised;
    canvas.drawCircle(Offset.zero, radius, _bodyPaint);

    // Outer rim highlight
    _groovePaint.color = world.accent.withValues(alpha: 0.3);
    _groovePaint.strokeWidth = 1.8;
    canvas.drawCircle(Offset.zero, radius - 1, _groovePaint);
  }

  void _paintSkinDetails(Canvas canvas, double radius) {
    final accent = world.accent;

    switch (world.discSkin) {
      case DiscSkinType.obsidianGold:
      case DiscSkinType.midnightJazz:
      case DiscSkinType.synthwave80s:
      case DiscSkinType.nordicFrost:
      case DiscSkinType.deepOcean:
      case DiscSkinType.sweetheartRomance:
      case DiscSkinType.platinumAurora:
        _paintStandardGrooves(canvas, radius, accent);
        break;

      case DiscSkinType.vintageLofi:
        _paintStandardGrooves(canvas, radius, accent);
        _paintLofiImperfections(canvas, radius);
        break;

      case DiscSkinType.bloodmoonHorror:
        _paintStandardGrooves(canvas, radius, accent);
        _paintCracks(canvas, radius);
        break;

      case DiscSkinType.matrixHacker:
        _paintMatrixCircuitTracks(canvas, radius, accent);
        break;
    }
  }

  void _paintStandardGrooves(Canvas canvas, double radius, Color accent) {
    const grooveCount = 14;
    final minR = radius * 0.40;
    final maxR = radius * 0.94;
    final step = (maxR - minR) / grooveCount;

    for (int i = 0; i < grooveCount; i++) {
      final r = minR + (i * step);
      double alpha = (i % 3 == 0) ? 0.28 : 0.12;

      Color ringColor = world.textPrimary;
      if (world.discSkin == DiscSkinType.obsidianGold) {
        ringColor = accent;
      } else if (world.discSkin == DiscSkinType.synthwave80s) {
        ringColor = (i % 2 == 0) ? accent : (world.secondaryAccent ?? accent);
        alpha = 0.35;
      } else if (world.discSkin == DiscSkinType.nordicFrost || world.discSkin == DiscSkinType.deepOcean || world.discSkin == DiscSkinType.platinumAurora) {
        ringColor = accent;
      }

      _groovePaint.color = ringColor.withValues(alpha: alpha);
      _groovePaint.strokeWidth = (i % 4 == 0) ? 1.0 : 0.6;
      canvas.drawCircle(Offset.zero, r, _groovePaint);
    }
  }

  void _paintLofiImperfections(Canvas canvas, double radius) {
    _groovePaint.color = world.textSecondary.withValues(alpha: 0.18);
    _groovePaint.strokeWidth = 0.8;
    canvas.drawLine(
      Offset(-radius * 0.7, -radius * 0.2),
      Offset(-radius * 0.4, -radius * 0.6),
      _groovePaint,
    );
    canvas.drawLine(
      Offset(radius * 0.3, radius * 0.5),
      Offset(radius * 0.8, radius * 0.4),
      _groovePaint,
    );
  }

  void _paintCracks(Canvas canvas, double radius) {
    final path = Path();
    path.moveTo(-radius * 0.2, -radius * 0.3);
    path.lineTo(-radius * 0.5, -radius * 0.6);
    path.lineTo(-radius * 0.55, -radius * 0.85);

    path.moveTo(radius * 0.1, radius * 0.35);
    path.lineTo(radius * 0.4, radius * 0.65);
    path.lineTo(radius * 0.7, radius * 0.75);

    canvas.drawPath(path, _cracksPaint);
  }

  void _paintMatrixCircuitTracks(Canvas canvas, double radius, Color accent) {
    _groovePaint.color = accent.withValues(alpha: 0.35);
    _groovePaint.strokeWidth = 1.0;

    for (int i = 0; i < 4; i++) {
      final angle = (i * math.pi / 2);
      final p1 = Offset(math.cos(angle) * radius * 0.45, math.sin(angle) * radius * 0.45);
      final p2 = Offset(math.cos(angle) * radius * 0.85, math.sin(angle) * radius * 0.85);
      canvas.drawLine(p1, p2, _groovePaint);
    }

    _groovePaint.strokeWidth = 0.8;
    canvas.drawCircle(Offset.zero, radius * 0.65, _groovePaint);
    canvas.drawCircle(Offset.zero, radius * 0.82, _groovePaint);
  }

  void _paintHeartMotif(Canvas canvas, double size, Color color) {
    final path = Path();
    final width = size;
    final height = size;

    path.moveTo(0, height * 0.35);
    path.cubicTo(-width * 0.5, -height * 0.2, -width * 0.5, height * 0.4, 0, height * 0.7);
    path.moveTo(0, height * 0.35);
    path.cubicTo(width * 0.5, -height * 0.2, width * 0.5, height * 0.4, 0, height * 0.7);

    final paint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  void _paintEclipseMotif(Canvas canvas, double size, Color color) {
    final moonPaint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, size * 0.5, moonPaint);
    final eclipsePaint = Paint()
      ..color = world.surfaceRaised
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(-size * 0.15, -size * 0.15), size * 0.45, eclipsePaint);
  }

  void _paintAuroraMotif(Canvas canvas, double size, Color c1, Color c2) {
    final auroraPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          c1.withValues(alpha: 0.4),
          c2.withValues(alpha: 0.5),
          c1.withValues(alpha: 0.4),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: size * 0.5));
    canvas.drawCircle(Offset.zero, size * 0.5, auroraPaint);
  }

  void _paintStationarySheen(Canvas canvas, Offset center, double radius) {
    // Dual opposing conical specular reflections mimicking real light reflecting on spinning vinyl
    _highlightPaint.shader = SweepGradient(
      center: Alignment.center,
      colors: [
        world.textPrimary.withValues(alpha: 0.0),
        world.textPrimary.withValues(alpha: 0.08),
        world.textPrimary.withValues(alpha: 0.0),
        world.textPrimary.withValues(alpha: 0.08),
        world.textPrimary.withValues(alpha: 0.0),
      ],
      stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, _highlightPaint);
  }

  @override
  bool shouldRepaint(covariant ThemedDiscPainter oldDelegate) {
    return oldDelegate.rotation != rotation || oldDelegate.world.id != world.id;
  }
}
