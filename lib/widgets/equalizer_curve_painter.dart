import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/equalizer_service.dart';
import '../theme/app_theme.dart';

/// Interactive draggable equalizer response curve overlaid on a subtle
/// animated audio spectrum backdrop.
class InteractiveEqCurveView extends StatefulWidget {
  final List<EqBand> bands;
  final bool isEnabled;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final bool isPlaying;
  final bool reduceEffects;
  final ValueChanged<({int index, double gainDb})>? onBandChanged;

  const InteractiveEqCurveView({
    super.key,
    required this.bands,
    this.isEnabled = true,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    this.isPlaying = false,
    this.reduceEffects = false,
    this.onBandChanged,
  });

  @override
  State<InteractiveEqCurveView> createState() => _InteractiveEqCurveViewState();
}

class _InteractiveEqCurveViewState extends State<InteractiveEqCurveView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spectrumAnimController;
  int? _activeDraggedBandIndex;
  double _lastHapticGainDb = 0.0;

  @override
  void initState() {
    super.initState();
    _spectrumAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    if (widget.isPlaying && !widget.reduceEffects) {
      _spectrumAnimController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant InteractiveEqCurveView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !widget.reduceEffects) {
      if (!_spectrumAnimController.isAnimating) {
        _spectrumAnimController.repeat();
      }
    } else {
      if (_spectrumAnimController.isAnimating) {
        _spectrumAnimController.stop();
      }
    }
  }

  @override
  void dispose() {
    _spectrumAnimController.dispose();
    super.dispose();
  }

  void _handlePanUpdate(Offset localPos, Size size) {
    if (!widget.isEnabled || widget.bands.isEmpty) return;

    final count = widget.bands.length;
    final stepX = size.width / (count + 1);

    int targetIndex = _activeDraggedBandIndex ?? 0;
    if (_activeDraggedBandIndex == null) {
      // Find closest band horizontally
      int closestIdx = 0;
      double minDist = double.infinity;
      for (int i = 0; i < count; i++) {
        final bandX = (i + 1) * stepX;
        final dist = (localPos.dx - bandX).abs();
        if (dist < minDist) {
          minDist = dist;
          closestIdx = i;
        }
      }
      targetIndex = closestIdx;
      _activeDraggedBandIndex = closestIdx;
    }

    // Convert localPos.dy to gainDb (-15.0 to +15.0 dB)
    final clampedY = localPos.dy.clamp(16.0, size.height - 16.0);
    final normY = (clampedY - 16.0) / (size.height - 32.0); // 0.0 at top (+15dB), 1.0 at bottom (-15dB)
    final gainDb = (15.0 - (normY * 30.0)).clamp(-15.0, 15.0);

    // Haptic detent at 0.0 dB
    if ((gainDb.abs() < 0.6) && (_lastHapticGainDb.abs() >= 0.6)) {
      HapticFeedback.selectionClick();
    }
    _lastHapticGainDb = gainDb;

    widget.onBandChanged?.call((index: targetIndex, gainDb: gainDb));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, 150);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) {
            _handlePanUpdate(details.localPosition, size);
          },
          onPanUpdate: (details) {
            _handlePanUpdate(details.localPosition, size);
          },
          onPanEnd: (_) {
            setState(() {
              _activeDraggedBandIndex = null;
            });
          },
          onPanCancel: () {
            setState(() {
              _activeDraggedBandIndex = null;
            });
          },
          child: Container(
            height: size.height,
            width: size.width,
            decoration: BoxDecoration(
              color: widget.surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: widget.borderColor, width: 0.8),
            ),
            clipBehavior: Clip.antiAlias,
            child: AnimatedBuilder(
              animation: _spectrumAnimController,
              builder: (context, _) {
                return CustomPaint(
                  size: size,
                  painter: _EqCurvePainter(
                    bands: widget.bands,
                    isEnabled: widget.isEnabled,
                    accentColor: widget.accentColor,
                    borderColor: widget.borderColor,
                    spectrumPhase: _spectrumAnimController.value,
                    isPlaying: widget.isPlaying && !widget.reduceEffects,
                    activeDraggedBandIndex: _activeDraggedBandIndex,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _EqCurvePainter extends CustomPainter {
  final List<EqBand> bands;
  final bool isEnabled;
  final Color accentColor;
  final Color borderColor;
  final double spectrumPhase;
  final bool isPlaying;
  final int? activeDraggedBandIndex;

  _EqCurvePainter({
    required this.bands,
    required this.isEnabled,
    required this.accentColor,
    required this.borderColor,
    required this.spectrumPhase,
    required this.isPlaying,
    required this.activeDraggedBandIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final zeroY = size.height / 2;

    // 1. Draw Zero-dB Reference Line
    final refPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.4)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, zeroY), Offset(size.width, zeroY), refPaint);

    // 2. Draw Faint Background FFT Spectrum Bars
    _paintFaintSpectrumBars(canvas, size, zeroY);

    if (bands.isEmpty) return;

    // 3. Compute Band Coordinates
    final stepX = size.width / (bands.length + 1);
    final points = <Offset>[];

    // Left boundary anchor point
    final firstGainY = _gainToY(bands.first.gainDb, size);
    points.add(Offset(0, zeroY + (firstGainY - zeroY) * 0.5));

    for (int i = 0; i < bands.length; i++) {
      final x = (i + 1) * stepX;
      final y = _gainToY(bands[i].gainDb, size);
      points.add(Offset(x, y));
    }

    // Right boundary anchor point
    final lastGainY = _gainToY(bands.last.gainDb, size);
    points.add(Offset(size.width, zeroY + (lastGainY - zeroY) * 0.5));

    // 4. Construct Smooth Catmull-Rom Spline
    final curvePath = Path();
    curvePath.moveTo(points.first.dx, points.first.dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = i > 0 ? points[i - 1] : points[i];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = i < points.length - 2 ? points[i + 2] : p2;

      final cp1x = p1.dx + (p2.dx - p0.dx) / 6;
      final cp1y = p1.dy + (p2.dy - p0.dy) / 6;
      final cp2x = p2.dx - (p3.dx - p1.dx) / 6;
      final cp2y = p2.dy - (p3.dy - p1.dy) / 6;

      curvePath.cubicTo(cp1x, cp1y, cp2x, cp2y, p2.dx, p2.dy);
    }

    // 5. Draw Glowing Gradient Fill Under the Curve
    if (isEnabled) {
      final fillPath = Path.from(curvePath)
        ..lineTo(size.width, zeroY)
        ..lineTo(0, zeroY)
        ..close();

      final fillGradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withValues(alpha: 0.28),
          accentColor.withValues(alpha: 0.04),
        ],
      );

      final fillPaint = Paint()
        ..shader = fillGradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.fill;

      canvas.drawPath(fillPath, fillPaint);
    }

    // 6. Draw Glowing Response Line
    final strokeColor = isEnabled ? accentColor : AppColors.textDisabled;
    final curvePaint = Paint()
      ..color = strokeColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (isEnabled) {
      // Glow under stroke
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.35)
        ..strokeWidth = 6.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(curvePath, glowPaint);
    }

    canvas.drawPath(curvePath, curvePaint);

    // 7. Draw Band Control Node Points
    for (int i = 0; i < bands.length; i++) {
      final pt = points[i + 1];
      final isDragged = activeDraggedBandIndex == i;

      // Outer halo when dragged
      if (isDragged) {
        canvas.drawCircle(
          pt,
          10.0,
          Paint()
            ..color = accentColor.withValues(alpha: 0.30)
            ..style = PaintingStyle.fill,
        );
      }

      // Base handle
      canvas.drawCircle(
        pt,
        isDragged ? 5.5 : 4.0,
        Paint()
          ..color = isEnabled ? accentColor : AppColors.textDisabled
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        pt,
        isDragged ? 5.5 : 4.0,
        Paint()
          ..color = AppColors.pureBlack
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke,
      );

      // 8. Value Bubble Tooltip for Dragged Node
      if (isDragged) {
        final gain = bands[i].gainDb;
        final gainText = '${gain > 0 ? '+' : ''}${gain.toStringAsFixed(1)} dB';

        final textSpan = TextSpan(
          text: gainText,
          style: TextStyle(
            color: AppColors.pureBlack,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        );
        final tp = TextPainter(
          text: textSpan,
          textDirection: TextDirection.ltr,
        )..layout();

        final bubbleWidth = tp.width + 12;
        final bubbleHeight = tp.height + 6;
        final bubbleY = (pt.dy - bubbleHeight - 10).clamp(4.0, size.height - bubbleHeight - 4.0);
        final bubbleX = (pt.dx - bubbleWidth / 2).clamp(4.0, size.width - bubbleWidth - 4.0);

        final bubbleRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(bubbleX, bubbleY, bubbleWidth, bubbleHeight),
          const Radius.circular(6),
        );

        canvas.drawRRect(
          bubbleRect,
          Paint()..color = accentColor,
        );
        tp.paint(canvas, Offset(bubbleX + 6, bubbleY + 3));
      }
    }
  }

  void _paintFaintSpectrumBars(Canvas canvas, Size size, double zeroY) {
    const barCount = 28;
    final barWidth = size.width / (barCount * 1.8);
    final barSpacing = size.width / barCount;

    final barPaint = Paint()
      ..color = (isEnabled ? accentColor : AppColors.textDisabled).withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < barCount; i++) {
      final x = i * barSpacing + (barSpacing - barWidth) / 2;
      double barHeight;

      if (isPlaying) {
        final wave = math.sin((i / 3.0) + (spectrumPhase * 2 * math.pi));
        final wave2 = math.cos((i / 5.0) - (spectrumPhase * 2 * math.pi));
        barHeight = (12.0 + (wave.abs() * 26.0) + (wave2.abs() * 18.0)).clamp(6.0, size.height * 0.7);
      } else {
        barHeight = 6.0 + (math.sin(i * 0.4).abs() * 10.0);
      }

      final barRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x + barWidth / 2, zeroY),
          width: barWidth,
          height: barHeight,
        ),
        const Radius.circular(2),
      );
      canvas.drawRRect(barRect, barPaint);
    }
  }

  double _gainToY(double gainDb, Size size) {
    final clamped = gainDb.clamp(-15.0, 15.0);
    // +15 dB is at y = 16, -15 dB is at y = size.height - 16
    final norm = (15.0 - clamped) / 30.0;
    return 16.0 + (norm * (size.height - 32.0));
  }

  @override
  bool shouldRepaint(covariant _EqCurvePainter oldDelegate) {
    return oldDelegate.bands != bands ||
        oldDelegate.isEnabled != isEnabled ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.spectrumPhase != spectrumPhase ||
        oldDelegate.activeDraggedBandIndex != activeDraggedBandIndex;
  }
}
