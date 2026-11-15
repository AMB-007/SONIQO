import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/theme_manager.dart';

/// Luxury Hi-Fi rotary knob with tactile haptic detents, continuous angular dragging,
/// and bespoke procedural hardware personalities across SONIQO's 10 Themed Worlds.
class RotaryKnob extends StatefulWidget {
  final String label;
  final double value;
  final double min;
  final double max;
  final double defaultValue;
  final double step;
  final String displayValue;
  final ValueChanged<double> onChanged;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final bool isEnabled;
  final double size;
  final String? themeId;
  final bool showFineTune;

  const RotaryKnob({
    super.key,
    required this.label,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    this.defaultValue = 0.0,
    this.step = 0.05,
    required this.displayValue,
    required this.onChanged,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    this.isEnabled = true,
    this.size = 96.0,
    this.themeId,
    this.showFineTune = true,
  });

  @override
  State<RotaryKnob> createState() => _RotaryKnobState();
}

class _RotaryKnobState extends State<RotaryKnob> {
  double _lastHapticValue = 0.0;
  double? _lastTouchAngle;

  void _handlePanStart(Offset localPos, double knobSize) {
    if (!widget.isEnabled) return;
    final center = Offset(knobSize / 2, knobSize / 2);
    _lastTouchAngle = math.atan2(localPos.dy - center.dy, localPos.dx - center.dx);
  }

  void _handlePanUpdate(Offset localPos, double knobSize) {
    if (!widget.isEnabled || _lastTouchAngle == null) return;
    final center = Offset(knobSize / 2, knobSize / 2);
    final currentAngle = math.atan2(localPos.dy - center.dy, localPos.dx - center.dx);
    var angleDelta = currentAngle - _lastTouchAngle!;

    // Normalize wrap around [-pi, pi]
    while (angleDelta > math.pi) {
      angleDelta -= 2 * math.pi;
    }
    while (angleDelta < -math.pi) {
      angleDelta += 2 * math.pi;
    }

    _lastTouchAngle = currentAngle;

    const usableSweep = 270.0 * (math.pi / 180.0);
    final range = widget.max - widget.min;
    final valueDelta = (angleDelta / usableSweep) * range;

    final newValue = (widget.value + valueDelta).clamp(widget.min, widget.max);
    if ((newValue - widget.value).abs() > 0.001) {
      final mid = (widget.min + widget.max) / 2;
      if ((widget.value - mid).abs() > 0.05 && (newValue - mid).abs() <= 0.05) {
        HapticFeedback.selectionClick();
      } else if ((newValue - _lastHapticValue).abs() > (range * 0.08)) {
        _lastHapticValue = newValue;
        HapticFeedback.lightImpact();
      }
      widget.onChanged(newValue);
    }
  }

  void _handlePanEnd() {
    _lastTouchAngle = null;
  }

  void _handleDoubleTap() {
    if (!widget.isEnabled) return;
    HapticFeedback.mediumImpact();
    widget.onChanged(widget.defaultValue);
  }

  void _fineTune(double delta) {
    if (!widget.isEnabled) return;
    HapticFeedback.selectionClick();
    final next = (widget.value + delta).clamp(widget.min, widget.max);
    widget.onChanged(next);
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
          onDoubleTap: _handleDoubleTap,
          onPanStart: (details) => _handlePanStart(details.localPosition, knobDiameter),
          onPanUpdate: (details) => _handlePanUpdate(details.localPosition, knobDiameter),
          onPanEnd: (_) => _handlePanEnd(),
          onPanCancel: () => _handlePanEnd(),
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
                displayValue: widget.displayValue,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          widget.label,
          style: TextStyle(
            color: widget.isEnabled ? AppColors.textPrimary : AppColors.textDisabled,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (widget.showFineTune) ...[
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: widget.isEnabled ? () => _fineTune(-widget.step) : null,
                  borderRadius: BorderRadius.zero,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: widget.surfaceColor,
                      borderRadius: BorderRadius.zero,
                      border: Border.all(color: widget.borderColor.withValues(alpha: 0.5), width: 0.8),
                    ),
                    child: Icon(
                      Icons.remove_rounded,
                      size: 13,
                      color: widget.isEnabled ? widget.accentColor : AppColors.textDisabled,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: widget.isEnabled ? _handleDoubleTap : null,
                  borderRadius: BorderRadius.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      widget.displayValue,
                      style: TextStyle(
                        fontFamily: AppTypography.monoFont,
                        color: widget.isEnabled ? widget.accentColor : AppColors.textDisabled,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: widget.isEnabled ? () => _fineTune(widget.step) : null,
                  borderRadius: BorderRadius.zero,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: widget.surfaceColor,
                      borderRadius: BorderRadius.zero,
                      border: Border.all(color: widget.borderColor.withValues(alpha: 0.5), width: 0.8),
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      size: 13,
                      color: widget.isEnabled ? widget.accentColor : AppColors.textDisabled,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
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
  final String displayValue;

  _RotaryKnobPainter({
    required this.normValue,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    required this.isEnabled,
    required this.themeId,
    required this.displayValue,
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

    // 5. Center Value Readout
    final valPainter = TextPainter(
      text: TextSpan(
        text: displayValue,
        style: TextStyle(
          color: isEnabled ? accentColor : AppColors.textDisabled,
          fontSize: size.width >= 90 ? 12.0 : 10.5,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    valPainter.paint(
      canvas,
      Offset(center.dx - valPainter.width / 2, center.dy - valPainter.height / 2),
    );
  }

  void _paintThemedDialTexture(Canvas canvas, Offset center, double radius, double startAngle, double sweepAngle) {
    // Precision machined calibration ticks around dial perimeter
    final tickPaint = Paint()
      ..color = borderColor.withAlpha(90)
      ..strokeWidth = 1.0;
    for (int i = 0; i <= 8; i++) {
      final a = startAngle + (sweepAngle * (i / 8));
      final inner = radius - 5;
      final outer = radius - 1;
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(a), center.dy + inner * math.sin(a)),
        Offset(center.dx + outer * math.cos(a), center.dy + outer * math.sin(a)),
        tickPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RotaryKnobPainter oldDelegate) {
    return oldDelegate.normValue != normValue ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.surfaceColor != surfaceColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.isEnabled != isEnabled ||
        oldDelegate.themeId != themeId ||
        oldDelegate.displayValue != displayValue;
  }
}
