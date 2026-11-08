import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';

/// Renders a responsive, purely procedural vector atmospheric scene for each Themed World.
/// Fills the entire screen with deeply artistic, topic-authentic environmental visuals
/// with zero external image assets or network requests.
class ThemedHeroScene extends StatelessWidget {
  final ThemedWorld? world;
  final double? height;
  final double opacity;
  final Widget? child;

  const ThemedHeroScene({
    super.key,
    this.world,
    this.height,
    this.opacity = 1.0,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final activeWorld = world ?? ThemeManager.instance.activeWorld;

    Widget content = CustomPaint(
      painter: _HeroScenePainter(
        world: activeWorld,
        opacity: opacity,
      ),
    );

    if (child != null) {
      content = Stack(
        fit: StackFit.expand,
        children: [
          content,
          child!,
        ],
      );
    }

    if (height != null) {
      return SizedBox(
        height: height,
        width: double.infinity,
        child: content,
      );
    }

    return content;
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
    if (w <= 0 || h <= 0) return;

    final accent = world.accent;
    final secAccent = world.secondaryAccent ?? world.accentDeep;

    // Base atmospheric environmental gradient
    final baseGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        world.surfaceRaised.withValues(alpha: 0.95 * opacity),
        world.background.withValues(alpha: 0.90 * opacity),
        world.surface.withValues(alpha: 0.95 * opacity),
      ],
      stops: const [0.0, 0.55, 1.0],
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

  // ===========================================================================
  // 1. OBSIDIAN GOLD: Art Deco Palace, 24k Guilloché Diamond Lattice, Gold Rays
  // ===========================================================================
  void _paintObsidianGold(Canvas canvas, Size size, Color accent) {
    final w = size.width;
    final h = size.height;

    // Specular diagonal light ray sweep
    final rayPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          accent.withValues(alpha: 0.22 * opacity),
          accent.withValues(alpha: 0.06 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), rayPaint);

    // Guilloché concentric arcs at top-right
    final trCenter = Offset(w * 0.85, h * 0.18);
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 1; i <= 6; i++) {
      arcPaint.color = accent.withValues(alpha: (0.28 - (i * 0.035)) * opacity);
      canvas.drawCircle(trCenter, i * 36.0, arcPaint);
    }

    // Guilloché concentric arcs at bottom-left
    final blCenter = Offset(w * 0.15, h * 0.82);
    for (int i = 1; i <= 5; i++) {
      arcPaint.color = accent.withValues(alpha: (0.22 - (i * 0.035)) * opacity);
      canvas.drawCircle(blCenter, i * 42.0, arcPaint);
    }

    // Art Deco diamond chevron lattice in the middle
    final chevronPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = accent.withValues(alpha: 0.14 * opacity);

    for (double y = h * 0.35; y <= h * 0.65; y += 48.0) {
      final path = Path()
        ..moveTo(0, y)
        ..lineTo(w * 0.5, y + 24.0)
        ..lineTo(w, y);
      canvas.drawPath(path, chevronPaint);

      // Inverted diamond intersection
      final pathInv = Path()
        ..moveTo(0, y + 24.0)
        ..lineTo(w * 0.5, y)
        ..lineTo(w, y + 24.0);
      canvas.drawPath(pathInv, chevronPaint);
    }

