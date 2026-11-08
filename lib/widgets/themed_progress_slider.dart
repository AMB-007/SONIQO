import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/themed_worlds.dart';

/// Resolves the signature theme SliderThemeData for each of SONIQO's 10 Themed Worlds.
class ThemedProgressSlider {
  ThemedProgressSlider._();

  static SliderThemeData resolveTheme(BuildContext context, {required ThemedWorld world}) {
    final accent = world.accent;
    final secAccent = world.secondaryAccent ?? world.accentDeep;
    final trackInactive = world.surfaceRaised;

    SliderComponentShape thumbShape;
    SliderTrackShape trackShape;

    switch (world.id) {
      case 'matrix_hacker':
        thumbShape = _TerminalCrosshairThumbShape(color: accent);
        trackShape = _MatrixSegmentedTrackShape(activeColor: accent, inactiveColor: trackInactive);
        break;

      case 'synthwave_80s':
        thumbShape = _LaserTriangleThumbShape(accent: accent, secAccent: secAccent);
        trackShape = _SynthwaveNeonTrackShape(accent: accent, secAccent: secAccent, inactiveColor: trackInactive);
        break;

      case 'vintage_lofi':
        thumbShape = _TapeHeadThumbShape(accent: accent, baseColor: world.textPrimary);
        trackShape = _TapeRibbonTrackShape(accent: accent, inactiveColor: trackInactive);
        break;

      case 'bloodmoon_horror':
        thumbShape = _CrescentBladeThumbShape(color: accent);
        trackShape = const RoundedRectSliderTrackShape();
        break;

      case 'sweetheart_romance':
        thumbShape = _HeartThumbShape(color: accent);
        trackShape = const RoundedRectSliderTrackShape();
        break;

      case 'platinum_aurora':
        thumbShape = _PlatinumStarburstThumbShape(accent: accent, secAccent: secAccent);
        trackShape = const RoundedRectSliderTrackShape();
        break;

      case 'nordic_frost':
        thumbShape = _IceCrystalThumbShape(color: accent);
        trackShape = const RoundedRectSliderTrackShape();
        break;

      case 'deep_ocean':
        thumbShape = _SonarBubbleThumbShape(color: accent);
        trackShape = const RoundedRectSliderTrackShape();
        break;

      case 'midnight_jazz':
        thumbShape = _GuitarPickThumbShape(color: accent);
        trackShape = const RoundedRectSliderTrackShape();
        break;

      case 'obsidian_gold':
      default:
        thumbShape = _FacetedDiamondThumbShape(color: accent);
        trackShape = const RoundedRectSliderTrackShape();
        break;
    }

    return SliderTheme.of(context).copyWith(
      activeTrackColor: accent,
      inactiveTrackColor: trackInactive,
      trackHeight: 3.5,
      trackShape: trackShape,
      thumbShape: thumbShape,
      thumbColor: accent,
      overlayColor: accent.withValues(alpha: 0.18),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
    );
  }
}

// ============================================================================
// 1. OBSIDIAN GOLD: Faceted Diamond Prism Thumb
// ============================================================================
class _FacetedDiamondThumbShape extends SliderComponentShape {
  final Color color;
  const _FacetedDiamondThumbShape({required this.color});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(16, 16);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    const r = 7.5;

    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r, center.dy)
      ..close();

    // Solid fill
    canvas.drawPath(path, Paint()..color = color);

    // Specular highlight facet line
    final facetPaint = Paint()
      ..color = Colors.transparent
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, facetPaint);
  }
}

// ============================================================================
// 2. MIDNIGHT JAZZ: Amber Celluloid Guitar Pick Thumb
// ============================================================================
class _GuitarPickThumbShape extends SliderComponentShape {
  final Color color;
  const _GuitarPickThumbShape({required this.color});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(16, 18);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final path = Path()
      ..moveTo(center.dx - 6.5, center.dy - 6.0)
      ..quadraticBezierTo(center.dx, center.dy - 8.5, center.dx + 6.5, center.dy - 6.0)
      ..quadraticBezierTo(center.dx + 6.0, center.dy + 3.0, center.dx, center.dy + 8.5)
      ..quadraticBezierTo(center.dx - 6.0, center.dy + 3.0, center.dx - 6.5, center.dy - 6.0)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }
}

