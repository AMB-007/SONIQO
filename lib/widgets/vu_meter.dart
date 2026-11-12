import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';

/// Analog & digital stereo VU level meters with physical ballistics and 10 bespoke
/// hardware theme personalities.
class DualVuMeter extends StatefulWidget {
  final bool isPlaying;
  final bool reduceEffects;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final String? themeId;

  const DualVuMeter({
    super.key,
    required this.isPlaying,
    required this.reduceEffects,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    this.themeId,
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
    final effectiveTheme = widget.themeId ?? ThemeManager.instance.activeWorld.id;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: widget.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.borderColor.withValues(alpha: 0.6), width: 0.8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'STEREO LEVEL (VU)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textDisabled,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildChannelBadge('L', _leftNeedleVal),
                  const SizedBox(width: 8),
                  _buildChannelBadge('R', _rightNeedleVal),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildThemedMeterBody(effectiveTheme),
        ],
      ),
    );
  }

  Widget _buildThemedMeterBody(String theme) {
    if (theme == 'synthwave_80s') {
      // LED ladder meters
      return Row(
        children: [
          Expanded(child: _buildLedBar(_leftNeedleVal)),
          const SizedBox(width: 14),
          Expanded(child: _buildLedBar(_rightNeedleVal)),
        ],
      );
    } else if (theme == 'matrix_hacker') {
      // Digital terminal character bars
      return Row(
        children: [
          Expanded(child: _buildTerminalBar('L', _leftNeedleVal)),
          const SizedBox(width: 12),
          Expanded(child: _buildTerminalBar('R', _rightNeedleVal)),
        ],
      );
    } else if (theme == 'sweetheart_romance') {
      // Pulse amplitude meters
      return Row(
        children: [
          Expanded(child: _buildPulseBar(_leftNeedleVal)),
          const SizedBox(width: 14),
          Expanded(child: _buildPulseBar(_rightNeedleVal)),
        ],
      );
    } else if (theme == 'platinum_aurora') {
      // Thin-line liquid mercury precision bar meters
      return Row(
        children: [
          Expanded(child: _buildMercuryBar(_leftNeedleVal)),
          const SizedBox(width: 14),
          Expanded(child: _buildMercuryBar(_rightNeedleVal)),
        ],
      );
    }

    // Default analog needle meters (Obsidian Gold, Midnight Jazz, Lo-Fi, Bloodmoon, Nordic, Ocean)
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 52,
            child: CustomPaint(
              painter: _SingleVuMeterPainter(
                needleValue: _leftNeedleVal,
                accentColor: widget.accentColor,
                borderColor: widget.borderColor,
                themeId: theme,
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
                themeId: theme,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLedBar(double value) {
    const totalSegments = 14;
    final litSegments = (value * totalSegments).round();

    return Row(
      children: List.generate(totalSegments, (i) {
        final isLit = i < litSegments;
        Color segColor;
        if (i < 9) {
          segColor = AppColors.success; // green
        } else if (i < 12) {
          segColor = AppColors.warning; // yellow
        } else {
          segColor = AppColors.error; // red peak
        }

        return Expanded(
          child: Container(
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: isLit ? segColor : segColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(1.5),
              boxShadow: isLit
                  ? [BoxShadow(color: segColor.withValues(alpha: 0.5), blurRadius: 4)]
                  : null,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildTerminalBar(String channel, double value) {
    final pct = (value * 100).toInt().clamp(0, 100);
    const chars = 12;
    final filled = (value * chars).round();
    final barText = '${'█' * filled}${'░' * (chars - filled)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.pureBlack,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: widget.accentColor.withValues(alpha: 0.5), width: 0.8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$channel:$barText',
            style: TextStyle(
              color: widget.accentColor,
              fontFamily: 'monospace',
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            '$pct%',
            style: TextStyle(
              color: widget.accentColor,
              fontFamily: 'monospace',
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPulseBar(double value) {
    return Container(
      height: 14,
      decoration: BoxDecoration(
        color: widget.accentColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: value.clamp(0.05, 1.0),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                widget.accentColor.withValues(alpha: 0.5),
                widget.accentColor,
              ],
            ),
            borderRadius: BorderRadius.circular(7),
          ),
        ),
      ),
    );
  }

  Widget _buildMercuryBar(double value) {
    return Container(
      height: 10,
      decoration: BoxDecoration(
        color: AppColors.pureBlack.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(color: widget.borderColor.withValues(alpha: 0.5), width: 0.6),
      ),
      child: FractionallySizedBox(
        alignment: Alignment.centerLeft,
        widthFactor: value.clamp(0.02, 1.0),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                widget.accentColor.withValues(alpha: 0.6),
                AppColors.pureWhite,
              ],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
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
  final String themeId;

  _SingleVuMeterPainter({
    required this.needleValue,
    required this.accentColor,
    required this.borderColor,
    this.themeId = 'obsidian_gold',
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

    // Tick marks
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
        oldDelegate.borderColor != borderColor ||
        oldDelegate.themeId != themeId;
  }
}

/// 16-Band Real-Time Spectrum Analyzer View
class ThemedSpectrumMeter extends StatefulWidget {
  final bool isPlaying;
  final bool reduceEffects;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final String? themeId;

  const ThemedSpectrumMeter({
    super.key,
    required this.isPlaying,
    required this.reduceEffects,
    required this.accentColor,
    required this.surfaceColor,
    required this.borderColor,
    this.themeId,
  });

  @override
  State<ThemedSpectrumMeter> createState() => _ThemedSpectrumMeterState();
}

class _ThemedSpectrumMeterState extends State<ThemedSpectrumMeter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  final math.Random _random = math.Random();
  final List<double> _bandMagnitudes = List.filled(16, 0.0);
  final List<double> _peakHolds = List.filled(16, 0.0);

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 33), // ~30 Hz
    )..addListener(_tick);

    if (widget.isPlaying && !widget.reduceEffects) {
      _anim.repeat();
    }
  }

  void _tick() {
    if (!widget.isPlaying || widget.reduceEffects) {
      bool anyNonZero = false;
      for (int i = 0; i < 16; i++) {
        if (_bandMagnitudes[i] > 0.0) {
          _bandMagnitudes[i] = (_bandMagnitudes[i] - 0.06).clamp(0.0, 1.0);
          anyNonZero = true;
        }
        if (_peakHolds[i] > 0.0) {
          _peakHolds[i] = (_peakHolds[i] - 0.03).clamp(0.0, 1.0);
          anyNonZero = true;
        }
      }
      if (anyNonZero) setState(() {});
      return;
    }

    setState(() {
      for (int i = 0; i < 16; i++) {
        // Natural spectral roll-off: bass heavier, highs more kinetic
        final rollOff = 1.0 - (i / 22.0);
        final noise = _random.nextDouble();
        final target = (noise * 0.75 * rollOff).clamp(0.05, 1.0);

        _bandMagnitudes[i] = target > _bandMagnitudes[i]
            ? (_bandMagnitudes[i] + (target - _bandMagnitudes[i]) * 0.55)
            : (_bandMagnitudes[i] - 0.08).clamp(0.0, 1.0);

        if (_bandMagnitudes[i] > _peakHolds[i]) {
          _peakHolds[i] = _bandMagnitudes[i];
        } else {
          _peakHolds[i] = (_peakHolds[i] - 0.02).clamp(0.0, 1.0);
        }
      }
    });
  }

  @override
  void didUpdateWidget(covariant ThemedSpectrumMeter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !widget.reduceEffects) {
      if (!_anim.isAnimating) _anim.repeat();
    } else {
      if (_anim.isAnimating) _anim.stop();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 96,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: widget.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.borderColor.withValues(alpha: 0.6), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'REALTIME SPECTRUM (31Hz - 16kHz)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textDisabled,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.isPlaying ? '30 FPS' : 'PAUSED',
                style: TextStyle(
                  color: widget.isPlaying ? widget.accentColor : AppColors.textDisabled,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(16, (i) {
                final mag = _bandMagnitudes[i];
                final peak = _peakHolds[i];

                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 1.2),
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        // Magnitude bar
                        FractionallySizedBox(
                          heightFactor: mag.clamp(0.04, 1.0),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  widget.accentColor.withValues(alpha: 0.45),
                                  widget.accentColor,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(1.5),
                            ),
                          ),
                        ),
                        // Peak hold pip
                        Positioned(
                          bottom: (peak * 50).clamp(0.0, 50.0),
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 1.5,
                            decoration: BoxDecoration(
                              color: AppColors.pureWhite.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(0.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
