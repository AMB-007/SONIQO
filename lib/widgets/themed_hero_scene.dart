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
  }

  void _paintDeepOcean(Canvas canvas, Size size, Color accent) {
    final causticPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = accent.withValues(alpha: 0.16 * opacity);

    final center = Offset(size.width * 0.5, size.height * 0.2);
    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(center, i * 48.0, causticPaint);
    }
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
  }

  void _paintVintageLofi(Canvas canvas, Size size, Color accent) {
    // Tape spool circle
    final spoolPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = accent.withValues(alpha: 0.25 * opacity);
    final spoolCenter = Offset(size.width * 0.82, size.height * 0.48);
    canvas.drawCircle(spoolCenter, 44, spoolPaint);
    canvas.drawCircle(spoolCenter, 14, spoolPaint..strokeWidth = 2.0);

    for (int i = 0; i < 3; i++) {
      final angle = i * (2 * math.pi / 3);
      final p1 = spoolCenter + Offset(math.cos(angle) * 14, math.sin(angle) * 14);
      final p2 = spoolCenter + Offset(math.cos(angle) * 44, math.sin(angle) * 44);
      canvas.drawLine(p1, p2, spoolPaint..strokeWidth = 1.0);
    }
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

    // Phosphor horizontal scanlines
    for (double y = 0; y < size.height; y += 8.0) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint..color = accent.withValues(alpha: 0.05 * opacity));
    }
  }

  void _paintSweetheartRomance(Canvas canvas, Size size, Color accent, Color secAccent) {
    // Stylized delicate heart curve
    final heartCenter = Offset(size.width * 0.82, size.height * 0.46);
    final heartPath = Path();
    final s = 1.2;
    heartPath.moveTo(heartCenter.dx, heartCenter.dy + 15 * s);
    heartPath.cubicTo(
      heartCenter.dx - 30 * s, heartCenter.dy - 18 * s,
      heartCenter.dx - 12 * s, heartCenter.dy - 34 * s,
      heartCenter.dx, heartCenter.dy - 14 * s,
    );
    heartPath.cubicTo(
      heartCenter.dx + 12 * s, heartCenter.dy - 34 * s,
      heartCenter.dx + 30 * s, heartCenter.dy - 18 * s,
      heartCenter.dx, heartCenter.dy + 15 * s,
    );
    final heartPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent.withValues(alpha: 0.35 * opacity), secAccent.withValues(alpha: 0.15 * opacity)],
      ).createShader(Rect.fromCircle(center: heartCenter, radius: 35));
    canvas.drawPath(heartPath, heartPaint);
  }

  void _paintPlatinumAurora(Canvas canvas, Size size, Color accent, Color secAccent) {
    // Flowing aurora ribbons
    final auroraPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          accent.withValues(alpha: 0.25 * opacity),
          secAccent.withValues(alpha: 0.20 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final path = Path()
      ..moveTo(0, size.height * 0.2)
      ..quadraticBezierTo(size.width * 0.4, size.height * 0.05, size.width * 0.75, size.height * 0.35)
      ..quadraticBezierTo(size.width * 0.9, size.height * 0.45, size.width, size.height * 0.28)
      ..lineTo(size.width, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(path, auroraPaint);
  }

  @override
  bool shouldRepaint(covariant _HeroScenePainter oldDelegate) {
    return oldDelegate.world.id != world.id || oldDelegate.opacity != opacity;
  }
}