// ============================================================================
// 3. NORDIC FROST: Glacial Ice Crystal Thumb
// ============================================================================
class _IceCrystalThumbShape extends SliderComponentShape {
  final Color color;
  const _IceCrystalThumbShape({required this.color});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(16, 16);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    const r = 7.0;

    final path = Path();
    for (int i = 0; i < 6; i++) {
      final a = i * (math.pi / 3);
      final pt = center + Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();

    canvas.drawPath(path, Paint()..color = color);
  }
}

// ============================================================================
// 4. DEEP OCEAN: Bioluminescent Sonar Pulse Bubble Thumb
// ============================================================================
class _SonarBubbleThumbShape extends SliderComponentShape {
  final Color color;
  const _SonarBubbleThumbShape({required this.color});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(18, 18);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;

    // Outer glow aura
    canvas.drawCircle(
      center,
      9.0,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..style = PaintingStyle.fill,
    );

    // Core bubble
    canvas.drawCircle(center, 6.0, Paint()..color = color);
    // Center specular drop
    canvas.drawCircle(center - const Offset(1.8, 1.8), 1.6, Paint()..color = color.withValues(alpha: 0.85));
  }
}

// ============================================================================
// 5. 80s SYNTHWAVE: Neon Laser Triangle Thumb & Dual Gradient Track
// ============================================================================
class _LaserTriangleThumbShape extends SliderComponentShape {
  final Color accent;
  final Color secAccent;

  const _LaserTriangleThumbShape({required this.accent, required this.secAccent});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(16, 18);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    const w = 7.0;
    const h = 8.5;

    final path = Path()
      ..moveTo(center.dx - w, center.dy - h)
      ..lineTo(center.dx + w, center.dy - h)
      ..lineTo(center.dx, center.dy + h)
      ..close();

    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [accent, secAccent],
      ).createShader(Rect.fromCenter(center: center, width: 14, height: 17));

    canvas.drawPath(path, paint);
  }
}

class _SynthwaveNeonTrackShape extends RoundedRectSliderTrackShape {
  final Color accent;
  final Color secAccent;
  final Color inactiveColor;

  const _SynthwaveNeonTrackShape({
    required this.accent,
    required this.secAccent,
    required this.inactiveColor,
  });

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 0,
  }) {
    final trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );

    final leftTrack = Rect.fromLTRB(trackRect.left, trackRect.top, thumbCenter.dx, trackRect.bottom);
    final rightTrack = Rect.fromLTRB(thumbCenter.dx, trackRect.top, trackRect.right, trackRect.bottom);

    final grad = LinearGradient(colors: [accent, secAccent]);
    final activePaint = Paint()..shader = grad.createShader(leftTrack);
    final inactivePaint = Paint()..color = inactiveColor;

    context.canvas.drawRRect(RRect.fromRectAndRadius(rightTrack, const Radius.circular(2)), inactivePaint);
    context.canvas.drawRRect(RRect.fromRectAndRadius(leftTrack, const Radius.circular(2)), activePaint);
  }
}

// ============================================================================
// 6. VINTAGE LO-FI: Magnetic Tape Head Thumb & Tape Ribbon Track
// ============================================================================
class _TapeHeadThumbShape extends SliderComponentShape {
  final Color accent;
  final Color baseColor;

  const _TapeHeadThumbShape({required this.accent, required this.baseColor});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(14, 16);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 12, height: 16),
      const Radius.circular(3),
    );

    canvas.drawRRect(rrect, Paint()..color = accent);
    // Center playback gap line
    canvas.drawLine(
      Offset(center.dx, center.dy - 5),
      Offset(center.dx, center.dy + 5),
      Paint()
        ..color = baseColor.withValues(alpha: 0.8)
        ..strokeWidth = 1.2,
    );
  }
}

class _TapeRibbonTrackShape extends RoundedRectSliderTrackShape {
  final Color accent;
  final Color inactiveColor;

