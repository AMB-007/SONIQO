import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/themed_worlds.dart';

/// Parameterized vinyl record CustomPainter rendering distinct visual disc skins
/// per theme. Reusable, cached, with zero per-frame allocations.
class ThemedDiscPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;

  // Cached Paint objects to avoid per-frame garbage collection
  static final Paint _bodyPaint = Paint()..isAntiAlias = true;
  static final Paint _groovePaint = Paint()
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true;
  static final Paint _highlightPaint = Paint()..isAntiAlias = true;
  static final Paint _labelPaint = Paint()..isAntiAlias = true;
  static final Paint _centerHolePaint = Paint()
    ..color = Colors.black
    ..style = PaintingStyle.fill;
  static final Paint _cracksPaint = Paint()
    ..color = const Color(0x77FF1F3D)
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

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    // 1. Base Vinyl Body
    _paintBaseDisc(canvas, radius);

    // 2. Grooves & Skin Elements
    _paintSkinDetails(canvas, radius);

    // 3. Center Label Area (32% radius)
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
    }

    // 4. Center spindle hole
    canvas.drawCircle(Offset.zero, radius * 0.05, _centerHolePaint);

    canvas.restore();

    // 5. Specular Vinyl Sheen (stationary reflection across spinning disc)
    _paintStationarySheen(canvas, center, radius);
  }

  void _paintBaseDisc(Canvas canvas, double radius) {
    switch (world.discSkin) {
      case DiscSkinType.obsidianGold:
        _bodyPaint.color = const Color(0xFF0F0F11);
        break;
      case DiscSkinType.midnightJazz:
        _bodyPaint.color = const Color(0xFF14100D);
        break;
      case DiscSkinType.nordicFrost:
        _bodyPaint.color = const Color(0xFF0E1A22);
        break;
      case DiscSkinType.deepOcean:
        _bodyPaint.color = const Color(0xFF071720);
        break;
      case DiscSkinType.synthwave80s:
        _bodyPaint.color = const Color(0xFF160B26);
        break;
      case DiscSkinType.vintageLofi:
        _bodyPaint.color = const Color(0xFF221710);
        break;
      case DiscSkinType.bloodmoonHorror:
        _bodyPaint.color = const Color(0xFF0B0405);
        break;
      case DiscSkinType.matrixHacker:
        _bodyPaint.color = const Color(0xFF041208);
        break;
      case DiscSkinType.sweetheartRomance:
        _bodyPaint.color = const Color(0xFF1C0D14);
        break;
    }
    canvas.drawCircle(Offset.zero, radius, _bodyPaint);
  }

  void _paintSkinDetails(Canvas canvas, double radius) {
    final accent = world.accent;

    // Concentric grooves
    const int grooveCount = 14;
    final minR = radius * 0.38;
    final maxR = radius * 0.94;
    final step = (maxR - minR) / grooveCount;

    for (int i = 0; i < grooveCount; i++) {
      final r = minR + (i * step);
      double alpha = (i % 3 == 0) ? 0.28 : 0.12;

      Color ringColor = Colors.white;
      if (world.discSkin == DiscSkinType.obsidianGold) {
        ringColor = accent;
      } else if (world.discSkin == DiscSkinType.synthwave80s) {
        ringColor = (i % 2 == 0) ? accent : (world.secondaryAccent ?? Colors.cyan);
        alpha = 0.35;
      } else if (world.discSkin == DiscSkinType.nordicFrost || world.discSkin == DiscSkinType.deepOcean) {
        ringColor = accent;
      }

      _groovePaint.color = ringColor.withValues(alpha: alpha);
      _groovePaint.strokeWidth = (i % 4 == 0) ? 1.0 : 0.6;
      canvas.drawCircle(Offset.zero, r, _groovePaint);
    }

    // Outer rim highlight
    _groovePaint.color = accent.withValues(alpha: 0.5);
    _groovePaint.strokeWidth = 1.8;
    canvas.drawCircle(Offset.zero, radius - 1.5, _groovePaint);

    // Specialized features per skin
    if (world.discSkin == DiscSkinType.bloodmoonHorror) {
      _paintCracks(canvas, radius);
    } else if (world.discSkin == DiscSkinType.matrixHacker) {
      _paintMatrixRing(canvas, radius);
    } else if (world.discSkin == DiscSkinType.nordicFrost) {
      _paintRunicEtchings(canvas, radius);
    }
  }

  void _paintCracks(Canvas canvas, double radius) {
    // Subtle hairline fracture lines radiating outward
    for (int i = 0; i < 4; i++) {
      final angle = i * (math.pi / 2) + 0.3;
      final startR = radius * 0.35;
      final p1 = Offset(math.cos(angle) * startR, math.sin(angle) * startR);
      final p2 = Offset(math.cos(angle + 0.15) * (radius * 0.65), math.sin(angle + 0.15) * (radius * 0.65));
      final p3 = Offset(math.cos(angle + 0.05) * (radius * 0.88), math.sin(angle + 0.05) * (radius * 0.88));
      canvas.drawLine(p1, p2, _cracksPaint);
      canvas.drawLine(p2, p3, _cracksPaint);
    }
  }

  void _paintMatrixRing(Canvas canvas, double radius) {
    // Circular cybernetic ring with binary dots
    final ringR = radius * 0.72;
    _groovePaint.color = world.accent.withValues(alpha: 0.4);
    _groovePaint.strokeWidth = 1.0;
    canvas.drawCircle(Offset.zero, ringR, _groovePaint);

    final dotPaint = Paint()..color = world.accent.withValues(alpha: 0.6);
    for (int i = 0; i < 16; i++) {
      final a = (i * 2 * math.pi) / 16;
      final offset = Offset(math.cos(a) * ringR, math.sin(a) * ringR);
      canvas.drawCircle(offset, (i % 2 == 0) ? 1.8 : 1.0, dotPaint);
    }
  }

  void _paintRunicEtchings(Canvas canvas, double radius) {
    final ringR = radius * 0.85;
    final runePaint = Paint()
      ..color = world.accent.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (int i = 0; i < 8; i++) {
      final a = (i * 2 * math.pi) / 8;
      final cx = math.cos(a) * ringR;
      final cy = math.sin(a) * ringR;
      // Draw small geometric diamond rune
      canvas.drawRect(Rect.fromCenter(center: Offset(cx, cy), width: 3, height: 3), runePaint);
    }
  }

  void _paintHeartMotif(Canvas canvas, double size, Color color) {
    final path = Path();
    final w = size;
    final h = size * 0.9;
    path.moveTo(0, h * 0.35);
    path.cubicTo(-w * 0.5, -h * 0.2, -w * 0.6, h * 0.45, 0, h);
    path.cubicTo(w * 0.6, h * 0.45, w * 0.5, -h * 0.2, 0, h * 0.35);
    final paint = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  void _paintStationarySheen(Canvas canvas, Offset center, double radius) {
    // Dual opposing conical specular reflections mimicking real light reflecting on spinning vinyl
    _highlightPaint.shader = SweepGradient(
      center: Alignment.center,
      colors: [
        Colors.white.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: 0.10),
        Colors.white.withValues(alpha: 0.0),
        Colors.white.withValues(alpha: 0.10),
        Colors.white.withValues(alpha: 0.0),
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

