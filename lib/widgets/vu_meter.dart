import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Analog stereo VU needle meter pair (Left & Right channels) with physical ballistics.
class DualVuMeter extends StatefulWidget {
  final bool isPlaying;
  final bool reduceEffects;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;

  const DualVuMeter({
    super.key,
    required this.isPlaying,
    required this.reduceEffects,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
  });

  @override
  State<DualVuMeter> createState() => _DualVuMeterState();
}

class _DualVuMeterState extends State<DualVuMeter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ballisticsController;
  double _leftNeedleVal = 0.0; // 0.0 (-20 dB) to 1.0 (+3 dB)
  double _rightNeedleVal = 0.0;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _ballisticsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 50),
    )..addListener(_updateNeedles);

    if (widget.isPlaying && !widget.reduceEffects) {
      _ballisticsController.repeat();
    }
  }

  void _updateNeedles() {
    if (!widget.isPlaying || widget.reduceEffects) {
      if (_leftNeedleVal > 0.0 || _rightNeedleVal > 0.0) {
        setState(() {
          _leftNeedleVal = (_leftNeedleVal - 0.08).clamp(0.0, 1.0);
          _rightNeedleVal = (_rightNeedleVal - 0.08).clamp(0.0, 1.0);
        });
      }
      return;
    }

    // Realistic audio dynamics simulation: fast attack, exponential release
    final targetL = 0.35 + (_random.nextDouble() * 0.45);
    final targetR = 0.32 + (_random.nextDouble() * 0.48);

    setState(() {
      _leftNeedleVal = targetL > _leftNeedleVal
          ? (_leftNeedleVal + (targetL - _leftNeedleVal) * 0.45)
          : (_leftNeedleVal - 0.04);
      _rightNeedleVal = targetR > _rightNeedleVal
          ? (_rightNeedleVal + (targetR - _rightNeedleVal) * 0.45)
          : (_rightNeedleVal - 0.04);

      _leftNeedleVal = _leftNeedleVal.clamp(0.0, 1.0);
      _rightNeedleVal = _rightNeedleVal.clamp(0.0, 1.0);
    });
  }

  @override
  void didUpdateWidget(covariant DualVuMeter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !widget.reduceEffects) {
      if (!_ballisticsController.isAnimating) {
        _ballisticsController.repeat();
      }
    } else {
      if (_ballisticsController.isAnimating) {
        _ballisticsController.stop();
      }
      setState(() {
        _leftNeedleVal = 0.0;
        _rightNeedleVal = 0.0;
      });
    }
  }

  @override
  void dispose() {
    _ballisticsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: widget.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.borderColor, width: 0.8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'STEREO LEVEL (VU)',
                style: TextStyle(
                  color: AppColors.textDisabled,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              Row(
                children: [
                  _buildChannelBadge('L', _leftNeedleVal),
                  const SizedBox(width: 8),
                  _buildChannelBadge('R', _rightNeedleVal),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: CustomPaint(
                    painter: _SingleVuMeterPainter(
                      needleValue: _leftNeedleVal,
                      accentColor: widget.accentColor,
                      borderColor: widget.borderColor,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: CustomPaint(
                    painter: _SingleVuMeterPainter(
                      needleValue: _rightNeedleVal,
                      accentColor: widget.accentColor,
                      borderColor: widget.borderColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChannelBadge(String channel, double val) {
    final isPeak = val > 0.82;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: isPeak ? AppColors.error.withValues(alpha: 0.20) : AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isPeak ? AppColors.error : widget.borderColor,
          width: 0.7,
        ),
      ),
      child: Text(
        channel,
        style: TextStyle(
          color: isPeak ? AppColors.error : AppColors.textSecondary,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _SingleVuMeterPainter extends CustomPainter {
  final double needleValue; // 0.0 (-20 dB) to 1.0 (+3 dB)
  final Color accentColor;
  final Color borderColor;

  _SingleVuMeterPainter({
    required this.needleValue,
    required this.accentColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pivot = Offset(size.width / 2, size.height + 14);
    final arcRadius = size.height * 1.05;

    // Dial background face
    final dialRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      dialRect,
      Paint()..color = AppColors.pureBlack.withValues(alpha: 0.25),
    );

    // Scale Arc (from 145 deg to 215 deg inverted)
    const minAngle = -42.0 * (math.pi / 180.0);
    const maxAngle = 42.0 * (math.pi / 180.0);
    final arcCenter = pivot;

    // Normal zone arc (up to 0 dB, ~80% of scale)
    final normalSweep = (maxAngle - minAngle) * 0.80;
    final normalArcRect = Rect.fromCircle(center: arcCenter, radius: arcRadius);
    final normalArcPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawArc(normalArcRect, -math.pi / 2 + minAngle, normalSweep, false, normalArcPaint);

    // Red peak zone arc (+0 to +3 dB, last 20%)
    final peakSweep = (maxAngle - minAngle) * 0.20;
    final peakArcPaint = Paint()
      ..color = AppColors.error.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawArc(
      normalArcRect,
      -math.pi / 2 + minAngle + normalSweep,
      peakSweep,
      false,
      peakArcPaint,
    );

    // Tick marks and numerical scale
    final ticks = [
      ('-20', 0.0),
      ('-10', 0.25),
      ('-5', 0.52),
      ('-1', 0.72),
      ('0', 0.80),
      ('+3', 1.0),
    ];

    for (final tick in ticks) {
      final angle = -math.pi / 2 + minAngle + ((maxAngle - minAngle) * tick.$2);
      final tickStart = Offset(
        arcCenter.dx + (arcRadius - 3) * math.cos(angle),
        arcCenter.dy + (arcRadius - 3) * math.sin(angle),
      );
      final tickEnd = Offset(
        arcCenter.dx + (arcRadius + 3) * math.cos(angle),
        arcCenter.dy + (arcRadius + 3) * math.sin(angle),
      );

      final isPeakTick = tick.$2 >= 0.80;
      canvas.drawLine(
        tickStart,
        tickEnd,
        Paint()
          ..color = isPeakTick ? AppColors.error : AppColors.textDisabled
          ..strokeWidth = isPeakTick ? 1.5 : 1.0,
      );
    }

    // Needle
    final needleAngle = -math.pi / 2 + minAngle + ((maxAngle - minAngle) * needleValue);
    final needleTip = Offset(
      pivot.dx + (arcRadius + 1) * math.cos(needleAngle),
      pivot.dy + (arcRadius + 1) * math.sin(needleAngle),
    );

    final needlePaint = Paint()
      ..color = needleValue > 0.80 ? AppColors.error : accentColor
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(pivot, needleTip, needlePaint);

    // Needle pivot cap
    canvas.drawCircle(
      pivot,
      5.0,
      Paint()..color = AppColors.surfaceRaised,
    );
    canvas.drawCircle(
      pivot,
      5.0,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _SingleVuMeterPainter oldDelegate) {
    return oldDelegate.needleValue != needleValue ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.borderColor != borderColor;
  }
}