    // Floating gold leaf flakes
    final goldDust = Paint()..color = accent.withValues(alpha: 0.65 * opacity);
    final flakeOffsets = [
      Offset(w * 0.25, h * 0.22),
      Offset(w * 0.72, h * 0.38),
      Offset(w * 0.18, h * 0.55),
      Offset(w * 0.88, h * 0.68),
      Offset(w * 0.45, h * 0.85),
      Offset(w * 0.65, h * 0.12),
    ];
    for (final pt in flakeOffsets) {
      canvas.drawCircle(pt, 1.6, goldDust);
    }
  }

  // ===========================================================================
  // 2. MIDNIGHT JAZZ: Smoky Speakeasy Spotlight, Saxophone Curve, Acoustic Waves
  // ===========================================================================
  void _paintMidnightJazz(Canvas canvas, Size size, Color accent) {
    final w = size.width;
    final h = size.height;

    // Diagonal theatrical speakeasy spotlight cone
    final spotlightPath = Path()
      ..moveTo(w * 0.90, 0)
      ..lineTo(w, 0)
      ..lineTo(w * 0.40, h)
      ..lineTo(0, h)
      ..close();

    final spotlightPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          accent.withValues(alpha: 0.32 * opacity),
          accent.withValues(alpha: 0.12 * opacity),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(spotlightPath, spotlightPaint);

    // Warm radial glow in upper right lounge
    final loungeGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.65, -0.45),
        radius: 0.85,
        colors: [
          accent.withValues(alpha: 0.35 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), loungeGlow);

    // Graceful brass saxophone / soundhole silhouette curve
    final saxPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = accent.withValues(alpha: 0.32 * opacity);

    final saxPath = Path()
      ..moveTo(w * 0.88, h * 0.18)
      ..cubicTo(w * 0.72, h * 0.28, w * 0.95, h * 0.42, w * 0.78, h * 0.52)
      ..cubicTo(w * 0.65, h * 0.60, w * 0.55, h * 0.56, w * 0.52, h * 0.64)
      ..cubicTo(w * 0.48, h * 0.72, w * 0.62, h * 0.82, w * 0.75, h * 0.78);
    canvas.drawPath(saxPath, saxPaint);

    // Acoustic soundhole rings radiating outward
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final soundCenter = Offset(w * 0.78, h * 0.52);

    for (int i = 1; i <= 4; i++) {
      wavePaint.color = accent.withValues(alpha: (0.24 - (i * 0.05)) * opacity);
      canvas.drawCircle(soundCenter, i * 44.0, wavePaint);
    }

    // Horizontal guitar strings & fret wire vectors
    final stringPaint = Paint()
      ..color = accent.withValues(alpha: 0.18 * opacity)
      ..strokeWidth = 1.0;
    for (int i = 0; i < 6; i++) {
      final y = h * 0.68 + (i * 18.0);
      canvas.drawLine(Offset(w * 0.20, y), Offset(w, y), stringPaint);
    }
  }

  // ===========================================================================
  // 3. NORDIC FROST: Arctic Aurora Curtains, Ice Peaks, Polar Stars
  // ===========================================================================
  void _paintNordicFrost(Canvas canvas, Size size, Color accent) {
    final w = size.width;
    final h = size.height;

    // Aurora Borealis Curtains: Multiple undulating sinusoidal ribbons
    for (int layer = 0; layer < 3; layer++) {
      final ribbonPath = Path();
      final startY = h * (0.10 + layer * 0.12);
      ribbonPath.moveTo(0, startY);

      for (double x = 0; x <= w; x += 20) {
        final waveY = startY +
            math.sin((x / w) * 3 * math.pi + (layer * 1.5)) * 42.0 +
            math.cos((x / w) * 2 * math.pi) * 22.0;
        ribbonPath.lineTo(x, waveY);
      }
      ribbonPath.lineTo(w, 0);
      ribbonPath.lineTo(0, 0);
      ribbonPath.close();

      final ribbonPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: (0.35 - layer * 0.08) * opacity),
            (world.secondaryAccent ?? accent).withValues(alpha: (0.20 - layer * 0.05) * opacity),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.55));
      canvas.drawPath(ribbonPath, ribbonPaint);
    }

    // Glacial mountain peaks along the lower horizon
    final mountainPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accent.withValues(alpha: 0.22 * opacity),
          world.background.withValues(alpha: 0.90 * opacity),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.65, w, h * 0.35));

    final mountainPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.82)
      ..lineTo(w * 0.22, h * 0.70)
      ..lineTo(w * 0.42, h * 0.85)
      ..lineTo(w * 0.68, h * 0.66)
      ..lineTo(w * 0.88, h * 0.80)
      ..lineTo(w, h * 0.74)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(mountainPath, mountainPaint);

    // Crystalline ice facet lines on the mountain slopes
    final facetPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = accent.withValues(alpha: 0.28 * opacity);

    canvas.drawLine(Offset(w * 0.22, h * 0.70), Offset(w * 0.28, h * 0.88), facetPaint);
    canvas.drawLine(Offset(w * 0.68, h * 0.66), Offset(w * 0.60, h * 0.84), facetPaint);
    canvas.drawLine(Offset(w * 0.68, h * 0.66), Offset(w * 0.78, h * 0.86), facetPaint);

    // Polar diamond starbursts
    final starPaint = Paint()..color = world.textPrimary.withValues(alpha: 0.80 * opacity);
    final starOffsets = [
      Offset(w * 0.82, h * 0.08),
      Offset(w * 0.15, h * 0.14),
      Offset(w * 0.62, h * 0.22),
      Offset(w * 0.90, h * 0.32),
    ];
    for (final s in starOffsets) {
      canvas.drawCircle(s, 1.8, starPaint);
      canvas.drawLine(s - const Offset(5, 0), s + const Offset(5, 0), starPaint..strokeWidth = 0.8);
      canvas.drawLine(s - const Offset(0, 5), s + const Offset(0, 5), starPaint..strokeWidth = 0.8);
    }
  }

  // ===========================================================================
  // 4. DEEP OCEAN: Abyssal Volumetric Caustics, Sonar Radar, Bubble Plankton
  // ===========================================================================
  void _paintDeepOcean(Canvas canvas, Size size, Color accent) {
    final w = size.width;
    final h = size.height;

    // Volumetric sun ray light caustics filtering down from surface
    for (int i = 0; i < 4; i++) {
      final rayStart = w * (0.15 + (i * 0.22));
      final rayPath = Path()
        ..moveTo(rayStart, 0)
        ..lineTo(rayStart + 35, 0)
        ..lineTo(rayStart + 120, h * 0.75)
        ..lineTo(rayStart + 40, h * 0.75)
        ..close();

      final rayPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: (0.28 - (i * 0.04)) * opacity),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.75));
      canvas.drawPath(rayPath, rayPaint);
    }

    // Submarine sonar radar range rings
    final sonarCenter = Offset(w * 0.50, h * 0.38);
    final sonarPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 1; i <= 5; i++) {
      sonarPaint.color = accent.withValues(alpha: (0.26 - (i * 0.04)) * opacity);
      canvas.drawCircle(sonarCenter, i * 42.0, sonarPaint);
    }

    // Sonar sweep line & crosshair ticks
    final tickPaint = Paint()
      ..color = accent.withValues(alpha: 0.22 * opacity)
      ..strokeWidth = 0.8;
    canvas.drawLine(sonarCenter - Offset(w * 0.45, 0), sonarCenter + Offset(w * 0.45, 0), tickPaint);
    canvas.drawLine(sonarCenter - Offset(0, h * 0.22), sonarCenter + Offset(0, h * 0.22), tickPaint);

    // Abyssal deep ocean wave current path
    final currentPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = accent.withValues(alpha: 0.30 * opacity);

    for (int c = 0; c < 3; c++) {
      final yOffset = h * 0.72 + (c * 32.0);
      final currentPath = Path()..moveTo(0, yOffset);
      for (double x = 0; x <= w; x += 30) {
        final y = yOffset + math.sin((x / w) * 3 * math.pi + (c * 1.2)) * 14.0;
        currentPath.lineTo(x, y);
      }
      canvas.drawPath(currentPath, currentPaint..color = accent.withValues(alpha: (0.26 - c * 0.06) * opacity));
    }

    // Rising bioluminescent bubble plankton
    final bubblePaint = Paint()..color = accent.withValues(alpha: 0.55 * opacity);
    final bubbleOffsets = [
      Offset(w * 0.18, h * 0.85),
      Offset(w * 0.32, h * 0.65),
      Offset(w * 0.75, h * 0.88),
      Offset(w * 0.82, h * 0.52),
      Offset(w * 0.48, h * 0.78),
      Offset(w * 0.65, h * 0.35),
    ];
    for (final b in bubbleOffsets) {
      canvas.drawCircle(b, 2.4, bubblePaint);
    }
  }

  // ===========================================================================
  // 5. 80s SYNTHWAVE: Outrun Striped Sun, 3D Neon Horizon Grid, Laser Lasers
  // ===========================================================================
  void _paintSynthwave(Canvas canvas, Size size, Color accent, Color secAccent) {
    final w = size.width;
    final h = size.height;
    final horizonY = h * 0.54;

    // Radiant Outrun sunset sky glow
    final skyGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.0, 0.08),
        radius: 0.95,
        colors: [
          accent.withValues(alpha: 0.55 * opacity),
          secAccent.withValues(alpha: 0.25 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, horizonY + 60));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, horizonY), skyGlow);

    // Giant Outrun Striped Sun
    final sunCenter = Offset(w * 0.50, horizonY - 10);
    final sunRadius = w * 0.28;

    final sunPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          (world.secondaryAccent ?? accent).withValues(alpha: 0.95 * opacity),
          accent.withValues(alpha: 0.95 * opacity),
          secAccent.withValues(alpha: 0.90 * opacity),
        ],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: sunRadius));

    canvas.save();
    // Clip sun to circle
    final sunClipPath = Path()
      ..addOval(Rect.fromCircle(center: sunCenter, radius: sunRadius));
    canvas.clipPath(sunClipPath);
    canvas.drawCircle(sunCenter, sunRadius, sunPaint);

    // Black horizontal slat lines slicing the sun (iconic 80s Outrun look)
    final slatPaint = Paint()..color = world.background;
    for (int i = 0; i < 7; i++) {
      final slatH = 2.0 + (i * 1.5);
      final slatY = sunCenter.dy - (sunRadius * 0.2) + (i * 14.0);
      canvas.drawRect(Rect.fromLTWH(sunCenter.dx - sunRadius, slatY, sunRadius * 2, slatH), slatPaint);
    }
    canvas.restore();

    // Radiant Neon Horizon Line
    final horizonPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.transparent,
          accent.withValues(alpha: 0.95 * opacity),
          secAccent.withValues(alpha: 0.95 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, horizonY - 2, w, 4));
    canvas.drawRect(Rect.fromLTWH(0, horizonY - 2, w, 4), horizonPaint);

    // Infinite 3D Perspective Wireframe Grid across lower half
    final gridLinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = secAccent.withValues(alpha: 0.35 * opacity);

    // Horizontal perspective lines with logarithmic spacing
    for (int i = 1; i <= 10; i++) {
      final factor = math.pow(i / 10.0, 2.2);
      final y = horizonY + (h - horizonY) * factor;
      gridLinePaint.color = secAccent.withValues(alpha: (0.15 + (i * 0.045)) * opacity);
      canvas.drawLine(Offset(0, y), Offset(w, y), gridLinePaint);
    }

    // Radiating vertical perspective lines converging to sun horizon
    for (double i = -6; i <= 6; i += 1.0) {
      final xBottom = (w * 0.50) + (i * w * 0.16);
      canvas.drawLine(Offset(w * 0.50, horizonY), Offset(xBottom, h), gridLinePaint..color = accent.withValues(alpha: 0.32 * opacity));
    }
  }

  // ===========================================================================
  // 6. VINTAGE LO-FI: Concentric Vinyl Grooves, Cassette Spools, Sepia Grain
  // ===========================================================================
  void _paintVintageLofi(Canvas canvas, Size size, Color accent) {
    final w = size.width;
    final h = size.height;

    // Warm incandescent lamp vignette in upper left
    final lampGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.6, -0.6),
        radius: 0.85,
        colors: [
          accent.withValues(alpha: 0.35 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), lampGlow);

    // Large Authentic Vinyl Record Grooves
    final vinylCenter = Offset(w * 0.50, h * 0.42);
    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 1; i <= 10; i++) {
      groovePaint.color = accent.withValues(alpha: (0.28 - (i * 0.022)) * opacity);
      canvas.drawCircle(vinylCenter, 30.0 + (i * 24.0), groovePaint);
    }

    // Vinyl anisotropic specular light wedge
    final wedgePath = Path()
      ..moveTo(vinylCenter.dx, vinylCenter.dy)
      ..lineTo(vinylCenter.dx + 160, vinylCenter.dy - 120)
      ..lineTo(vinylCenter.dx + 220, vinylCenter.dy - 60)
      ..close();
    final wedgePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.22 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: vinylCenter, radius: 240));
    canvas.drawPath(wedgePath, wedgePaint);

    // Dual Retro Cassette Tape Spools
    final s1 = Offset(w * 0.32, h * 0.78);
    final s2 = Offset(w * 0.68, h * 0.78);
    final spoolPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = accent.withValues(alpha: 0.38 * opacity);

    for (final center in [s1, s2]) {
      canvas.drawCircle(center, 38, spoolPaint);
      canvas.drawCircle(center, 14, spoolPaint..strokeWidth = 2.2);

      // 3-Spoke Hub
      for (int i = 0; i < 3; i++) {
        final a = i * (2 * math.pi / 3);
        final p1 = center + Offset(math.cos(a) * 14, math.sin(a) * 14);
        final p2 = center + Offset(math.cos(a) * 38, math.sin(a) * 38);
        canvas.drawLine(p1, p2, spoolPaint..strokeWidth = 1.4);
      }
    }

    // Magnetic tape bridge ribbon
    canvas.drawLine(s1 + const Offset(0, 24), s2 + const Offset(0, 24), spoolPaint..strokeWidth = 1.8);
  }

  // ===========================================================================
  // 7. BLOODMOON HORROR: Eclipsed Blood Moon, Gothic Altar Spires, Blood Mist
  // ===========================================================================
  void _paintBloodmoon(Canvas canvas, Size size, Color accent) {
    final w = size.width;
    final h = size.height;

    // Glowing Eclipsed Blood Moon
    final moonCenter = Offset(w * 0.78, h * 0.18);

    // Radiant Bloodmoon Corona Halos
    final haloPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.55 * opacity),
          accent.withValues(alpha: 0.18 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: moonCenter, radius: 110));
    canvas.drawCircle(moonCenter, 110, haloPaint);

    // Solid Blood Moon
    final moonSolid = Paint()..color = accent.withValues(alpha: 0.88 * opacity);
    canvas.drawCircle(moonCenter, 44, moonSolid);

    // Dark eclipse shadow bite
    final eclipse = Paint()..color = world.background;
    canvas.drawCircle(moonCenter + const Offset(-12, -10), 40, eclipse);

    // Creeping Blood-Red Fog & Nebula across the middle
    final fogPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.transparent,
          accent.withValues(alpha: 0.25 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.35, w, h * 0.35));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.35, w, h * 0.35), fogPaint);

    // Towering Gothic Cathedral Spires & Pinnacles rising from the bottom
    final cathedralPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accent.withValues(alpha: 0.32 * opacity),
          world.background.withValues(alpha: 0.95 * opacity),
        ],
      ).createShader(Rect.fromLTWH(0, h * 0.65, w, h * 0.35));

    final cathedralPath = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * 0.85)
      ..lineTo(w * 0.12, h * 0.72) // Spire 1
      ..lineTo(w * 0.18, h * 0.82)
      ..lineTo(w * 0.30, h * 0.80)
      ..lineTo(w * 0.38, h * 0.64) // Great Central Spire
      ..lineTo(w * 0.46, h * 0.82)
      ..lineTo(w * 0.60, h * 0.84)
      ..lineTo(w * 0.72, h * 0.68) // Spire 3
      ..lineTo(w * 0.82, h * 0.86)
      ..lineTo(w * 0.94, h * 0.75) // Spire 4
      ..lineTo(w, h * 0.80)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(cathedralPath, cathedralPaint);

    // Gothic thorny silhouette brambles along the sides
    final thornPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = accent.withValues(alpha: 0.42 * opacity);

    final thornPath = Path()
      ..moveTo(0, h * 0.55)
      ..cubicTo(w * 0.22, h * 0.48, w * 0.10, h * 0.38, w * 0.26, h * 0.28);
    canvas.drawPath(thornPath, thornPaint);

    // Floating crimson cinder embers
    final emberPaint = Paint()..color = accent.withValues(alpha: 0.75 * opacity);
    final emberOffsets = [
      Offset(w * 0.28, h * 0.45),
      Offset(w * 0.65, h * 0.58),
      Offset(w * 0.42, h * 0.32),
      Offset(w * 0.85, h * 0.48),
      Offset(w * 0.15, h * 0.62),
    ];
    for (final e in emberOffsets) {
      canvas.drawCircle(e, 1.8, emberPaint);
    }
  }

  // ===========================================================================
  // 8. MATRIX HACKER: Cascading Green Digital Rain, Telemetry Radar, CRT Scan
  // ===========================================================================
  void _paintMatrixHacker(Canvas canvas, Size size, Color accent) {
    final w = size.width;
    final h = size.height;

    // Full-screen CRT Phosphor Scanlines
    final scanlinePaint = Paint()
      ..color = accent.withValues(alpha: 0.08 * opacity)
      ..strokeWidth = 1.0;
    for (double y = 0; y < h; y += 4.5) {
      canvas.drawLine(Offset(0, y), Offset(w, y), scanlinePaint);
    }

    // Large Hexagonal Cyberdeck Telemetry Radar Reticle
    final hexCenter = Offset(w * 0.76, h * 0.24);
    final hexPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = accent.withValues(alpha: 0.35 * opacity);

    for (int ring = 1; ring <= 3; ring++) {
      final r = ring * 36.0;
      final hexPath = Path();
      for (int i = 0; i < 6; i++) {
        final a = i * (math.pi / 3);
        final pt = hexCenter + Offset(math.cos(a) * r, math.sin(a) * r);
        if (i == 0) {
          hexPath.moveTo(pt.dx, pt.dy);
        } else {
          hexPath.lineTo(pt.dx, pt.dy);
        }
      }
      hexPath.close();
      canvas.drawPath(hexPath, hexPaint..color = accent.withValues(alpha: (0.35 - ring * 0.07) * opacity));
    }

    // Telemetry radar tick marks
    for (int i = 0; i < 12; i++) {
      final a = i * (math.pi / 6);
      final p1 = hexCenter + Offset(math.cos(a) * 108, math.sin(a) * 108);
      final p2 = hexCenter + Offset(math.cos(a) * 118, math.sin(a) * 118);
      canvas.drawLine(p1, p2, hexPaint..color = accent.withValues(alpha: 0.40 * opacity));
    }

    // Vertical Columns of Green Digital Code Rain Glyphs
    final glyphs = ['0', '1', 'F', 'A', '7', 'C', 'X', '9', 'B', '4', 'E', '0', '1'];
    final textStyleDim = TextStyle(
      color: accent.withValues(alpha: 0.32 * opacity),
      fontSize: 10,
      fontFamily: 'monospace',
      fontWeight: FontWeight.w700,
    );
    final textStyleBright = TextStyle(
      color: world.textPrimary.withValues(alpha: 0.95 * opacity),
      fontSize: 10,
      fontFamily: 'monospace',
      fontWeight: FontWeight.w900,
    );

    // Paint 10 columns across the screen width
    for (int col = 0; col < 10; col++) {
      final colX = (col * (w / 9.5)) + 8.0;
      final startY = (col * 37.0) % (h * 0.4);

      for (int row = 0; row < 12; row++) {
        final glyphY = startY + (row * 15.0);
        if (glyphY > h) break;

        final isHead = row == 11;
        final char = glyphs[(col + row) % glyphs.length];
        final tp = TextPainter(
          text: TextSpan(
            text: char,
            style: isHead ? textStyleBright : textStyleDim,
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(colX, glyphY));
      }
    }

    // Cyber circuit wireframes across bottom
    final circuitPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = accent.withValues(alpha: 0.28 * opacity);

    final circuitPath = Path()
      ..moveTo(0, h * 0.88)
      ..lineTo(w * 0.30, h * 0.88)
      ..lineTo(w * 0.42, h * 0.94)
      ..lineTo(w, h * 0.94);
    canvas.drawPath(circuitPath, circuitPaint);
  }

  // ===========================================================================
  // 9. SWEETHEART ROMANCE: Pastel Rose Dusk, Interlocking Hearts, Drifting Petals
  // ===========================================================================
  void _paintSweetheartRomance(Canvas canvas, Size size, Color accent, Color secAccent) {
    final w = size.width;
    final h = size.height;

    // Romantic Sunset Blush Glow
    final glowPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.65, -0.2),
        radius: 0.90,
        colors: [
          accent.withValues(alpha: 0.40 * opacity),
          secAccent.withValues(alpha: 0.20 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), glowPaint);

    // Twin Interlocking Golden-Rimmed Hearts
    void drawHeart(Offset center, double s, double angleRad, Color color) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angleRad);
      final p = Path()
        ..moveTo(0, 16 * s)
        ..cubicTo(-28 * s, -16 * s, -12 * s, -34 * s, 0, -14 * s)
        ..cubicTo(12 * s, -34 * s, 28 * s, -16 * s, 0, 16 * s);

      final fill = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.45 * opacity), color.withValues(alpha: 0.15 * opacity)],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: 30 * s));
      canvas.drawPath(p, fill);

      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = color.withValues(alpha: 0.65 * opacity);
      canvas.drawPath(p, stroke);
      canvas.restore();
    }

    final h1 = Offset(w * 0.78, h * 0.22);
    final h2 = Offset(w * 0.85, h * 0.28);
    drawHeart(h1, 1.4, -0.12, accent);
    drawHeart(h2, 1.05, 0.18, secAccent);

    // Drifting Cherry Blossom Petals
    final petalPaint = Paint()..color = accent.withValues(alpha: 0.38 * opacity);
    final petalOffsets = [
      Offset(w * 0.22, h * 0.28),
      Offset(w * 0.62, h * 0.42),
      Offset(w * 0.15, h * 0.68),
      Offset(w * 0.78, h * 0.62),
      Offset(w * 0.45, h * 0.85),
      Offset(w * 0.88, h * 0.82),
    ];
    for (final pt in petalOffsets) {
      canvas.drawOval(Rect.fromCenter(center: pt, width: 14, height: 7), petalPaint);
    }
  }

  // ===========================================================================
  // 10. PLATINUM AURORA: Brushed Titanium Grain, Swirling Emerald-Violet Nebula
  // ===========================================================================
  void _paintPlatinumAurora(Canvas canvas, Size size, Color accent, Color secAccent) {
    final w = size.width;
    final h = size.height;
    final celestialViolet = secAccent;

    // Brushed titanium anisotropic linear grain
    final grainPaint = Paint()
      ..color = accent.withValues(alpha: 0.08 * opacity)
      ..strokeWidth = 0.8;
    for (double x = 0; x < w; x += 8.0) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), grainPaint);
    }

    // Swirling Dual-Color Cosmic Nebula: Emerald (Accent) & Royal Violet (SecAccent)
    // Ribbon 1: Royal Violet
    final p1 = Path()
      ..moveTo(0, h * 0.15)
      ..cubicTo(w * 0.35, h * 0.42, w * 0.65, 0, w, h * 0.28)
      ..lineTo(w, 0)
      ..lineTo(0, 0)
      ..close();
    final violetPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [celestialViolet.withValues(alpha: 0.45 * opacity), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.5));
    canvas.drawPath(p1, violetPaint);

    // Ribbon 2: Polar Emerald
    final p2 = Path()
      ..moveTo(0, h * 0.35)
      ..cubicTo(w * 0.30, h * 0.10, w * 0.70, h * 0.55, w, h * 0.20)
      ..lineTo(w, 0)
      ..lineTo(0, 0)
      ..close();
    final emeraldPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accent.withValues(alpha: 0.50 * opacity), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, w, h * 0.5));
    canvas.drawPath(p2, emeraldPaint);

    // Orbiting Planetary Celestial Rings at middle-right
    final ringCenter = Offset(w * 0.82, h * 0.48);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (int i = 1; i <= 4; i++) {
      ringPaint.color = accent.withValues(alpha: (0.32 - i * 0.06) * opacity);
      canvas.drawOval(
        Rect.fromCenter(center: ringCenter, width: i * 64.0, height: i * 22.0),
        ringPaint,
      );
    }

    // Cosmic starlight cluster
    final starPaint = Paint()..color = world.textPrimary.withValues(alpha: 0.90 * opacity);
    final stars = [
      Offset(w * 0.78, h * 0.28),
      Offset(w * 0.88, h * 0.42),
      Offset(w * 0.22, h * 0.18),
      Offset(w * 0.68, h * 0.65),
      Offset(w * 0.15, h * 0.82),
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
