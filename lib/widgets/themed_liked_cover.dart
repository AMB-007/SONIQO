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
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Corner ritual marks
          Positioned(
            top: 4,
            left: 4,
            child: Text('⌜', style: TextStyle(color: theme.textSecondary.withAlpha(150), fontSize: 12, fontFamily: 'monospace')),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Text('⌝', style: TextStyle(color: theme.textSecondary.withAlpha(150), fontSize: 12, fontFamily: 'monospace')),
          ),
          Positioned(
            bottom: 4,
            left: 4,
            child: Text('⌞', style: TextStyle(color: theme.textSecondary.withAlpha(150), fontSize: 12, fontFamily: 'monospace')),
          ),
          Positioned(
            bottom: 4,
            right: 4,
            child: Text('⌟', style: TextStyle(color: theme.textSecondary.withAlpha(150), fontSize: 12, fontFamily: 'monospace')),
          ),
          Center(
            child: CustomPaint(
              size: Size(size * 0.50, size * 0.50),
              painter: _HairlineHeartPainter(
                color: theme.textPrimary,
                strokeWidth: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

typedef MonoLikedCover = ThemedLikedCover;

/// 1.5px gothic thorned talisman heart painter.
class _HairlineHeartPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  _HairlineHeartPainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Gothic thorned talisman heart
    final path = Path()
      ..moveTo(w * 0.50, h * 0.28) // Deep V-cleft
      ..lineTo(w * 0.30, h * 0.10) // Left lobe peak
      ..lineTo(w * 0.18, h * 0.22)
      ..lineTo(w * 0.08, h * 0.28) // Lateral thorn 1
      ..lineTo(w * 0.14, h * 0.38)
      ..lineTo(w * 0.04, h * 0.46) // Lateral thorn 2
      ..lineTo(w * 0.16, h * 0.54)
      ..lineTo(w * 0.50, h * 0.92) // Piercing talon base
      ..lineTo(w * 0.84, h * 0.54)
      ..lineTo(w * 0.96, h * 0.46) // Lateral thorn 2 right
      ..lineTo(w * 0.86, h * 0.38)
      ..lineTo(w * 0.92, h * 0.28) // Lateral thorn 1 right
      ..lineTo(w * 0.82, h * 0.22)
      ..lineTo(w * 0.70, h * 0.10) // Right lobe peak
      ..close();

    canvas.drawPath(path, strokePaint);

    // Center ritual diamond eye
    final diamond = Path()
      ..moveTo(w * 0.50, h * 0.44)
      ..lineTo(w * 0.56, h * 0.50)
      ..lineTo(w * 0.50, h * 0.56)
      ..lineTo(w * 0.44, h * 0.50)
      ..close();
    canvas.drawPath(diamond, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _HairlineHeartPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
