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
        ? '[ -${_formatDurationRaw(remaining)} ]'
        : '[ ${_formatDurationRaw(widget.duration)} ]';
    final leftText = '[ ${_formatDurationRaw(currentElapsed)} ]';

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
                              '⌜ ${_formatDurationRaw(currentElapsed)} ⌟',
                              style: TextStyle(
                                fontFamily: AppTypography.monoFont,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.textPrimary,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              // 2. Gothic Monospace Time Indicators
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    leftText,
                    style: TextStyle(
                      fontFamily: AppTypography.monoFont,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: theme.textSecondary,
                      letterSpacing: 1.2,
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
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: theme.textSecondary,
                        letterSpacing: 1.2,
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

  String _formatDurationRaw(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

/// Cached background painter: draws the spectral bone spine and jagged frequency thorns.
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
      ..color = tickColor.withAlpha(100)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final majorTickPaint = Paint()
      ..color = tickColor.withAlpha(200)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Full baseline
    canvas.drawLine(Offset(0, baselineY), Offset(w, baselineY), baselinePaint);

    // Terminal diamond stops at edges
    final stopDiamond = Path()
      ..moveTo(0, baselineY - 2.5)
      ..lineTo(2.5, baselineY)
      ..lineTo(0, baselineY + 2.5)
      ..lineTo(-2.5, baselineY)
      ..close();
    canvas.drawPath(stopDiamond, baselinePaint);

    final endDiamond = Path()
      ..moveTo(w, baselineY - 2.5)
      ..lineTo(w + 2.5, baselineY)
      ..lineTo(w, baselineY + 2.5)
      ..lineTo(w - 2.5, baselineY)
      ..close();
    canvas.drawPath(endDiamond, baselinePaint);

    if (durationSeconds <= 0) return;

    final intervalSeconds = (durationSeconds > 600) ? 30 : 10;
    final majorInterval = (durationSeconds > 600) ? 120 : 60;

    for (int sec = 0; sec <= durationSeconds; sec += intervalSeconds) {
      final x = (sec / durationSeconds) * w;
      final isMajor = sec % majorInterval == 0;

      if (isMajor) {
        // Occult bone cross
        canvas.drawLine(Offset(x, baselineY - 11.0), Offset(x, baselineY + 3.0), majorTickPaint);
        canvas.drawLine(Offset(x - 2.5, baselineY - 7.0), Offset(x + 2.5, baselineY - 7.0), majorTickPaint);
      } else {
        // Jagged spectral frequency thorn
        final harmonic = ((sec * 7 + 13) % 4);
        final thornH = 4.0 + harmonic * 1.5;
        canvas.drawLine(Offset(x, baselineY - thornH), Offset(x, baselineY), minorTickPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RulerBackgroundPainter oldDelegate) =>
      oldDelegate.durationSeconds != durationSeconds ||
      oldDelegate.tickColor != tickColor ||
      oldDelegate.hairlineColor != hairlineColor;
}

/// Dynamic foreground painter: paints the elapsed spine and razor ritual dagger needle.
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

    // 1. Elapsed thicker (2px) full-contrast bone spine
    final elapsedPaint = Paint()
      ..color = textColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(0, baselineY), Offset(needleX, baselineY), elapsedPaint);

    // 2. Playhead razor needle: vertical line piercing through baseline
    final needlePaint = Paint()
      ..color = textColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isScrubbing ? 2.5 : 1.8;

    final topY = isScrubbing ? 1.0 : 4.0;
    canvas.drawLine(Offset(needleX, topY), Offset(needleX, baselineY + 3.5), needlePaint);

    // 3. Razor occult dagger blade head at the top
    final dW = isScrubbing ? 5.5 : 4.0;
    final daggerPath = Path()
      ..moveTo(needleX, topY - 2.0)
      ..lineTo(needleX + dW, topY + 3.0)
      ..lineTo(needleX + 1.0, topY + 7.5)
      ..lineTo(needleX, topY + 10.0)
      ..lineTo(needleX - 1.0, topY + 7.5)
      ..lineTo(needleX - dW, topY + 3.0)
      ..close();

    final fillPaint = Paint()
      ..color = textColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(daggerPath, fillPaint);

    // 4. Barbed needle barb extending below baseline
    final bottomBarb = Path()
      ..moveTo(needleX - 2.0, baselineY + 1.0)
      ..lineTo(needleX + 2.0, baselineY + 1.0)
      ..lineTo(needleX, baselineY + 5.0)
      ..close();
    canvas.drawPath(bottomBarb, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _RulerPlayheadPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.isScrubbing != isScrubbing ||
      oldDelegate.textColor != textColor;
}
