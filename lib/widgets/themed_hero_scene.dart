import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';

/// Renders a responsive, purely procedural vector atmospheric scene for each Themed World.
/// Acts as a guaranteed, offline, zero-asset fallback that requires no external images.
class ThemedHeroScene extends StatelessWidget {
  final ThemedWorld? world;
  final double height;
  final double opacity;
  final Widget? child;

  const ThemedHeroScene({
    super.key,
    this.world,
    this.height = 220,
    this.opacity = 1.0,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final activeWorld = world ?? ThemeManager.instance.activeWorld;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _HeroScenePainter(
              world: activeWorld,
              opacity: opacity,
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

class _HeroScenePainter extends CustomPainter {
  final ThemedWorld world;
  final double opacity;

  _HeroScenePainter({
    required this.world,
    this.opacity = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final accent = world.accent;
    final secAccent = world.secondaryAccent ?? world.accentDeep;

    // Base atmospheric gradient fill
    final baseGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        world.surfaceRaised.withValues(alpha: 0.95 * opacity),
        world.background.withValues(alpha: 0.85 * opacity),
      ],
    );
    final basePaint = Paint()..shader = baseGradient.createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), basePaint);

    switch (world.id) {
      case 'obsidian_gold':
        _paintObsidianGold(canvas, size, accent);
        break;
      case 'midnight_jazz':
        _paintMidnightJazz(canvas, size, accent);
        break;
      case 'nordic_frost':
        _paintNordicFrost(canvas, size, accent);
        break;
      case 'deep_ocean':
        _paintDeepOcean(canvas, size, accent);
        break;
      case 'synthwave_80s':
        _paintSynthwave(canvas, size, accent, secAccent);
        break;
      case 'vintage_lofi':
        _paintVintageLofi(canvas, size, accent);
        break;
      case 'bloodmoon_horror':
        _paintBloodmoon(canvas, size, accent);
        break;
      case 'matrix_hacker':
        _paintMatrixHacker(canvas, size, accent);
        break;
      case 'sweetheart_romance':
        _paintSweetheartRomance(canvas, size, accent, secAccent);
        break;
      case 'platinum_aurora':
      default:
        _paintPlatinumAurora(canvas, size, accent, secAccent);
        break;
    }
  }

  void _paintObsidianGold(Canvas canvas, Size size, Color accent) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = accent.withValues(alpha: 0.22 * opacity);

    final center = Offset(size.width * 0.82, size.height * 0.45);
    canvas.drawCircle(center, 90, p);
    canvas.drawCircle(center, 140, p..color = accent.withValues(alpha: 0.12 * opacity));
    canvas.drawCircle(center, 190, p..color = accent.withValues(alpha: 0.06 * opacity));

    // Gold specular ray
    final rayPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent.withValues(alpha: 0.20 * opacity), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), rayPaint);
  }

  void _paintMidnightJazz(Canvas canvas, Size size, Color accent) {
    final warmGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.6, -0.2),
        radius: 0.9,
        colors: [
          accent.withValues(alpha: 0.28 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), warmGlow);

    // Acoustic soundhole arc
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = accent.withValues(alpha: 0.18 * opacity);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(size.width * 0.88, size.height * 0.5), radius: 100),
      math.pi * 0.6,
      math.pi * 0.8,
      false,
      arcPaint,
    );

    // Acoustic guitar strings / frets
    final stringPaint = Paint()
      ..color = accent.withValues(alpha: 0.12 * opacity)
      ..strokeWidth = 0.9;
    for (int i = 0; i < 4; i++) {
      final y = size.height * 0.35 + i * 16.0;
      canvas.drawLine(Offset(size.width * 0.45, y), Offset(size.width, y), stringPaint);
    }
  }

  void _paintNordicFrost(Canvas canvas, Size size, Color accent) {
    final icePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = accent.withValues(alpha: 0.20 * opacity);

    // Crystalline facet vectors
    final path = Path()
      ..moveTo(size.width * 0.65, 0)
      ..lineTo(size.width * 0.82, size.height * 0.5)
      ..lineTo(size.width, size.height * 0.2)
      ..moveTo(size.width * 0.82, size.height * 0.5)
      ..lineTo(size.width * 0.70, size.height)
      ..moveTo(size.width * 0.82, size.height * 0.5)
      ..lineTo(size.width, size.height * 0.85);
    canvas.drawPath(path, icePaint);

    // Glacial crystalline shards
    final shardPath = Path()
      ..moveTo(size.width * 0.75, size.height * 0.20)
      ..lineTo(size.width * 0.85, size.height * 0.10)
      ..lineTo(size.width * 0.92, size.height * 0.28);
    canvas.drawPath(shardPath, icePaint..color = accent.withValues(alpha: 0.15 * opacity));
  }

  void _paintDeepOcean(Canvas canvas, Size size, Color accent) {
    final causticPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = accent.withValues(alpha: 0.18 * opacity);

    final center = Offset(size.width * 0.75, size.height * 0.35);
    for (int i = 1; i <= 4; i++) {
      canvas.drawCircle(center, i * 36.0, causticPaint);
    }

    // Abyssal deep-sea current flow
    final flowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = (world.secondaryAccent ?? accent).withValues(alpha: 0.14 * opacity);
    final flowPath = Path()
      ..moveTo(0, size.height * 0.70)
      ..cubicTo(size.width * 0.30, size.height * 0.85, size.width * 0.70, size.height * 0.55, size.width, size.height * 0.80);
    canvas.drawPath(flowPath, flowPaint);
  }

  void _paintSynthwave(Canvas canvas, Size size, Color accent, Color secAccent) {
    // Horizon sun arc
    final sunCenter = Offset(size.width * 0.80, size.height * 0.65);
    final sunPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [accent.withValues(alpha: 0.40 * opacity), secAccent.withValues(alpha: 0.10 * opacity)],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: 50));
    canvas.drawCircle(sunCenter, 50, sunPaint);

    // Wireframe ground lines
    final linePaint = Paint()
      ..strokeWidth = 0.8
      ..color = secAccent.withValues(alpha: 0.22 * opacity);
    final horizonY = size.height * 0.70;
    for (int i = 0; i < 4; i++) {
      final y = horizonY + i * 14.0;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }

    // Converging 3D perspective grid lines
    for (double x = 0; x <= size.width; x += size.width / 5) {
      canvas.drawLine(Offset(size.width * 0.80, horizonY), Offset(x, size.height), linePaint);
    }
  }

  void _paintVintageLofi(Canvas canvas, Size size, Color accent) {
    // Tape spool circles
    final spoolPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = accent.withValues(alpha: 0.25 * opacity);
    final s1 = Offset(size.width * 0.68, size.height * 0.48);
    final s2 = Offset(size.width * 0.88, size.height * 0.48);

    for (final center in [s1, s2]) {
      canvas.drawCircle(center, 34, spoolPaint);
      canvas.drawCircle(center, 12, spoolPaint..strokeWidth = 2.0);

      for (int i = 0; i < 3; i++) {
        final angle = i * (2 * math.pi / 3);
        final p1 = center + Offset(math.cos(angle) * 12, math.sin(angle) * 12);
        final p2 = center + Offset(math.cos(angle) * 34, math.sin(angle) * 34);
        canvas.drawLine(p1, p2, spoolPaint..strokeWidth = 1.0);
      }
    }

    // Magnetic tape bridge line
    canvas.drawLine(s1 + const Offset(0, 20), s2 + const Offset(0, 20), spoolPaint..strokeWidth = 1.2);
  }

  void _paintBloodmoon(Canvas canvas, Size size, Color accent) {
    // Crimson bloodmoon
    final moonCenter = Offset(size.width * 0.84, size.height * 0.42);
    final moonGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.45 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: moonCenter, radius: 64));
    canvas.drawCircle(moonCenter, 64, moonGlow);

    final moonSolid = Paint()..color = accent.withValues(alpha: 0.75 * opacity);
    canvas.drawCircle(moonCenter, 28, moonSolid);
    final eclipse = Paint()..color = world.background;
    canvas.drawCircle(moonCenter + const Offset(-7, -7), 26, eclipse);

    // Gothic thorny silhouette branch
    final thornPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = accent.withValues(alpha: 0.40 * opacity);
    final thornPath = Path()
      ..moveTo(size.width * 0.58, size.height * 0.75)
      ..quadraticBezierTo(size.width * 0.74, size.height * 0.55, moonCenter.dx - 22, moonCenter.dy + 14)
      ..moveTo(size.width * 0.69, size.height * 0.62)
      ..lineTo(size.width * 0.65, size.height * 0.56);
    canvas.drawPath(thornPath, thornPaint);
  }

  void _paintMatrixHacker(Canvas canvas, Size size, Color accent) {
    final linePaint = Paint()
      ..strokeWidth = 0.8
      ..color = accent.withValues(alpha: 0.15 * opacity);

    // Hex telemetry circle
    final hexCenter = Offset(size.width * 0.82, size.height * 0.46);
    final hexPath = Path();
    for (int i = 0; i < 6; i++) {
      final angle = i * (math.pi / 3);
      final pt = hexCenter + Offset(math.cos(angle) * 42, math.sin(angle) * 42);
      if (i == 0) {
        hexPath.moveTo(pt.dx, pt.dy);
      } else {
        hexPath.lineTo(pt.dx, pt.dy);
      }
    }
    hexPath.close();
    canvas.drawPath(hexPath, linePaint..style = PaintingStyle.stroke);

    // Telemetry radar ticks
    final tickPaint = Paint()
      ..strokeWidth = 1.0
      ..color = accent.withValues(alpha: 0.30 * opacity);
    for (int i = 0; i < 6; i++) {
      final a = i * (math.pi / 3);
      final p1 = hexCenter + Offset(math.cos(a) * 42, math.sin(a) * 42);
      final p2 = hexCenter + Offset(math.cos(a) * 48, math.sin(a) * 48);
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Phosphor horizontal scanlines
    for (double y = 0; y < size.height; y += 8.0) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint..color = accent.withValues(alpha: 0.05 * opacity));
    }
  }

  void _paintSweetheartRomance(Canvas canvas, Size size, Color accent, Color secAccent) {
    // 1. Warm romantic blush ambient glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.75, -0.1),
        radius: 0.85,
        colors: [
          accent.withValues(alpha: 0.35 * opacity),
          secAccent.withValues(alpha: 0.15 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glowPaint);

    // 2. Twin interlocking hearts
    void drawHeart(Offset center, double s, double angleRad, Color color) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angleRad);
      final p = Path();
      p.moveTo(0, 16 * s);
      p.cubicTo(-28 * s, -16 * s, -12 * s, -34 * s, 0, -14 * s);
      p.cubicTo(12 * s, -34 * s, 28 * s, -16 * s, 0, 16 * s);
      final fill = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.50 * opacity), color.withValues(alpha: 0.20 * opacity)],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 30 * s));
      canvas.drawPath(p, fill);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = color.withValues(alpha: 0.65 * opacity);
      canvas.drawPath(p, stroke);
      canvas.restore();
    }

    final h1 = Offset(size.width * 0.80, size.height * 0.44);
    final h2 = Offset(size.width * 0.86, size.height * 0.50);
    drawHeart(h1, 1.25, -0.12, accent);
    drawHeart(h2, 0.95, 0.18, secAccent);

    // 3. Floating floral lace petals
    final petalPaint = Paint()..color = accent.withValues(alpha: 0.28 * opacity);
    final petalOffsets = [
      Offset(size.width * 0.62, size.height * 0.30),
      Offset(size.width * 0.72, size.height * 0.68),
      Offset(size.width * 0.92, size.height * 0.22),
    ];
    for (final pt in petalOffsets) {
      canvas.drawOval(Rect.fromCenter(center: pt, width: 12, height: 6), petalPaint);
    }
  }

  void _paintPlatinumAurora(Canvas canvas, Size size, Color accent, Color secAccent) {
    // 1. Deep space backdrop with aurora curtains
    final celestialViolet = secAccent;

    // Aurora Ribbon 1: Celestial Violet
    final p1 = Path()
      ..moveTo(0, size.height * 0.10)
      ..cubicTo(size.width * 0.35, size.height * 0.32, size.width * 0.65, 0, size.width, size.height * 0.22)
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
    final violetPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [celestialViolet.withValues(alpha: 0.40 * opacity), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(p1, violetPaint);

    // Aurora Ribbon 2: Polar Emerald / Cyan (Accent)
    final p2 = Path()
      ..moveTo(0, size.height * 0.25)
      ..cubicTo(size.width * 0.30, size.height * 0.05, size.width * 0.70, size.height * 0.45, size.width, size.height * 0.15)
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
    final emeraldPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent.withValues(alpha: 0.50 * opacity), secAccent.withValues(alpha: 0.25 * opacity), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(p2, emeraldPaint);

    // 3. Liquid Platinum Starlight Shimmer Stars
    final starPaint = Paint()..color = world.textPrimary.withValues(alpha: 0.85 * opacity);
    final stars = [
      Offset(size.width * 0.78, size.height * 0.28),
      Offset(size.width * 0.88, size.height * 0.42),
      Offset(size.width * 0.68, size.height * 0.18),
      Offset(size.width * 0.92, size.height * 0.12),
    ];
    for (final s in stars) {
      canvas.drawCircle(s, 1.8, starPaint);
      canvas.drawLine(s - const Offset(4, 0), s + const Offset(4, 0), starPaint..strokeWidth = 0.8);
      canvas.drawLine(s - const Offset(0, 4), s + const Offset(0, 4), starPaint..strokeWidth = 0.8);
    }
  }

  @override
  bool shouldRepaint(covariant _HeroScenePainter oldDelegate) {
    return oldDelegate.world.id != world.id || oldDelegate.opacity != opacity;
  }
}

