import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/equalizer_service.dart';

/// Interactive haunted spectral wave flora visualizer.
/// Renders undulating ghostly harmonic waves with rising spectral flora tendrils
/// and kinetic reaction to audio playback and EQ band gains.
class HauntedWaveFloraVisualizer extends StatefulWidget {
  final double height;
  final bool isPlaying;
  final Color primaryColor;
  final Color accentColor;
  final Color surfaceColor;
  final List<EqBand>? bands;

  const HauntedWaveFloraVisualizer({
    super.key,
    this.height = 130.0,
    required this.isPlaying,
    required this.primaryColor,
    required this.accentColor,
    required this.surfaceColor,
    this.bands,
  });

  @override
  State<HauntedWaveFloraVisualizer> createState() => _HauntedWaveFloraVisualizerState();
}

class _HauntedWaveFloraVisualizerState extends State<HauntedWaveFloraVisualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _animController,
        builder: (context, _) {
          return CustomPaint(
            size: Size(double.infinity, widget.height),
            painter: _HauntedWaveFloraPainter(
              progress: _animController.value,
              isPlaying: widget.isPlaying,
              primaryColor: widget.primaryColor,
              accentColor: widget.accentColor,
              surfaceColor: widget.surfaceColor,
              bands: widget.bands,
            ),
          );
        },
      ),
    );
  }
}

class _HauntedWaveFloraPainter extends CustomPainter {
  final double progress;
  final bool isPlaying;
  final Color primaryColor;
  final Color accentColor;
  final Color surfaceColor;
  final List<EqBand>? bands;

  _HauntedWaveFloraPainter({
    required this.progress,
    required this.isPlaying,
    required this.primaryColor,
    required this.accentColor,
    required this.surfaceColor,
    this.bands,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final centerY = h * 0.55;
    final speed = isPlaying ? 1.0 : 0.35;
    final phase = progress * math.pi * 2 * speed;

    // Background subtle dark grounding box with razor border
    final bgPaint = Paint()
      ..color = surfaceColor
      ..style = PaintingStyle.fill;
    final borderPaint = Paint()
      ..color = primaryColor.withAlpha(45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), borderPaint);

    // Compute average low, mid, high gain from bands to influence wave amplitude
    double lowGain = 0.0;
    double midGain = 0.0;
    double highGain = 0.0;
    if (bands != null && bands!.isNotEmpty) {
      final len = bands!.length;
      final third = (len / 3).ceil();
      for (int i = 0; i < len; i++) {
        final g = bands![i].gainDb.clamp(-12.0, 12.0);
        if (i < third) {
          lowGain += g;
        } else if (i < third * 2) {
          midGain += g;
        } else {
          highGain += g;
        }
      }
      lowGain /= third;
      midGain /= third;
      highGain /= (len - third * 2).clamp(1, 10);
    }

    final ampScale = (isPlaying ? 1.0 : 0.4) * (1.0 + (lowGain.abs() + midGain.abs() + highGain.abs()) * 0.02);

    // 1. Ghost Wave 1 (Deep Sub harmonic)
    _drawSpectralWave(
      canvas,
      w,
      centerY,
      amplitude: 14.0 * ampScale,
      frequency: 2.5,
      phase: phase,
      strokeColor: primaryColor.withAlpha(60),
      strokeWidth: 1.0,
      fillColor: primaryColor.withAlpha(15),
      bottomY: h,
    );

    // 2. Ghost Wave 2 (Eerie Occult Mid harmonic)
    _drawSpectralWave(
      canvas,
      w,
      centerY,
      amplitude: 20.0 * ampScale,
      frequency: 4.2,
      phase: -phase * 1.3,
      strokeColor: primaryColor.withAlpha(120),
      strokeWidth: 1.2,
      fillColor: primaryColor.withAlpha(25),
      bottomY: h,
    );

    // 3. Primary Piercing Spectral Wave (High harmonic)
    _drawSpectralWave(
      canvas,
      w,
      centerY,
      amplitude: 24.0 * ampScale,
      frequency: 6.0,
      phase: phase * 1.8,
      strokeColor: primaryColor.withAlpha(230),
      strokeWidth: 1.5,
      fillColor: Colors.transparent,
      bottomY: h,
    );

    // 4. Haunted Wave Flora Tendrils: Sharp spectral filaments rising from wave crests
    final floraPaint = Paint()
      ..color = primaryColor.withAlpha(isPlaying ? 200 : 100)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final dotPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;

    const tendrilCount = 14;
    for (int i = 0; i < tendrilCount; i++) {
      final x = w * (0.06 + (i / (tendrilCount - 1)) * 0.88);
      final normX = x / w;

      // Composite wave height at x
      final waveY = centerY +
          math.sin(normX * 6.0 * math.pi + phase * 1.8) * 24.0 * ampScale +
          math.cos(normX * 4.2 * math.pi - phase * 1.3) * 12.0 * ampScale;

      // Tendril height oscillating like eerie spectral flora
      final floraLen = (18.0 + 16.0 * math.sin(phase * 2.0 + i * 0.9).abs()) * ampScale;
      final tipY = (waveY - floraLen).clamp(4.0, h - 4.0);

      // Jagged zig-zag bone spine for each tendril
      final spine = Path()
        ..moveTo(x, waveY)
        ..lineTo(x - 2.0 * math.sin(i * 1.2), waveY - floraLen * 0.4)
        ..lineTo(x + 2.5 * math.cos(i * 0.8), waveY - floraLen * 0.7)
        ..lineTo(x, tipY);
      canvas.drawPath(spine, floraPaint);

      // Occult diamond seed at tip
      final seed = Path()
        ..moveTo(x, tipY - 2.5)
        ..lineTo(x + 2.0, tipY)
        ..lineTo(x, tipY + 2.5)
        ..lineTo(x - 2.0, tipY)
        ..close();
      canvas.drawPath(seed, dotPaint);
    }

    // 5. Center Status Seal
    final tagText = isPlaying ? '⟨ ⸸ SPECTRAL HARMONICS ACTIVE ⸸ ⟩' : '⟨ ⸸ SPECTRAL HARMONICS DORMANT ⸸ ⟩';
    final tp = TextPainter(
      text: TextSpan(
        text: tagText,
        style: TextStyle(
          color: primaryColor.withAlpha(140),
          fontSize: 9.0,
          fontFamily: 'monospace',
          letterSpacing: 2.0,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((w - tp.width) / 2, 8));
  }

  void _drawSpectralWave(
    Canvas canvas,
    double w,
    double centerY, {
    required double amplitude,
    required double frequency,
    required double phase,
    required Color strokeColor,
    required double strokeWidth,
    required Color fillColor,
    required double bottomY,
  }) {
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final path = Path();
    final fillPath = Path();

    const steps = 60;
    final dx = w / steps;

    for (int i = 0; i <= steps; i++) {
      final x = i * dx;
      final normX = x / w;
      final y = centerY + math.sin(normX * frequency * math.pi + phase) * amplitude;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, bottomY);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    if (fillColor != Colors.transparent) {
      fillPath.lineTo(w, bottomY);
      fillPath.close();
      final fillPaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill;
      canvas.drawPath(fillPath, fillPaint);
    }

    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _HauntedWaveFloraPainter oldDelegate) => true;
}
