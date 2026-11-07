import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/theme_pack.dart';

/// The authoritative SONIQO Brand Emblem Painter.
/// "Sound, reduced to its purest form."
/// An original sound geometry signature uniting:
/// - Acoustic orbital resonance rings with a subtle 45-degree lower-right Q-resonance vector.
/// - 7 calibrated precision frequency pillars.
/// - A continuous sinusoidal S-harmonic wave flowing through the center of the acoustic structure.
class SoniqoEmblemPainter extends CustomPainter {
  final Color color;
  final double progress; // 0.0 to 1.0 for unfolding/reveal animation
  final bool showOrbitalRing;

  const SoniqoEmblemPainter({
    this.color = AppColors.primaryText,
    this.progress = 1.0,
    this.showOrbitalRing = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    // 1. Orbital Acoustic Ring & Q-Resonance Vector
    if (showOrbitalRing && progress > 0.25) {
      final ringProgress = ((progress - 0.25) / 0.75).clamp(0.0, 1.0);
      final ringRadius = radius * 0.88;
      final strokeW = math.max(1.4, radius * 0.055);

      final ringPaint = Paint()
        ..color = color.withAlpha((190 * ringProgress).round())
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round;

      final sweep = (math.pi * 0.68) * ringProgress;

      // Top acoustic arc (Northern hemisphere)
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius),
        -math.pi / 2 - sweep / 2,
        sweep,
        false,
        ringPaint,
      );

      // Bottom acoustic arc (Southern hemisphere)
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringRadius),
        math.pi / 2 - sweep / 2,
        sweep,
        false,
        ringPaint,
      );

      // Q Resonance Nodal Vector (Lower-right acoustic impulse completing the Q sphere)
      if (ringProgress > 0.35) {
        final qProgress = ((ringProgress - 0.35) / 0.65).clamp(0.0, 1.0);
        const qAngle = math.pi / 4; // 45 degrees SE
        final qStart = Offset(
          center.dx + (ringRadius * 0.72) * math.cos(qAngle),
          center.dy + (ringRadius * 0.72) * math.sin(qAngle),
        );
        final qEnd = Offset(
          center.dx + (ringRadius * 1.10 * qProgress) * math.cos(qAngle),
          center.dy + (ringRadius * 1.10 * qProgress) * math.sin(qAngle),
        );
        final qPaint = Paint()
          ..color = color.withAlpha((210 * qProgress).round())
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW * 1.15
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(qStart, qEnd, qPaint);
      }
    }

    // 2. Harmonic Frequency Pillars (Core sound spectrum)
    final totalWidth = radius * 1.12;
    const barCount = 7;
    // Calibrated acoustic amplitude ratios
    const barRatios = [0.26, 0.54, 0.84, 1.00, 0.84, 0.54, 0.26];
    final barSpacing = totalWidth / (barCount * 1.55);
    final barWidth = barSpacing * 0.68;
    final maxBarHeight = radius * 1.18;
    final startX = center.dx - (totalWidth / 2) + (barWidth / 2);

    final barPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    for (int i = 0; i < barCount; i++) {
      final barDelay = (i / barCount) * 0.40;
      final barProgress = ((progress - barDelay) / 0.60).clamp(0.0, 1.0);
      if (barProgress <= 0.0) continue;

      final barHeight = maxBarHeight * barRatios[i] * barProgress;
      final x = startX + i * (barWidth + barSpacing * 0.55);

      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, center.dy),
          width: math.max(1.8, barWidth),
          height: math.max(1.8, barHeight),
        ),
        Radius.circular(barWidth / 2),
      );
      canvas.drawRRect(rect, barPaint);
    }

    // 3. Continuous Sinusoidal S-Harmonic Spine (S monogram acoustic flow)
    if (progress > 0.40 && radius > 16) {
      final sProgress = ((progress - 0.40) / 0.60).clamp(0.0, 1.0);
      final halfW = totalWidth * 0.44 * sProgress;
      final amp = maxBarHeight * 0.30;

      final p0 = Offset(center.dx - halfW, center.dy + amp * 0.45);
      final cp1 = Offset(center.dx - halfW * 0.55, center.dy - amp * 0.95);
      final mid = Offset(center.dx, center.dy);
      final cp2 = Offset(center.dx + halfW * 0.55, center.dy + amp * 0.95);
      final p1 = Offset(center.dx + halfW, center.dy - amp * 0.45);

      final sPath = Path()
        ..moveTo(p0.dx, p0.dy)
        ..cubicTo(cp1.dx, cp1.dy, mid.dx - halfW * 0.15, mid.dy - amp * 0.15, mid.dx, mid.dy)
        ..cubicTo(mid.dx + halfW * 0.15, mid.dy + amp * 0.15, cp2.dx, cp2.dy, p1.dx, p1.dy);

      final sPaint = Paint()
        ..color = color.withAlpha((140 * sProgress).round())
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, radius * 0.038)
        ..strokeCap = StrokeCap.round;

      canvas.drawPath(sPath, sPaint);
    }
  }

  @override
  bool shouldRepaint(covariant SoniqoEmblemPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.progress != progress ||
        oldDelegate.showOrbitalRing != showOrbitalRing;
  }
}

