import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Specular sheen highlight that sweeps across album covers and vinyl discs.
/// Respects 'Reduce effects' and disableAnimations.
class TiltSheenLayer extends StatefulWidget {
  final Widget child;
  final bool reduceEffects;
  final BorderRadius? borderRadius;
  final double intensity;

  const TiltSheenLayer({
    super.key,
    required this.child,
    this.reduceEffects = false,
    this.borderRadius,
    this.intensity = 0.16,
  });

  @override
  State<TiltSheenLayer> createState() => _TiltSheenLayerState();
}

class _TiltSheenLayerState extends State<TiltSheenLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );

    if (!widget.reduceEffects) {
      _animController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(TiltSheenLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceEffects != oldWidget.reduceEffects) {
      if (widget.reduceEffects) {
        _animController.stop();
      } else {
        _animController.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reduceEffects) {
      return widget.child;
    }

    final br = widget.borderRadius ?? BorderRadius.circular(16);

    return ClipRRect(
      borderRadius: br,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _animController,
              builder: (context, _) {
                // Subtle moving linear specular diagonal sheen
                final offset = (_animController.value * 2.0) - 1.0;
                return IgnorePointer(
                  child: CustomPaint(
                    painter: _SheenPainter(
                      offsetFraction: offset,
                      intensity: widget.intensity,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SheenPainter extends CustomPainter {
  final double offsetFraction;
  final double intensity;

  // Cached paint
  static final Paint _paint = Paint()..isAntiAlias = true;

  _SheenPainter({
    required this.offsetFraction,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gradient = LinearGradient(
      begin: Alignment(-1.5 + offsetFraction, -1.0),
      end: Alignment(0.5 + offsetFraction, 1.0),
      colors: [
        Colors.transparent,
        AppColors.pureWhite.withValues(alpha: intensity * 0.4),
        AppColors.pureWhite.withValues(alpha: intensity),
        AppColors.pureWhite.withValues(alpha: intensity * 0.4),
        Colors.transparent,
      ],
      stops: const [0.0, 0.40, 0.50, 0.60, 1.0],
    );

    _paint.shader = gradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), _paint);
  }

  @override
  bool shouldRepaint(covariant _SheenPainter oldDelegate) {
    return oldDelegate.offsetFraction != offsetFraction || oldDelegate.intensity != intensity;
  }
}