  const _TapeRibbonTrackShape({required this.accent, required this.inactiveColor});

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 0,
  }) {
    final trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );

    final leftTrack = Rect.fromLTRB(trackRect.left, trackRect.top, thumbCenter.dx, trackRect.bottom);
    final rightTrack = Rect.fromLTRB(thumbCenter.dx, trackRect.top, trackRect.right, trackRect.bottom);

    context.canvas.drawRRect(RRect.fromRectAndRadius(rightTrack, const Radius.circular(2)), Paint()..color = inactiveColor);
    context.canvas.drawRRect(RRect.fromRectAndRadius(leftTrack, const Radius.circular(2)), Paint()..color = accent);
  }
}

// ============================================================================
// 7. BLOODMOON HORROR: Crimson Crescent Blade Thumb
// ============================================================================
class _CrescentBladeThumbShape extends SliderComponentShape {
  final Color color;
  const _CrescentBladeThumbShape({required this.color});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(16, 18);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final path = Path()
      ..arcTo(Rect.fromCircle(center: center, radius: 7.5), -math.pi / 2, math.pi, false)
      ..arcTo(Rect.fromCircle(center: center - const Offset(3.5, 0), radius: 6.5), math.pi / 2, -math.pi, false)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }
}

// ============================================================================
// 8. MATRIX HACKER: Terminal Crosshair Thumb & Segmented Track
// ============================================================================
class _TerminalCrosshairThumbShape extends SliderComponentShape {
  final Color color;
  const _TerminalCrosshairThumbShape({required this.color});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(16, 16);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    const len = 7.0;

    final p = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.square;

    canvas.drawLine(Offset(center.dx - len, center.dy), Offset(center.dx + len, center.dy), p);
    canvas.drawLine(Offset(center.dx, center.dy - len), Offset(center.dx, center.dy + len), p);
    canvas.drawCircle(center, 1.8, Paint()..color = color);
  }
}

class _MatrixSegmentedTrackShape extends RoundedRectSliderTrackShape {
  final Color activeColor;
  final Color inactiveColor;

  const _MatrixSegmentedTrackShape({required this.activeColor, required this.inactiveColor});

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 0,
  }) {
    final trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );

    final canvas = context.canvas;
    const segWidth = 6.0;
    const gap = 2.5;

    for (double x = trackRect.left; x < trackRect.right; x += (segWidth + gap)) {
      final isAct = x < thumbCenter.dx;
      final segRect = Rect.fromLTWH(x, trackRect.top, segWidth, trackRect.height);
      canvas.drawRect(segRect, Paint()..color = isAct ? activeColor : inactiveColor);
    }
  }
}

// ============================================================================
// 9. SWEETHEART ROMANCE: Ruby Heart Thumb
// ============================================================================
class _HeartThumbShape extends SliderComponentShape {
  final Color color;
  const _HeartThumbShape({required this.color});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(18, 18);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    const s = 0.35;

    final path = Path()
      ..moveTo(center.dx, center.dy + 14 * s)
      ..cubicTo(center.dx - 24 * s, center.dy - 12 * s, center.dx - 10 * s, center.dy - 28 * s, center.dx, center.dy - 10 * s)
      ..cubicTo(center.dx + 10 * s, center.dy - 28 * s, center.dx + 24 * s, center.dy - 12 * s, center.dx, center.dy + 14 * s)
      ..close();

    canvas.drawPath(path, Paint()..color = color);
  }
}

// ============================================================================
// 10. PLATINUM AURORA: 4-Point Starlight Thumb
// ============================================================================
class _PlatinumStarburstThumbShape extends SliderComponentShape {
  final Color accent;
  final Color secAccent;

  const _PlatinumStarburstThumbShape({required this.accent, required this.secAccent});

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(18, 18);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    const r = 8.5;

    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - r)
      ..close();

    final paint = Paint()
      ..shader = LinearGradient(
        colors: [accent, secAccent],
      ).createShader(Rect.fromCircle(center: center, radius: r));

    canvas.drawPath(path, paint);
  }
}
