import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/equalizer_service.dart';
import '../theme/app_theme.dart';

/// Interactive draggable equalizer in SONIQO MONO:
/// Features bespoke vertical frequency tuning bars with dynamic in-bar animated
/// spectral energy/harmonics, a 2px high-contrast response curve connecting all bands,
/// hairline dB detents, and precision SQUARE handles.
class InteractiveEqCurveView extends StatefulWidget {
  final List<EqBand> bands;
  final bool isEnabled;
  final Color accentColor;
  final Color surfaceColor;
  final Color borderColor;
  final bool isPlaying;
  final bool reduceEffects;
  final String themeId;
  final bool isLocked;
  final double height;
  final String? activePresetName;
  final VoidCallback? onPresetChipTap;
  final VoidCallback? onResetAll;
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
    this.themeId = 'mono',
    this.isLocked = false,
    this.height = 220.0,
    this.activePresetName,
    this.onPresetChipTap,
    this.onResetAll,
    this.onBandChanged,
  });

  @override
  State<InteractiveEqCurveView> createState() => _InteractiveEqCurveViewState();
}

class _InteractiveEqCurveViewState extends State<InteractiveEqCurveView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  int? _activeDraggedBandIndex;
  Offset? _initialPointerDownPos;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (!widget.reduceEffects) {
      _animController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant InteractiveEqCurveView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceEffects != oldWidget.reduceEffects ||
        widget.isPlaying != oldWidget.isPlaying) {
      if (widget.reduceEffects) {
        _animController.stop();
      } else if (!_animController.isAnimating) {
        _animController.repeat();
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  double _gainToY(double gainDb, Size size) {
    final clamped = gainDb.clamp(-15.0, 15.0);
    final norm = (15.0 - clamped) / 30.0;
    return 28.0 + (norm * (size.height - 64.0));
  }

  void _handlePanStart(Offset localPos, Size size) {
    if (!widget.isEnabled || widget.bands.isEmpty || widget.isLocked) return;

    final count = widget.bands.length;
    final stepX = size.width / (count + 1);
    final touchOrigin = _initialPointerDownPos ?? localPos;

    int? closestIndex;
    double minDistance = double.infinity;

    for (int i = 0; i < count; i++) {
      final handleX = stepX * (i + 1);
      final handleY = _gainToY(widget.bands[i].gainDb, size);
      final dist = (Offset(handleX, handleY) - touchOrigin).distance;

      // Allow dragging anywhere in column or near handle
      final colDistX = (handleX - touchOrigin.dx).abs();
      if ((dist < 32.0 || colDistX < stepX * 0.5) && dist < minDistance) {
        minDistance = dist;
        closestIndex = i;
      }
    }

    if (closestIndex != null) {
      HapticFeedback.selectionClick();
      setState(() {
        _activeDraggedBandIndex = closestIndex;
      });
      _applyGainFromY(closestIndex, localPos.dy, size);
    }
  }

  void _handlePanUpdate(Offset localPos, Size size) {
    if (_activeDraggedBandIndex == null || !widget.isEnabled || widget.isLocked) return;
    _applyGainFromY(_activeDraggedBandIndex!, localPos.dy, size);
  }

  void _applyGainFromY(int bandIndex, double y, Size size) {
    final minY = 28.0;
    final maxY = size.height - 36.0;
    final clampedY = y.clamp(minY, maxY);
    final norm = (clampedY - minY) / (maxY - minY);
    final gainDb = (15.0 - (norm * 30.0)).clamp(-15.0, 15.0);
    final roundedGain = (gainDb * 2).round() / 2.0;

    widget.onBandChanged?.call((index: bandIndex, gainDb: roundedGain));
  }

  void _handlePanEnd() {
    if (_activeDraggedBandIndex != null) {
      HapticFeedback.lightImpact();
      setState(() {
        _activeDraggedBandIndex = null;
        _initialPointerDownPos = null;
      });
    }
  }

  void _handleDoubleTapDown(TapDownDetails details, Size size) {
    if (!widget.isEnabled || widget.isLocked) return;
    final count = widget.bands.length;
    final stepX = size.width / (count + 1);

    for (int i = 0; i < count; i++) {
      final handleX = stepX * (i + 1);
      final colDistX = (handleX - details.localPosition.dx).abs();

      if (colDistX < stepX * 0.5) {
        HapticFeedback.mediumImpact();
        widget.onBandChanged?.call((index: i, gainDb: 0.0));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, widget.height);

        return Listener(
          onPointerDown: (event) {
            _initialPointerDownPos = event.localPosition;
          },
          child: GestureDetector(
            onPanStart: (details) => _handlePanStart(details.localPosition, size),
            onPanUpdate: (details) => _handlePanUpdate(details.localPosition, size),
            onPanEnd: (_) => _handlePanEnd(),
            onPanCancel: () => _handlePanEnd(),
            onDoubleTapDown: (details) => _handleDoubleTapDown(details, size),
            onLongPress: widget.isLocked
                ? null
                : () {
                    HapticFeedback.heavyImpact();
                    widget.onResetAll?.call();
                  },
            child: Container(
              height: size.height,
              width: size.width,
              decoration: BoxDecoration(
                color: theme.surface,
                borderRadius: BorderRadius.zero,
                border: Border.all(color: theme.border, width: 1.0),
              ),
              child: Stack(
                children: [
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _animController,
                      builder: (context, _) {
                        return CustomPaint(
                          size: size,
                          painter: _MonoEqCanvasPainter(
                            bands: widget.bands,
                            isEnabled: widget.isEnabled,
                            isDark: theme.isDark,
                            textColor: theme.textPrimary,
                            secondaryTextColor: theme.textSecondary,
                            tertiaryTextColor: theme.textTertiary,
                            borderColor: theme.border,
                            surfaceColor: theme.surfaceRaised,
                            activeDraggedBandIndex: _activeDraggedBandIndex,
                            animProgress: _animController.value,
                            isPlaying: widget.isPlaying,
                            reduceEffects: widget.reduceEffects,
                          ),
                        );
                      },
                    ),
                  ),
                  if (widget.activePresetName != null && widget.activePresetName!.isNotEmpty)
                    Positioned(
                      top: 8,
                      left: 10,
                      child: GestureDetector(
                        onTap: widget.onPresetChipTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: theme.surfaceRaised,
                            borderRadius: BorderRadius.zero,
                            border: Border.all(color: theme.border, width: 1.0),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.activePresetName!.toUpperCase(),
                                style: TextStyle(
                                  fontFamily: AppTypography.monoFont,
                                  color: theme.textPrimary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.arrow_drop_down, size: 14, color: theme.textSecondary),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (widget.isLocked)
                    Positioned(
                      top: 8,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: theme.surfaceRaised,
                          borderRadius: BorderRadius.zero,
                          border: Border.all(color: theme.border, width: 1.0),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.lock_outline, size: 11, color: theme.textPrimary),
                            const SizedBox(width: 4),
                            Text(
                              'LOCKED',
                              style: TextStyle(
                                fontFamily: AppTypography.monoFont,
                                color: theme.textPrimary,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Instrument panel painter: vertical tuning faders with in-bar animated spectral energy,
/// hairline reference detents, 2px high-contrast response curve, and square handles.
class _MonoEqCanvasPainter extends CustomPainter {
  final List<EqBand> bands;
  final bool isEnabled;
  final bool isDark;
  final Color textColor;
  final Color secondaryTextColor;
  final Color tertiaryTextColor;
  final Color borderColor;
  final Color surfaceColor;
  final int? activeDraggedBandIndex;
  final double animProgress;
  final bool isPlaying;
  final bool reduceEffects;

  _MonoEqCanvasPainter({
    required this.bands,
    required this.isEnabled,
    required this.isDark,
    required this.textColor,
    required this.secondaryTextColor,
    required this.tertiaryTextColor,
    required this.borderColor,
    required this.surfaceColor,
    required this.activeDraggedBandIndex,
    required this.animProgress,
    required this.isPlaying,
    required this.reduceEffects,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final gridPaint = Paint()
      ..color = borderColor.withAlpha(isDark ? 80 : 60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final zeroDbPaint = Paint()
      ..color = secondaryTextColor.withAlpha(120)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final topY = 28.0;
    final bottomY = h - 36.0;
    final zeroY = (topY + bottomY) / 2.0;

    // Draw dB reference lines (+12, +6, 0, -6, -12)
    final dbLevels = [12.0, 6.0, 0.0, -6.0, -12.0];
    for (final db in dbLevels) {
      final norm = (15.0 - db) / 30.0;
      final y = topY + (norm * (bottomY - topY));
      if (db == 0.0) {
        canvas.drawLine(Offset(0, y), Offset(w, y), zeroDbPaint);
      } else {
        canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
      }

      // Draw dB label on left
      final dbText = db > 0 ? '+${db.toInt()}' : (db == 0 ? '0 dB' : '${db.toInt()}');
      final tp = TextPainter(
        text: TextSpan(
          text: dbText,
          style: TextStyle(
            fontFamily: AppTypography.monoFont,
            fontSize: 9.0,
            color: db == 0.0 ? secondaryTextColor : tertiaryTextColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(6, y - 5));
    }

    if (bands.isEmpty) return;

    final count = bands.length;
    final stepX = w / (count + 1);
    final barTrackWidth = (stepX * 0.52).clamp(10.0, 22.0);

    // 1. Draw vertical tuning bars with in-bar animated spectral energy
    final points = <Offset>[];
    for (int i = 0; i < count; i++) {
      final x = stepX * (i + 1);
      final band = bands[i];
      final norm = (15.0 - band.gainDb.clamp(-15.0, 15.0)) / 30.0;
      final y = topY + (norm * (bottomY - topY));
      points.add(Offset(x, y));

      final trackRect = Rect.fromCenter(
        center: Offset(x, (topY + bottomY) / 2),
        width: barTrackWidth,
        height: bottomY - topY,
      );

      // Bar track background
      final trackBgPaint = Paint()
        ..color = surfaceColor.withAlpha(isDark ? 100 : 70)
        ..style = PaintingStyle.fill;
      canvas.drawRect(trackRect, trackBgPaint);

      final trackBorderPaint = Paint()
        ..color = borderColor.withAlpha(isDark ? 90 : 60)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawRect(trackRect, trackBorderPaint);

      // In-Bar Animated Spectral Wave Flora / Energy
      if (isEnabled) {
        canvas.save();
        canvas.clipRect(trackRect);

        // Fill region from zeroY to handle y
        final fillTop = math.min(zeroY, y);
        final fillBottom = math.max(zeroY, y);
        final fillRect = Rect.fromLTRB(trackRect.left, fillTop, trackRect.right, fillBottom);

        final energyBasePaint = Paint()
          ..color = textColor.withAlpha(isDark ? 28 : 20)
          ..style = PaintingStyle.fill;
        canvas.drawRect(fillRect, energyBasePaint);

        // Dynamic spectral wave harmonics inside the bar
        if (!reduceEffects) {
          final speedFactor = isPlaying ? 1.0 : 0.35;
          final bandFreqRatio = (i + 1) / count;
          final phase = (animProgress * 2 * math.pi * speedFactor) + (i * 0.85);

          final wavePaint = Paint()
            ..color = textColor.withAlpha(isDark ? 120 : 90)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2;

          // Draw undulating spectral plasma lines inside the bar column
          final segmentHeight = 4.0;
          for (double sy = fillTop; sy <= fillBottom; sy += segmentHeight) {
            final waveYNorm = (sy - fillTop) / math.max(1.0, fillBottom - fillTop);
            final waveOffset = math.sin(phase + (sy * 0.18 * bandFreqRatio)) * (barTrackWidth * 0.38);
            final lineX1 = (x - barTrackWidth * 0.42) + waveOffset;
            final lineX2 = (x + barTrackWidth * 0.42) + waveOffset;

            final alpha = ((0.35 + 0.65 * math.sin(phase + waveYNorm * math.pi).abs()) * (isDark ? 140 : 100)).toInt();
            wavePaint.color = textColor.withAlpha(alpha.clamp(20, 240));

            canvas.drawLine(
              Offset(lineX1.clamp(trackRect.left + 1, trackRect.right - 1), sy),
              Offset(lineX2.clamp(trackRect.left + 1, trackRect.right - 1), sy),
              wavePaint,
            );
          }
        }

        // Active meniscus hairline at current gain level
        final meniscusPaint = Paint()
          ..color = textColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawLine(
          Offset(trackRect.left, y),
          Offset(trackRect.right, y),
          meniscusPaint,
        );

        canvas.restore();
      }

      // Frequency label at bottom in tabular mono
      final freqLabel = _formatFreq(band.centerFreqHz);
      final tp = TextPainter(
        text: TextSpan(
          text: freqLabel,
          style: TextStyle(
            fontFamily: AppTypography.monoFont,
            fontSize: 9.5,
            fontWeight: i == activeDraggedBandIndex ? FontWeight.w700 : FontWeight.w500,
            color: i == activeDraggedBandIndex ? textColor : secondaryTextColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, h - 22));
    }

    // 2. Build smooth Catmull-Rom or cubic spline response curve across bars
    final curvePath = Path()..moveTo(0, zeroY);
    final fillPath = Path()..moveTo(0, zeroY);

    if (points.isNotEmpty) {
      curvePath.lineTo(points.first.dx * 0.35, points.first.dy);
      fillPath.lineTo(points.first.dx * 0.35, points.first.dy);

      for (int i = 0; i < points.length; i++) {
        if (i == 0) {
          curvePath.lineTo(points[0].dx, points[0].dy);
          fillPath.lineTo(points[0].dx, points[0].dy);
        } else {
          final p0 = i > 1 ? points[i - 2] : points[i - 1];
          final p1 = points[i - 1];
          final p2 = points[i];
          final p3 = (i + 1 < points.length) ? points[i + 1] : p2;

          final cp1x = p1.dx + (p2.dx - p0.dx) / 5.5;
          final cp1y = p1.dy + (p2.dy - p0.dy) / 5.5;
          final cp2x = p2.dx - (p3.dx - p1.dx) / 5.5;
          final cp2y = p2.dy - (p3.dy - p1.dy) / 5.5;

          curvePath.cubicTo(cp1x, cp1y, cp2x, cp2y, p2.dx, p2.dy);
          fillPath.cubicTo(cp1x, cp1y, cp2x, cp2y, p2.dx, p2.dy);
        }
      }

      final last = points.last;
      curvePath.lineTo(w - (w - last.dx) * 0.35, last.dy);
      fillPath.lineTo(w - (w - last.dx) * 0.35, last.dy);
      curvePath.lineTo(w, zeroY);
      fillPath.lineTo(w, zeroY);
    }

    // Faint filled area under curve
    fillPath.lineTo(w, zeroY);
    fillPath.lineTo(0, zeroY);
    fillPath.close();

    final fillPaint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withAlpha(isDark ? 14 : 10)
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    // 2px high-contrast curve line
    final curvePaint = Paint()
      ..color = isEnabled ? textColor.withAlpha(210) : secondaryTextColor.withAlpha(140)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;
    canvas.drawPath(curvePath, curvePaint);

    // 3. SQUARE handles (hollow when idle, filled when grabbed) with mono dB badge
    const handleSize = 10.0;
    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final isGrabbed = i == activeDraggedBandIndex;
      final rect = Rect.fromCenter(
        center: pt,
        width: isGrabbed ? 14.0 : handleSize,
        height: isGrabbed ? 14.0 : handleSize,
      );

      if (isGrabbed) {
        // Filled square
        final grabbedFill = Paint()
          ..color = textColor
          ..style = PaintingStyle.fill;
        canvas.drawRect(rect, grabbedFill);

        // Mono dB value badge directly above square handle
        final gain = bands[i].gainDb;
        final gainStr = gain > 0 ? '+${gain.toStringAsFixed(1)} dB' : '${gain.toStringAsFixed(1)} dB';
        final tp = TextPainter(
          text: TextSpan(
            text: gainStr,
            style: TextStyle(
              fontFamily: AppTypography.monoFont,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        final badgeRect = Rect.fromCenter(
          center: Offset(pt.dx, pt.dy - 18),
          width: tp.width + 10,
          height: 18,
        );
        final badgePaint = Paint()
          ..color = surfaceColor
          ..style = PaintingStyle.fill;
        final badgeBorder = Paint()
          ..color = borderColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        canvas.drawRect(badgeRect, badgePaint);
        canvas.drawRect(badgeRect, badgeBorder);
        tp.paint(canvas, Offset(badgeRect.left + 5, badgeRect.top + 2));
      } else {
        // Hollow square: background fill + 1.5px border
        final hollowFill = Paint()
          ..color = surfaceColor
          ..style = PaintingStyle.fill;
        final hollowBorder = Paint()
          ..color = isEnabled ? textColor : secondaryTextColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawRect(rect, hollowFill);
        canvas.drawRect(rect, hollowBorder);
      }
    }
  }

  String _formatFreq(int hz) {
    if (hz >= 1000) {
      final k = hz / 1000;
      return k == k.toInt() ? '${k.toInt()}k' : '${k.toStringAsFixed(1)}k';
    }
    return '$hz';
  }

  @override
  bool shouldRepaint(covariant _MonoEqCanvasPainter oldDelegate) {
    return oldDelegate.bands != bands ||
        oldDelegate.isEnabled != isEnabled ||
        oldDelegate.isDark != isDark ||
        oldDelegate.activeDraggedBandIndex != activeDraggedBandIndex ||
        oldDelegate.animProgress != animProgress ||
        oldDelegate.isPlaying != isPlaying ||
        oldDelegate.reduceEffects != reduceEffects;
  }
}
