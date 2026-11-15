import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Minimalist monochrome cover artwork for the pinned "Liked Songs" playlist.
/// Features a crisp hairline heart glyph on a sharp black/white square container.
class ThemedLikedCover extends StatelessWidget {
  final double size;
  final double borderRadius;

  const ThemedLikedCover({
    super.key,
    this.size = 52,
    this.borderRadius = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.surfaceRaised,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: theme.border, width: 1.0),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.44, size * 0.44),
          painter: _HairlineHeartPainter(
            color: theme.textPrimary,
            strokeWidth: 1.5,
          ),
        ),
      ),
    );
  }
}

typedef MonoLikedCover = ThemedLikedCover;

/// 1.5px monoline vector heart glyph painter.
class _HairlineHeartPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  _HairlineHeartPainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.5, h * 0.82)
      ..cubicTo(w * 0.12, h * 0.52, 0.0, h * 0.32, 0.0, h * 0.22)
      ..cubicTo(0.0, h * 0.08, w * 0.18, 0.0, w * 0.34, 0.0)
      ..cubicTo(w * 0.42, 0.0, w * 0.47, h * 0.08, w * 0.5, h * 0.15)
      ..cubicTo(w * 0.53, h * 0.08, w * 0.58, 0.0, w * 0.66, 0.0)
      ..cubicTo(w * 0.82, 0.0, w, h * 0.08, w, h * 0.22)
      ..cubicTo(w, h * 0.32, w * 0.88, h * 0.52, w * 0.5, h * 0.82)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HairlineHeartPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
