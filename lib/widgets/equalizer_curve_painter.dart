import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/equalizer_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';

/// Interactive draggable equalizer response curve overlaid on a subtle
/// animated audio spectrum backdrop with 10 procedurally drawn themed horizons.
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
    this.themeId = 'obsidian_gold',
    this.isLocked = false,
    this.height = 130.0,
    this.onResetAll,
    this.onBandChanged,
  });

  @override
  State<InteractiveEqCurveView> createState() => _InteractiveEqCurveViewState();
}

class _InteractiveEqCurveViewState extends State<InteractiveEqCurveView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spectrumAnimController;
  int? _activeDraggedBandIndex;
  Offset? _initialPointerDownPos;

  @override
  void initState() {
    super.initState();
    _spectrumAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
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

  double _gainToY(double gainDb, Size size) {
    final clamped = gainDb.clamp(-15.0, 15.0);
    final norm = (15.0 - clamped) / 30.0;
    return 24.0 + (norm * (size.height - 60.0));
  }

  void _handlePanStart(Offset localPos, Size size) {
    if (!widget.isEnabled || widget.bands.isEmpty || widget.isLocked) return;

    final count = widget.bands.length;
    final stepX = size.width / (count + 1);
    final touchOrigin = _initialPointerDownPos ?? localPos;

    int? closestIndex;
    double minDistance = double.infinity;

    for (int i = 0; i < count; i++) {
      final bandX = (i + 1) * stepX;
      final bandY = _gainToY(widget.bands[i].gainDb, size);
      final dist = math.sqrt(
        math.pow(touchOrigin.dx - bandX, 2) + math.pow(touchOrigin.dy - bandY, 2),
      );
      if (dist < minDistance) {
        minDistance = dist;
        closestIndex = i;
      }
    }

    // Scroll safety: only engage if touch started within 28 dp of the handle
    if (closestIndex != null && minDistance <= 28.0) {
      HapticFeedback.selectionClick();
      setState(() {
        _activeDraggedBandIndex = closestIndex;
      });
      _applyGain(closestIndex, localPos.dy, size);
    } else {
      _activeDraggedBandIndex = null;
    }
  }

  void _handlePanUpdate(Offset localPos, Size size) {
    if (_activeDraggedBandIndex == null || !widget.isEnabled || widget.isLocked) return;
    _applyGain(_activeDraggedBandIndex!, localPos.dy, size);
  }

  void _applyGain(int index, double localY, Size size) {
    final usableHeight = size.height - 60.0;
    final norm = ((localY - 24.0) / usableHeight).clamp(0.0, 1.0);
    final gain = 15.0 - (norm * 30.0);

    final previousGain = widget.bands[index].gainDb;
    if ((previousGain > 0 && gain <= 0) || (previousGain < 0 && gain >= 0)) {
      HapticFeedback.selectionClick();
    }

    widget.onBandChanged?.call((index: index, gainDb: gain));
  }

  void _handlePanEnd() {
    if (_activeDraggedBandIndex != null) {
      setState(() {
        _activeDraggedBandIndex = null;
      });
    }
  }

  void _handleDoubleTapDown(TapDownDetails details, Size size) {
    if (!widget.isEnabled || widget.isLocked) return;
    final localPos = details.localPosition;
    final count = widget.bands.length;
    final stepX = size.width / (count + 1);

    for (int i = 0; i < count; i++) {
      final bandX = (i + 1) * stepX;
      final bandY = _gainToY(widget.bands[i].gainDb, size);
      final dist = math.sqrt(
        math.pow(localPos.dx - bandX, 2) + math.pow(localPos.dy - bandY, 2),
      );
      if (dist <= 28.0) {
        // Reset single band to 0 dB
        HapticFeedback.mediumImpact();
        widget.onBandChanged?.call((index: i, gainDb: 0.0));
        return;
      }
    }

    // Double tap canvas resets all bands flat
    HapticFeedback.mediumImpact();
    widget.onResetAll?.call();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, widget.height);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTapDown: (details) => _handleDoubleTapDown(details, size),
          onDoubleTap: () {},
          onLongPress: () {
            if (!widget.isLocked) {
              HapticFeedback.heavyImpact();
              widget.onResetAll?.call();
            }
          },
          onPanDown: (details) {
            _initialPointerDownPos = details.localPosition;
          },
          onPanStart: (details) {
            _handlePanStart(details.localPosition, size);
          },
          onPanUpdate: (details) {
            _handlePanUpdate(details.localPosition, size);
          },
          onPanEnd: (_) => _handlePanEnd(),
          onPanCancel: () => _handlePanEnd(),
          child: Container(
            height: size.height,
            width: size.width,
            decoration: BoxDecoration(
              color: widget.surfaceColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: widget.borderColor, width: 0.8),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                AnimatedBuilder(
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
                        themeId: widget.themeId,
                        isLocked: widget.isLocked,
                        reduceEffects: widget.reduceEffects,
                      ),
                    );
                  },
                ),
                if (widget.isLocked)
                  Positioned(
                    top: 8,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: widget.surfaceColor.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: widget.borderColor, width: 0.8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 10,
                            color: widget.accentColor,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'LOCKED',
                            style: TextStyle(
                              color: widget.accentColor,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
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
  final String themeId;
  final bool isLocked;
  final bool reduceEffects;

  _EqCurvePainter({
    required this.bands,
    required this.isEnabled,
    required this.accentColor,
    required this.borderColor,
    required this.spectrumPhase,
    required this.isPlaying,
    required this.activeDraggedBandIndex,
    this.themeId = 'obsidian_gold',
    this.isLocked = false,
    this.reduceEffects = false,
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

    // 2. Draw 10 Themed Horizons (Full Skin Level & effects active)
    if (!reduceEffects && ThemeManager.instance.skinLevel == SkinLevel.fullWorld) {
      _paintThemedHorizon(canvas, size, zeroY);
    }

    // 3. Draw Faint Background FFT Spectrum Bars
    _paintFaintSpectrumBars(canvas, size, zeroY);

    if (bands.isEmpty) return;

    // 4. Compute Band Coordinates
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

    // 5. Construct Smooth Catmull-Rom Spline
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

    // 6. Draw Glowing Gradient Fill Under the Curve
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

    // 7. Draw Glowing Response Line
    final strokeColor = isEnabled ? accentColor : AppColors.textDisabled;
    final curvePaint = Paint()
      ..color = strokeColor
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (isEnabled) {
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.35)
        ..strokeWidth = 6.0
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(curvePath, glowPaint);
    }

    canvas.drawPath(curvePath, curvePaint);

    // 8. Draw Band Control Node Points
    for (int i = 0; i < bands.length; i++) {
      final pt = points[i + 1];
      final isDragged = activeDraggedBandIndex == i;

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

      // Tooltip for Dragged Node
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

    // 9. Draw Clear Bottom Frequency Labels
    final freqLabels = bands.length == 5
        ? ['60Hz', '250Hz', '1kHz', '4kHz', '16kHz']
        : ['31', '62', '125', '250', '500', '1k', '2k', '4k', '8k', '16k'];

    for (int i = 0; i < bands.length; i++) {
      final x = (i + 1) * stepX;
      final label = i < freqLabels.length ? freqLabels[i] : '${bands[i].centerFreqHz}';
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: borderColor.withValues(alpha: 0.8),
            fontSize: bands.length == 5 ? 11.5 : 9.5,
            fontWeight: FontWeight.w700,
            fontFamily: 'monospace',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, size.height - 22));
    }
  }

  void _paintThemedHorizon(Canvas canvas, Size size, double zeroY) {
    if (!isEnabled) return;

    switch (themeId) {
      case 'obsidian_gold':
        _paintObsidianHorizon(canvas, size, zeroY);
        break;
      case 'midnight_jazz':
        _paintMidnightJazzHorizon(canvas, size, zeroY);
        break;
      case 'nordic_frost':
        _paintNordicFrostHorizon(canvas, size, zeroY);
        break;
      case 'deep_ocean':
        _paintDeepOceanHorizon(canvas, size, zeroY);
        break;
      case 'synthwave_80s':
        _paintSynthwaveHorizon(canvas, size, zeroY);
        break;
      case 'vintage_lofi':
        _paintVintageLofiHorizon(canvas, size, zeroY);
        break;
      case 'bloodmoon_horror':
        _paintBloodmoonHorizon(canvas, size, zeroY);
        break;
      case 'matrix_hacker':
        _paintMatrixHorizon(canvas, size, zeroY);
        break;
      case 'sweetheart_romance':
        _paintRomanceHorizon(canvas, size, zeroY);
        break;
      case 'platinum_aurora':
        _paintPlatinumAuroraHorizon(canvas, size, zeroY);
        break;
      default:
        _paintObsidianHorizon(canvas, size, zeroY);
        break;
    }
  }

  // 1. Obsidian Gold: Mirror obsidian floor + amber gold vertical radiant glow
  void _paintObsidianHorizon(Canvas canvas, Size size, double zeroY) {
    final floorGrad = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        accentColor.withValues(alpha: 0.12),
        accentColor.withValues(alpha: 0.01),
      ],
    );
    canvas.drawRect(
      Rect.fromLTWH(0, zeroY, size.width, size.height - zeroY),
      Paint()..shader = floorGrad.createShader(Rect.fromLTWH(0, zeroY, size.width, size.height - zeroY)),
    );

    // Radiant vertical light pillars
    final rayPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.08)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    for (int i = 1; i <= 5; i++) {
      final rx = (size.width / 6) * i;
      canvas.drawLine(Offset(rx, zeroY), Offset(rx, zeroY - 24), rayPaint);
    }
  }

  // 2. Midnight Jazz: Acoustic dust shimmer particles & midnight halo
  void _paintMidnightJazzHorizon(Canvas canvas, Size size, double zeroY) {
    for (int i = 0; i < 14; i++) {
      final x = (size.width / 15) * (i + 1);
      final phaseOffset = (i * 0.45) + (spectrumPhase * 2 * math.pi);
      final y = zeroY - 26 + (math.sin(phaseOffset) * 16);
      final alpha = (0.10 + (math.cos(phaseOffset).abs() * 0.22)).clamp(0.04, 0.32);
      final radius = 1.2 + (i % 3) * 0.8;

      canvas.drawCircle(
        Offset(x, y),
        radius,
        Paint()..color = accentColor.withValues(alpha: alpha),
      );
    }
  }

  // 3. Nordic Frost: Angular glacial mountain peaks & ice crystalline ridges
  void _paintNordicFrostHorizon(Canvas canvas, Size size, double zeroY) {
    final frostPath = Path();
    frostPath.moveTo(0, zeroY);

    final peaks = [
      Offset(size.width * 0.14, zeroY - 22),
      Offset(size.width * 0.26, zeroY + 4),
      Offset(size.width * 0.42, zeroY - 30),
      Offset(size.width * 0.58, zeroY - 12),
      Offset(size.width * 0.74, zeroY - 26),
      Offset(size.width * 0.88, zeroY + 6),
      Offset(size.width, zeroY - 16),
    ];

    for (final pt in peaks) {
      frostPath.lineTo(pt.dx, pt.dy);
    }
    frostPath.lineTo(size.width, zeroY);
    frostPath.close();

    canvas.drawPath(
      frostPath,
      Paint()
        ..color = accentColor.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      frostPath,
      Paint()
        ..color = accentColor.withValues(alpha: 0.25)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke,
    );
  }

  // 4. Deep Ocean: Bioluminescent undulating trench waves & rising bubbles
  void _paintDeepOceanHorizon(Canvas canvas, Size size, double zeroY) {
    final wavePath = Path();
    wavePath.moveTo(0, zeroY);

    for (double x = 0; x <= size.width; x += 10) {
      final rad = (x / size.width * 3 * math.pi) + (spectrumPhase * 2 * math.pi);
      final y = zeroY + 10 + (math.sin(rad) * 9);
      wavePath.lineTo(x, y);
    }
    wavePath.lineTo(size.width, size.height);
    wavePath.lineTo(0, size.height);
    wavePath.close();

    canvas.drawPath(
      wavePath,
      Paint()
        ..color = accentColor.withValues(alpha: 0.10)
        ..style = PaintingStyle.fill,
    );

    // Bioluminescent floating bubbles
    for (int i = 0; i < 5; i++) {
      final bx = size.width * (0.18 + i * 0.16);
      final by = zeroY + 6 - ((i * 12 + spectrumPhase * 40) % 36);
      canvas.drawCircle(
        Offset(bx, by),
        2.0,
        Paint()
          ..color = accentColor.withValues(alpha: 0.20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
  }

  // 5. 80s Synthwave: Perspective neon wireframe grid & horizon retro sun
  void _paintSynthwaveHorizon(Canvas canvas, Size size, double zeroY) {
    final sunCenter = Offset(size.width / 2, zeroY - 8);
    const sunRadius = 24.0;

    // Semicircular sun
    final sunPath = Path()
      ..addArc(
        Rect.fromCircle(center: sunCenter, radius: sunRadius),
        math.pi,
        math.pi,
      );
    canvas.drawPath(
      sunPath,
      Paint()
        ..color = accentColor.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill,
    );

    // Perspective converging grid lines
    final gridPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.16)
      ..strokeWidth = 0.9;

    for (int i = 0; i <= 6; i++) {
      final bottomX = (size.width / 6) * i;
      canvas.drawLine(sunCenter, Offset(bottomX, size.height), gridPaint);
    }

    // Receding horizontal lines
    final horizSpacings = [10.0, 24.0, 44.0];
    for (final sp in horizSpacings) {
      if (zeroY + sp < size.height) {
        canvas.drawLine(Offset(0, zeroY + sp), Offset(size.width, zeroY + sp), gridPaint);
      }
    }
  }

  // 6. Vintage Lo-Fi: CRT phosphor scanlines & oscilloscope reticle
  void _paintVintageLofiHorizon(Canvas canvas, Size size, double zeroY) {
    final scanPaint = Paint()
      ..color = borderColor.withValues(alpha: 0.10)
      ..strokeWidth = 0.8;

    for (double y = 8; y < size.height; y += 8) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), scanPaint);
    }

    // Reticle crosshairs
    final reticlePaint = Paint()
      ..color = accentColor.withValues(alpha: 0.24)
      ..strokeWidth = 1.0;

    final cx = size.width / 2;
    canvas.drawLine(Offset(cx - 30, zeroY), Offset(cx + 30, zeroY), reticlePaint);
    canvas.drawLine(Offset(cx, zeroY - 20), Offset(cx, zeroY + 20), reticlePaint);

    // Scope calibration ring
    canvas.drawCircle(
      Offset(cx, zeroY),
      20.0,
      Paint()
        ..color = accentColor.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );
  }

  // 7. Bloodmoon Horror: Jagged obsidian monolith spires & twilight crescent
  void _paintBloodmoonHorizon(Canvas canvas, Size size, double zeroY) {
    // Crescent arc
    final moonCenter = Offset(size.width * 0.78, zeroY - 24);
    canvas.drawCircle(
      moonCenter,
      16.0,
      Paint()
        ..color = accentColor.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill,
    );

    // Monolith spires
    final spireX = [size.width * 0.15, size.width * 0.32, size.width * 0.52, size.width * 0.68, size.width * 0.88];
    final spireH = [28.0, 42.0, 34.0, 46.0, 30.0];

    for (int i = 0; i < spireX.length; i++) {
      final sx = spireX[i];
      final sh = spireH[i];
      final spirePath = Path()
        ..moveTo(sx - 5, size.height)
        ..lineTo(sx, size.height - sh)
        ..lineTo(sx + 5, size.height)
        ..close();

      canvas.drawPath(
        spirePath,
        Paint()
          ..color = accentColor.withValues(alpha: 0.12)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        spirePath,
        Paint()
          ..color = accentColor.withValues(alpha: 0.28)
          ..strokeWidth = 0.8
          ..style = PaintingStyle.stroke,
      );
    }
  }

  // 8. Matrix Hacker: Digital emerald phosphor cascade streams
  void _paintMatrixHorizon(Canvas canvas, Size size, double zeroY) {
    const colCount = 10;
    final colWidth = size.width / colCount;

    final segPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < colCount; i++) {
      final cx = (i * colWidth) + (colWidth / 2);
      final fallY = (zeroY - 32 + ((i * 18 + spectrumPhase * 55) % 65)).clamp(4.0, size.height - 8);

      canvas.drawRect(Rect.fromLTWH(cx - 1.5, fallY, 3, 5), segPaint);
      canvas.drawRect(
        Rect.fromLTWH(cx - 1.5, fallY + 9, 3, 3),
        Paint()..color = accentColor.withValues(alpha: 0.12),
      );
    }
  }

  // 9. Sweetheart Romance: Watercolor blush sunset rolling hills & soft bokeh mist
  void _paintRomanceHorizon(Canvas canvas, Size size, double zeroY) {
    final hillPath = Path();
    hillPath.moveTo(0, zeroY + 12);
    hillPath.quadraticBezierTo(size.width * 0.3, zeroY - 14, size.width * 0.6, zeroY + 8);
    hillPath.quadraticBezierTo(size.width * 0.85, zeroY + 22, size.width, zeroY);
    hillPath.lineTo(size.width, size.height);
    hillPath.lineTo(0, size.height);
    hillPath.close();

    canvas.drawPath(
      hillPath,
      Paint()
        ..color = accentColor.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill,
    );

    // Floating romantic bokeh discs
    for (int i = 0; i < 5; i++) {
      final bx = size.width * (0.2 + i * 0.15);
      final by = zeroY - 18 + math.sin(i * 1.3 + spectrumPhase * 2 * math.pi) * 8;
      canvas.drawCircle(
        Offset(bx, by),
        7.0 + (i % 3) * 3,
        Paint()
          ..color = accentColor.withValues(alpha: 0.09)
          ..style = PaintingStyle.fill,
      );
    }
  }

  // 10. Platinum Aurora: Polar aurora borealis waving ribbons & liquid horizon
  void _paintPlatinumAuroraHorizon(Canvas canvas, Size size, double zeroY) {
    // Aurora ribbon 1
    final ribbon1 = Path();
    ribbon1.moveTo(0, zeroY - 12);
    for (double x = 0; x <= size.width; x += 12) {
      final y = zeroY - 14 + (math.sin((x / size.width * 2.5 * math.pi) + (spectrumPhase * 2 * math.pi)) * 12);
      ribbon1.lineTo(x, y);
    }
    ribbon1.lineTo(size.width, zeroY);
    ribbon1.lineTo(0, zeroY);
    ribbon1.close();

    canvas.drawPath(
      ribbon1,
      Paint()
        ..color = accentColor.withValues(alpha: 0.12)
        ..style = PaintingStyle.fill,
    );

    // Aurora ribbon 2 (counter phase)
    final ribbon2 = Path();
    ribbon2.moveTo(0, zeroY - 6);
    for (double x = 0; x <= size.width; x += 12) {
      final y = zeroY - 8 + (math.cos((x / size.width * 3.2 * math.pi) - (spectrumPhase * 2 * math.pi)) * 9);
      ribbon2.lineTo(x, y);
    }
    ribbon2.lineTo(size.width, zeroY + 10);
    ribbon2.lineTo(0, zeroY + 10);
    ribbon2.close();

    canvas.drawPath(
      ribbon2,
      Paint()
        ..color = accentColor.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill,
    );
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
    final norm = (15.0 - clamped) / 30.0;
    return 24.0 + (norm * (size.height - 60.0));
  }

  @override
  bool shouldRepaint(covariant _EqCurvePainter oldDelegate) {
    return oldDelegate.bands != bands ||
        oldDelegate.isEnabled != isEnabled ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.spectrumPhase != spectrumPhase ||
        oldDelegate.activeDraggedBandIndex != activeDraggedBandIndex ||
        oldDelegate.themeId != themeId ||
        oldDelegate.isLocked != isLocked ||
        oldDelegate.reduceEffects != reduceEffects;
  }
}
