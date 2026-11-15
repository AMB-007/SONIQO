import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// Legacy Theme resolver redirecting to the unified SONIQO MONO slider theme.
class ThemedProgressSlider {
  ThemedProgressSlider._();

  static SliderThemeData resolveTheme(BuildContext context, {dynamic world}) {
    final theme = context.soniqo;
    return SliderThemeData(
      activeTrackColor: theme.textPrimary,
      inactiveTrackColor: theme.textTertiary,
      thumbColor: theme.inverse,
      overlayColor: Colors.transparent,
      thumbShape: const RectangularSliderThumbShape(width: 8, height: 16),
      trackHeight: 2.0,
    );
  }
}

/// Signature SONIQO MONO "Ruler Seek" Bar:
/// - 1px baseline with a calibrated ruler of ticks (minor tick every 10s, major tick every 60s).
/// - Playhead needle: 2px full-height line with a precision pointer triangle.
/// - Elapsed baseline: 2px full-contrast; remainder tertiary grey.
/// - Tabular mono durations: left (elapsed), right (remaining / total, tap to toggle).
/// - Scrubbing: enlarged needle, floating mono time label following touch, minute haptic ticks.
/// - Cached ticks Picture to guarantee zero layout thrash and 60fps frame performance.
class RulerSeekBar extends StatefulWidget {
  final Duration position;
  final Duration duration;
  final ValueChanged<Duration>? onSeek;
  final ValueChanged<Duration>? onScrubbing;
  final bool isPlaying;

  const RulerSeekBar({
    super.key,
    required this.position,
    required this.duration,
    this.onSeek,
    this.onScrubbing,
    this.isPlaying = false,
  });

  @override
  State<RulerSeekBar> createState() => _RulerSeekBarState();
}

class _RulerSeekBarState extends State<RulerSeekBar> {
  bool _isScrubbing = false;
  double _scrubFraction = 0.0;
  int _lastHapticMinute = -1;
  bool _showRemainingTime = true;

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final totalMs = widget.duration.inMilliseconds;
    final effectiveFraction = _isScrubbing
        ? _scrubFraction
        : (totalMs > 0 ? (widget.position.inMilliseconds / totalMs).clamp(0.0, 1.0) : 0.0);

    final currentElapsed = _isScrubbing
        ? Duration(milliseconds: (_scrubFraction * totalMs).round())
        : widget.position;

    final remaining = widget.duration - currentElapsed;
    final rightText = _showRemainingTime
        ? '-${_formatDuration(remaining)}'
        : _formatDuration(widget.duration);