/// Standalone scalable SONIQO brand mark widget.
class SoniqoEmblem extends StatelessWidget {
  final double size;
  final Color? color;
  final double progress;
  final bool showOrbitalRing;

  const SoniqoEmblem({
    super.key,
    this.size = 48.0,
    this.color,
    this.progress = 1.0,
    this.showOrbitalRing = true,
  });

  @override
  Widget build(BuildContext context) {
    Color effectiveColor = color ?? context.soniqo.textPrimary;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: SoniqoEmblemPainter(
          color: effectiveColor,
          progress: progress,
          showOrbitalRing: showOrbitalRing,
        ),
      ),
    );
  }
}

/// Scalable SONIQO wordmark in porcelain typography.
class SoniqoWordmark extends StatelessWidget {
  final double fontSize;
  final Color? color;
  final double letterSpacing;
  final FontWeight fontWeight;

  const SoniqoWordmark({
    super.key,
    this.fontSize = 20.0,
    this.color,
    this.letterSpacing = 4.5,
    this.fontWeight = FontWeight.w700,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final effectiveColor = color ?? theme.textPrimary;
    return Text(
      'SONIQO',
      style: TextStyle(
        fontFamily: theme.headingFont,
        fontSize: fontSize,
        fontWeight: fontWeight,
        letterSpacing: letterSpacing,
        color: effectiveColor,
      ),
    );
  }
}

/// Themed Vinyl Fallback Painter for tracks without artwork.
/// Adapts gracefully to the active theme palette while preserving the tactile vinyl aesthetic.
class MonochromeVinylFallbackPainter extends CustomPainter {
  final Color? surfaceColor;
  final Color? grooveColor;
  final Color? labelColor;
  final Color? spindleColor;
  final Color? holeColor;

  const MonochromeVinylFallbackPainter({
    this.surfaceColor,
    this.grooveColor,
    this.labelColor,
    this.spindleColor,
    this.holeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    // 1. Vinyl Outer Body (Themed surface base)
    final basePaint = Paint()
      ..color = surfaceColor ?? AppColors.primarySurface
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, basePaint);

    // 2. Concentric Vinyl Grooves
    final groovePaint = Paint()
      ..color = (grooveColor ?? AppColors.divider).withAlpha(120)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;

    for (double r = radius * 0.38; r < radius * 0.94; r += radius * 0.08) {
      canvas.drawCircle(center, r, groovePaint);
    }

    // 3. Center Label Area (Themed elevated surface)
    final labelPaint = Paint()
      ..color = labelColor ?? AppColors.elevatedSurface
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.32, labelPaint);

    // 4. Center Spindle Rings (Themed accent highlights)
    final spindleRingPaint = Paint()
      ..color = (spindleColor ?? AppColors.silver).withAlpha(160)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, radius * 0.28, spindleRingPaint);

    // 5. Spindle Hole (Themed background center)
    final holePaint = Paint()
      ..color = holeColor ?? AppColors.primaryBackground
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.09, holePaint);
  }

  @override
  bool shouldRepaint(covariant MonochromeVinylFallbackPainter oldDelegate) =>
      surfaceColor != oldDelegate.surfaceColor ||
      grooveColor != oldDelegate.grooveColor ||
      labelColor != oldDelegate.labelColor ||
      spindleColor != oldDelegate.spindleColor ||
      holeColor != oldDelegate.holeColor;
}
