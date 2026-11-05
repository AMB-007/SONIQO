import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/theme_manager.dart';

/// Themed cover artwork dynamically painted in code for the pinned "Liked Songs" playlist.
/// Conforms to each of the 10 themed worlds with original vector iconography.
class ThemedLikedCover extends StatelessWidget {
  final double size;
  final double borderRadius;

  const ThemedLikedCover({
    super.key,
    this.size = 52,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: theme.surfaceRaised,
          border: Border.all(color: theme.accent.withAlpha(60), width: 1.0),
        ),
        child: CustomPaint(
          painter: _ThemedLikedCoverPainter(theme: theme),
          child: Center(
            child: Icon(
              Icons.favorite_rounded,
              color: theme.accent,
              size: size * 0.44,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemedLikedCoverPainter extends CustomPainter {
  final SoniqoTheme theme;

  _ThemedLikedCoverPainter({required this.theme});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    final linePaint = Paint()..style = PaintingStyle.stroke;

    switch (theme.pack.id) {
      case 'synthwave_80s':
        // Grid lines behind heart
        linePaint
          ..color = theme.accent.withAlpha(35)
          ..strokeWidth = 1.0;
        for (double x = 0; x <= w; x += 10) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), linePaint);
        }
        for (double y = 0; y <= h; y += 10) {
          canvas.drawLine(Offset(0, y), Offset(w, y), linePaint);
        }
        break;

      case 'matrix_hacker':
        // Phosphor corner terminal brackets
        linePaint
          ..color = theme.accent.withAlpha(80)
          ..strokeWidth = 1.2;
        const b = 6.0;
        canvas.drawLine(const Offset(3, 3 + b), const Offset(3, 3), linePaint);
        canvas.drawLine(const Offset(3, 3), const Offset(3 + b, 3), linePaint);
        canvas.drawLine(Offset(w - 3 - b, 3), Offset(w - 3, 3), linePaint);
        canvas.drawLine(Offset(w - 3, 3), Offset(w - 3, 3 + b), linePaint);
        canvas.drawLine(Offset(3, h - 3 - b), Offset(3, h - 3), linePaint);
        canvas.drawLine(Offset(3, h - 3), Offset(3 + b, h - 3), linePaint);
        canvas.drawLine(Offset(w - 3 - b, h - 3), Offset(w - 3, h - 3), linePaint);
        canvas.drawLine(Offset(w - 3, h - 3), Offset(w - 3, h - 3 - b), linePaint);
        break;

      case 'sweetheart_romance':
        // Soft watercolor radial halo
        final haloPaint = Paint()
          ..shader = RadialGradient(
            colors: [
              theme.accent.withAlpha(70),
              theme.surfaceRaised.withAlpha(0),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h));
        canvas.drawCircle(center, w * 0.45, haloPaint);
        break;

      case 'bloodmoon_horror':
        // Runic concentric ring
        linePaint
          ..color = theme.accent.withAlpha(50)
          ..strokeWidth = 1.0;
        canvas.drawCircle(center, w * 0.38, linePaint);
        canvas.drawCircle(center, w * 0.44, linePaint..strokeWidth = 0.5);
        break;

      case 'nordic_frost':
        // Subtle ice cross facets
        linePaint
          ..color = theme.accent.withAlpha(45)
          ..strokeWidth = 0.8;
        canvas.drawLine(Offset(w / 2, 4), Offset(w / 2, h - 4), linePaint);
        canvas.drawLine(Offset(4, h / 2), Offset(w - 4, h / 2), linePaint);
        break;

      case 'deep_ocean':
        // Aquatic ripple circles
        linePaint
          ..color = theme.accent.withAlpha(35)
          ..strokeWidth = 1.0;
        canvas.drawCircle(center, w * 0.25, linePaint);
        canvas.drawCircle(center, w * 0.40, linePaint);
        break;

      case 'midnight_jazz':
        // Warm brass arc
        linePaint
          ..color = theme.accent.withAlpha(40)
          ..strokeWidth = 1.2;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: w * 0.38),
          0,
          math.pi * 1.5,
          false,
          linePaint,
        );
        break;

      case 'obsidian_gold':
      default:
        // Elegant dual gold ring
        linePaint
          ..color = theme.accent.withAlpha(50)
          ..strokeWidth = 1.0;
        canvas.drawCircle(center, w * 0.38, linePaint);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ThemedLikedCoverPainter oldDelegate) {
    return oldDelegate.theme.pack.id != theme.pack.id;
  }
}