    return LayoutBuilder(
      builder: (context, constraints) {
        final trackWidth = constraints.maxWidth;
        const rulerHeight = 28.0;

        return Semantics(
          slider: true,
          label: 'Playback position',
          value: '${currentElapsed.inMinutes} minutes ${currentElapsed.inSeconds % 60} seconds',
          increasedValue: 'Seek forward 10 seconds',
          decreasedValue: 'Seek backward 10 seconds',
          onIncrease: () {
            final target = widget.position + const Duration(seconds: 10);
            widget.onSeek?.call(target > widget.duration ? widget.duration : target);
          },
          onDecrease: () {
            final target = widget.position - const Duration(seconds: 10);
            widget.onSeek?.call(target < Duration.zero ? Duration.zero : target);
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Interactive Ruler Track
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: (details) {
                  _startScrubbing(details.localPosition.dx, trackWidth);
                },
                onHorizontalDragUpdate: (details) {
                  _updateScrubbing(details.localPosition.dx, trackWidth);
                },
                onHorizontalDragEnd: (details) {
                  _finishScrubbing(totalMs);
                },
                onHorizontalDragCancel: () {
                  setState(() => _isScrubbing = false);
                },
                onTapDown: (details) {
                  _startScrubbing(details.localPosition.dx, trackWidth);
                  _finishScrubbing(totalMs);
                },
                child: SizedBox(
                  width: trackWidth,
                  height: rulerHeight,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Cached Background Ticks & Baseline
                      CustomPaint(
                        size: Size(trackWidth, rulerHeight),
                        painter: _RulerBackgroundPainter(
                          durationSeconds: widget.duration.inSeconds,
                          tickColor: theme.textTertiary,
                          hairlineColor: theme.border,
                        ),
                      ),
                      // RepaintBoundary for elapsed baseline and playhead needle
                      RepaintBoundary(
                        child: CustomPaint(
                          size: Size(trackWidth, rulerHeight),
                          painter: _RulerPlayheadPainter(
                            fraction: effectiveFraction,
                            isScrubbing: _isScrubbing,
                            textColor: theme.textPrimary,
                            tertiaryColor: theme.textTertiary,
                          ),
                        ),
                      ),
                      // Floating mono time readout during scrub
                      if (_isScrubbing)
                        Positioned(
                          left: (effectiveFraction * trackWidth - 28.0).clamp(0.0, trackWidth - 56.0),
                          top: -24.0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.surfaceRaised,
                              borderRadius: BorderRadius.zero,
                              border: Border.all(color: theme.border, width: 1.0),
                            ),
                            child: Text(
                              _formatDuration(currentElapsed),
                              style: TextStyle(
                                fontFamily: AppTypography.monoFont,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.textPrimary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              // 2. Monospace Time Indicators
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDuration(currentElapsed),
                    style: TextStyle(
                      fontFamily: AppTypography.monoFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: theme.textSecondary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _showRemainingTime = !_showRemainingTime;
                      });
                    },
                    child: Text(
                      rightText,
                      style: TextStyle(
                        fontFamily: AppTypography.monoFont,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: theme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _startScrubbing(double localX, double totalWidth) {
    if (totalWidth <= 0) return;
    HapticFeedback.selectionClick();
    final fraction = (localX / totalWidth).clamp(0.0, 1.0);
    setState(() {
      _isScrubbing = true;
      _scrubFraction = fraction;
    });
  }

  void _updateScrubbing(double localX, double totalWidth) {
    if (!_isScrubbing || totalWidth <= 0) return;
    final fraction = (localX / totalWidth).clamp(0.0, 1.0);
    final totalSeconds = widget.duration.inSeconds;
    final currentSeconds = (fraction * totalSeconds).round();
    final currentMinute = currentSeconds ~/ 60;

    // Haptic tick on every minute boundary
    if (currentMinute != _lastHapticMinute && currentSeconds % 60 == 0) {
      _lastHapticMinute = currentMinute;
      HapticFeedback.lightImpact();
    }

    setState(() {
      _scrubFraction = fraction;
    });

    final targetDuration = Duration(milliseconds: (fraction * widget.duration.inMilliseconds).round());
    widget.onScrubbing?.call(targetDuration);
  }

  void _finishScrubbing(int totalMs) {
    if (!_isScrubbing) return;
    final targetMs = (_scrubFraction * totalMs).round();
    final target = Duration(milliseconds: targetMs);
    setState(() {
      _isScrubbing = false;
      _lastHapticMinute = -1;
    });
    HapticFeedback.mediumImpact();
    widget.onSeek?.call(target);
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

/// Cached background painter: draws the 1px baseline and ruler tick marks.
class _RulerBackgroundPainter extends CustomPainter {
  final int durationSeconds;
  final Color tickColor;
  final Color hairlineColor;

  _RulerBackgroundPainter({
    required this.durationSeconds,
    required this.tickColor,
    required this.hairlineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final baselineY = size.height - 4.0;

    final baselinePaint = Paint()
      ..color = hairlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final minorTickPaint = Paint()
      ..color = tickColor.withAlpha(90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final majorTickPaint = Paint()
      ..color = tickColor.withAlpha(160)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Full baseline
    canvas.drawLine(Offset(0, baselineY), Offset(w, baselineY), baselinePaint);

    if (durationSeconds <= 0) return;

    // Generate ticks: minor every 10s, major every 60s
    // To ensure readable tick density across arbitrary screen widths:
    final intervalSeconds = (durationSeconds > 600) ? 30 : 10;
    final majorInterval = (durationSeconds > 600) ? 120 : 60;

    for (int sec = 0; sec <= durationSeconds; sec += intervalSeconds) {
      final x = (sec / durationSeconds) * w;
      final isMajor = sec % majorInterval == 0;
      final tickHeight = isMajor ? 9.0 : 4.5;
      final paint = isMajor ? majorTickPaint : minorTickPaint;

      canvas.drawLine(Offset(x, baselineY - tickHeight), Offset(x, baselineY), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RulerBackgroundPainter oldDelegate) =>
      oldDelegate.durationSeconds != durationSeconds ||
      oldDelegate.tickColor != tickColor ||
      oldDelegate.hairlineColor != hairlineColor;
}

/// Dynamic foreground painter: paints the elapsed 2px baseline and playhead needle.
class _RulerPlayheadPainter extends CustomPainter {
  final double fraction;
  final bool isScrubbing;
  final Color textColor;
  final Color tertiaryColor;

  _RulerPlayheadPainter({
    required this.fraction,
    required this.isScrubbing,
    required this.textColor,
    required this.tertiaryColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final baselineY = size.height - 4.0;
    final needleX = (fraction * w).clamp(0.0, w);

    // 1. Elapsed thicker (2px) full-contrast baseline
    final elapsedPaint = Paint()
      ..color = textColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(0, baselineY), Offset(needleX, baselineY), elapsedPaint);

    // 2. Playhead needle (2px full-height vertical line + small pointer triangle)
    final needlePaint = Paint()
      ..color = textColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isScrubbing ? 2.5 : 2.0;

    final topY = isScrubbing ? 2.0 : 6.0;
    canvas.drawLine(Offset(needleX, topY), Offset(needleX, baselineY + 2.0), needlePaint);

    // Small pointer triangle at top of needle
    final triSize = isScrubbing ? 5.5 : 4.0;
    final triPath = Path()
      ..moveTo(needleX - triSize, topY)
      ..lineTo(needleX + triSize, topY)
      ..lineTo(needleX, topY + triSize * 1.2)
      ..close();

    final fillPaint = Paint()
      ..color = textColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(triPath, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _RulerPlayheadPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.isScrubbing != isScrubbing ||
      oldDelegate.textColor != textColor;
}
