import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';

/// Luxury Hi-Fi rotary knob with tactile haptic detents, continuous angular dragging,
/// and bespoke procedural hardware personalities across SONIQO's 10 Themed Worlds.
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
  final String? themeId;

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
    this.themeId,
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
    final effectiveThemeId = widget.themeId ?? ThemeManager.instance.activeWorld.id;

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
                themeId: effectiveThemeId,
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
  final String themeId;

  _RotaryKnobPainter({
    required this.normValue,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.isEnabled,
    required this.themeId,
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

    // Theme-specific Dial Face Textures
    _paintThemedDialTexture(canvas, center, dialRadius, startAngle, sweepAngle);

    // Inner Specular Ring
    final innerRingPaint = Paint()
      ..color = AppColors.pureWhite.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, dialRadius - 4, innerRingPaint);

    // 4. Rotating Indicator Needle or Dot
    final currentAngle = startAngle + (sweepAngle * normValue);
    final indicatorDist = dialRadius - 6;
    final indicatorX = center.dx + indicatorDist * math.cos(currentAngle);
    final indicatorY = center.dy + indicatorDist * math.sin(currentAngle);

    // Draw pointer line from center towards indicator
    final pointerPaint = Paint()
      ..color = isEnabled ? accentColor.withAlpha(190) : AppColors.textDisabled.withAlpha(120)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(center.dx + 4 * math.cos(currentAngle), center.dy + 4 * math.sin(currentAngle)),
      Offset(indicatorX - 3 * math.cos(currentAngle), indicatorY - 3 * math.sin(currentAngle)),
      pointerPaint,
    );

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

  void _paintThemedDialTexture(Canvas canvas, Offset center, double radius, double startAngle, double sweepAngle) {
    switch (themeId) {
      case 'vintage_lofi':
        // Machined aluminum ribbed grip slots
        final gripPaint = Paint()
          ..color = borderColor.withAlpha(70)
          ..strokeWidth = 1.0;
        for (int i = 0; i < 8; i++) {
          final a = i * (math.pi / 4);
          canvas.drawLine(
            Offset(center.dx + (radius - 5) * math.cos(a), center.dy + (radius - 5) * math.sin(a)),
            Offset(center.dx + radius * math.cos(a), center.dy + radius * math.sin(a)),
            gripPaint,
          );
        }
        break;

      case 'matrix_hacker':
        // Green phosphor crosshair in center
        final crossPaint = Paint()
          ..color = accentColor.withAlpha(80)
          ..strokeWidth = 0.8;
        canvas.drawLine(Offset(center.dx - 4, center.dy), Offset(center.dx + 4, center.dy), crossPaint);
        canvas.drawLine(Offset(center.dx, center.dy - 4), Offset(center.dx, center.dy + 4), crossPaint);
        break;

      case 'midnight_jazz':
        // Bakelite vintage calibration dots around the perimeter
        final dotPaint = Paint()
          ..color = accentColor.withAlpha(60)
          ..style = PaintingStyle.fill;
        for (int i = 0; i <= 6; i++) {
          final a = startAngle + (sweepAngle * (i / 6));
          final px = center.dx + (radius - 5) * math.cos(a);
          final py = center.dy + (radius - 5) * math.sin(a);
          canvas.drawCircle(Offset(px, py), 1.0, dotPaint);
        }
        break;

      case 'obsidian_gold':
        // 24k luxury diamond center crest
        final diamondPath = Path();
        diamondPath.moveTo(center.dx, center.dy - 3.5);
        diamondPath.lineTo(center.dx + 3.5, center.dy);
        diamondPath.lineTo(center.dx, center.dy + 3.5);
        diamondPath.lineTo(center.dx - 3.5, center.dy);
        diamondPath.close();
        canvas.drawPath(diamondPath, Paint()..color = accentColor.withAlpha(100));
        break;

      case 'deep_ocean':
        // Sonar depth concentric circle
        final sonarRingPaint = Paint()
          ..color = accentColor.withAlpha(45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7;
        canvas.drawCircle(center, radius * 0.5, sonarRingPaint);
        break;

      case 'synthwave_80s':
        // Neon dual tick accents
        final neonTickPaint = Paint()
          ..color = accentColor.withAlpha(90)
          ..strokeWidth = 1.2;
        canvas.drawLine(Offset(center.dx - radius + 3, center.dy), Offset(center.dx - radius + 7, center.dy), neonTickPaint);
        canvas.drawLine(Offset(center.dx + radius - 7, center.dy), Offset(center.dx + radius - 3, center.dy), neonTickPaint);
        break;

      case 'nordic_frost':
        // Crystalline ice hexagonal star
        final frostPaint = Paint()
          ..color = accentColor.withAlpha(50)
          ..strokeWidth = 0.8;
        for (int i = 0; i < 3; i++) {
          final a = i * (math.pi / 3);
          canvas.drawLine(
            Offset(center.dx - 4 * math.cos(a), center.dy - 4 * math.sin(a)),
            Offset(center.dx + 4 * math.cos(a), center.dy + 4 * math.sin(a)),
            frostPaint,
          );
        }
        break;

      case 'sweetheart_romance':
        // Delicate center heart pip
        final hPath = Path();
        const hr = 2.5;
        hPath.moveTo(center.dx, center.dy + hr * 0.8);
        hPath.cubicTo(center.dx - hr * 1.1, center.dy + hr * 0.1, center.dx - hr * 1.1, center.dy - hr * 0.8, center.dx, center.dy - hr * 0.3);
        hPath.cubicTo(center.dx + hr * 1.1, center.dy - hr * 0.8, center.dx + hr * 1.1, center.dy + hr * 0.1, center.dx, center.dy + hr * 0.8);
        hPath.close();
        canvas.drawPath(hPath, Paint()..color = accentColor.withAlpha(120));
        break;

      case 'bloodmoon_horror':
        // Occult cardinal tick marks
        final runePaint = Paint()
          ..color = accentColor.withAlpha(80)
          ..strokeWidth = 1.0;
        canvas.drawLine(Offset(center.dx, center.dy - radius + 2), Offset(center.dx, center.dy - radius + 6), runePaint);
        canvas.drawLine(Offset(center.dx, center.dy + radius - 6), Offset(center.dx, center.dy + radius - 2), runePaint);
        break;

      case 'platinum_aurora':
      default:
        // Titanium 4-point star center pivot
        final starPaint = Paint()..color = accentColor.withAlpha(90);
        final starPath = Path()
          ..moveTo(center.dx, center.dy - 3)
          ..lineTo(center.dx + 0.8, center.dy - 0.8)
          ..lineTo(center.dx + 3, center.dy)
          ..lineTo(center.dx + 0.8, center.dy + 0.8)
          ..lineTo(center.dx, center.dy + 3)
          ..lineTo(center.dx - 0.8, center.dy + 0.8)
          ..lineTo(center.dx - 3, center.dy)
          ..lineTo(center.dx - 0.8, center.dy - 0.8)
          ..close();
        canvas.drawPath(starPath, starPaint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _RotaryKnobPainter oldDelegate) {
    return oldDelegate.normValue != normValue ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.surfaceColor != surfaceColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.isEnabled != isEnabled ||
        oldDelegate.themeId != themeId;
  }
}
