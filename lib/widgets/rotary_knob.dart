import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Luxury Hi-Fi rotary knob with tactile haptic detents and continuous angular dragging.
class RotaryKnob extends StatefulWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final String displayValue;
  final ValueChanged<double> onChanged;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final bool isEnabled;
  final double size;

  const RotaryKnob({
    super.key,
    required this.label,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    required this.displayValue,
    required this.onChanged,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    this.isEnabled = true,
    this.size = 80.0,
  });

  @override
  State<RotaryKnob> createState() => _RotaryKnobState();
}

class _RotaryKnobState extends State<RotaryKnob> {
  double _lastHapticValue = 0.0;

  void _handleDrag(DragUpdateDetails details, double knobSize) {
    if (!widget.isEnabled) return;

    // Use vertical displacement: drag up increases value, drag down decreases
    final delta = -details.primaryDelta!;
    final range = widget.max - widget.min;
    final step = range * (delta / 120.0);

    final newValue = (widget.value + step).clamp(widget.min, widget.max);
    if ((newValue - widget.value).abs() > 0.001) {
      // Check center detent (0.0 or midpoint)
      final mid = (widget.min + widget.max) / 2;
      if ((widget.value - mid).abs() > 0.05 && (newValue - mid).abs() <= 0.05) {
        HapticFeedback.selectionClick();
      } else if ((newValue - _lastHapticValue).abs() > (range * 0.10)) {
        _lastHapticValue = newValue;
        HapticFeedback.lightImpact();
      }

      widget.onChanged(newValue);
    }
  }

  @override
  Widget build(BuildContext context) {
    final knobDiameter = widget.size;
    final normValue = ((widget.value - widget.min) / (widget.max - widget.min)).clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragUpdate: (details) => _handleDrag(details, knobDiameter),
          child: SizedBox(
            width: knobDiameter,
            height: knobDiameter,
            child: CustomPaint(
              size: Size(knobDiameter, knobDiameter),
              painter: _RotaryKnobPainter(
                normValue: normValue,
                accentColor: widget.isEnabled ? widget.accentColor : AppColors.textDisabled,
                surfaceColor: widget.surfaceColor,
                borderColor: widget.borderColor,
                isEnabled: widget.isEnabled,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.label,
          style: TextStyle(
            color: widget.isEnabled ? AppColors.textPrimary : AppColors.textDisabled,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          widget.displayValue,
          style: TextStyle(
            color: widget.isEnabled ? widget.accentColor : AppColors.textDisabled,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _RotaryKnobPainter extends CustomPainter {
  final double normValue; // 0.0 to 1.0
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final bool isEnabled;

  _RotaryKnobPainter({
    required this.normValue,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.isEnabled,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    const startAngle = 135.0 * (math.pi / 180.0);
    const sweepAngle = 270.0 * (math.pi / 180.0);

    // 1. Inactive Track Arc
    final trackRadius = radius - 4;
    final trackRect = Rect.fromCircle(center: center, radius: trackRadius);
    final trackPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(trackRect, startAngle, sweepAngle, false, trackPaint);

    // 2. Active Track Arc
    if (isEnabled && normValue > 0.0) {
      final activePaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;

      // Glow behind active arc
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8.0
        ..strokeCap = StrokeCap.round;

      final currentSweep = sweepAngle * normValue;
      canvas.drawArc(trackRect, startAngle, currentSweep, false, glowPaint);
      canvas.drawArc(trackRect, startAngle, currentSweep, false, activePaint);
    }

    // 3. Dial Face Body (Concentric Circles)
    final dialRadius = radius - 12;
    final dialPaint = Paint()
      ..color = surfaceColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, dialRadius, dialPaint);

    // Dial Rim Border
    final rimPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, dialRadius, rimPaint);

    // Inner Specular Ring
    final innerRingPaint = Paint()
      ..color = AppColors.pureWhite.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, dialRadius - 4, innerRingPaint);

    // 4. Rotating Dot Indicator
    final currentAngle = startAngle + (sweepAngle * normValue);
    final indicatorDist = dialRadius - 6;
    final indicatorX = center.dx + indicatorDist * math.cos(currentAngle);
    final indicatorY = center.dy + indicatorDist * math.sin(currentAngle);

    // Indicator Glow
    if (isEnabled) {
      canvas.drawCircle(
        Offset(indicatorX, indicatorY),
        4.0,
        Paint()
          ..color = accentColor.withValues(alpha: 0.35)
          ..style = PaintingStyle.fill,
      );
    }

    // Indicator Dot
    canvas.drawCircle(
      Offset(indicatorX, indicatorY),
      2.5,
      Paint()
        ..color = isEnabled ? accentColor : AppColors.textDisabled
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _RotaryKnobPainter oldDelegate) {
    return oldDelegate.normValue != normValue ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.surfaceColor != surfaceColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.isEnabled != isEnabled;
  }
}
