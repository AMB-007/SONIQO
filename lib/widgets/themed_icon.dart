import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Semantic token representing standard player and navigation iconography.
enum SoniqoIcon {
  play,
  pause,
  playCircle,
  pauseCircle,
  next,
  previous,
  shuffle,
  repeat,
  repeatOne,
  favorite,
  favoriteFilled,
  equalizer,
  settings,
  library,
  search,
  playlist,
  album,
  artist,
  folder,
  sleepTimer,
  volume,
  share,
  more,
  back,
  close,
  check,
  home,
  speaker,
  wired,
  bluetooth,
  importMusic,
  mood,
}

/// Unified 1.5px monoline vector icon component for SONIQO MONO.
/// Features sharp geometry, consistent 1.5px hairline strokes, and zero decorative glow.
class ThemedIcon extends StatelessWidget {
  final SoniqoIcon icon;
  final double size;
  final Color? color;
  final bool? glow;
  final String? semanticLabel;

  const ThemedIcon({
    super.key,
    required this.icon,
    this.size = 24.0,
    this.color,
    this.glow,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final resolvedColor = color ?? theme.textPrimary;

    Widget iconWidget;
    if (_hasCustomVector(icon)) {
      iconWidget = SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          size: Size(size, size),
          painter: _MonoVectorIconPainter(
            icon: icon,
            color: resolvedColor,
            strokeWidth: 1.5,
          ),
        ),
      );
    } else {
      iconWidget = Icon(
        _resolveFallbackIcon(icon),
        size: size,
        color: resolvedColor,
      );
    }

    if (semanticLabel != null) {
      return Semantics(
        label: semanticLabel,
        child: iconWidget,
      );
    }

    return iconWidget;
  }

  bool _hasCustomVector(SoniqoIcon icon) {
    switch (icon) {
      case SoniqoIcon.play:
      case SoniqoIcon.pause:
      case SoniqoIcon.playCircle:
      case SoniqoIcon.pauseCircle:
      case SoniqoIcon.next:
      case SoniqoIcon.previous:
      case SoniqoIcon.shuffle:
      case SoniqoIcon.repeat:
      case SoniqoIcon.repeatOne:
      case SoniqoIcon.favorite:
      case SoniqoIcon.favoriteFilled:
      case SoniqoIcon.equalizer:
      case SoniqoIcon.playlist:
        return true;
      default:
        return false;
    }
  }

  IconData _resolveFallbackIcon(SoniqoIcon icon) {
    switch (icon) {
      case SoniqoIcon.home:
        return Icons.home_outlined;
      case SoniqoIcon.library:
        return Icons.library_music_outlined;
      case SoniqoIcon.search:
        return Icons.search;
      case SoniqoIcon.album:
        return Icons.album_outlined;
      case SoniqoIcon.artist:
        return Icons.person_outline;
      case SoniqoIcon.folder:
        return Icons.folder_outlined;
      case SoniqoIcon.settings:
        return Icons.tune;
      case SoniqoIcon.sleepTimer:
        return Icons.bedtime_outlined;
      case SoniqoIcon.volume:
        return Icons.volume_up_outlined;
      case SoniqoIcon.share:
        return Icons.share_outlined;
      case SoniqoIcon.more:
        return Icons.more_vert;
      case SoniqoIcon.back:
        return Icons.arrow_back;
      case SoniqoIcon.close:
        return Icons.close;
      case SoniqoIcon.check:
        return Icons.check;
      case SoniqoIcon.speaker:
        return Icons.speaker_outlined;
      case SoniqoIcon.wired:
        return Icons.headphones_outlined;
      case SoniqoIcon.bluetooth:
        return Icons.bluetooth_audio;
      case SoniqoIcon.importMusic:
        return Icons.drive_folder_upload_outlined;
      case SoniqoIcon.mood:
        return Icons.auto_awesome;
      default:
        return Icons.circle;
    }
  }
}

typedef MonoIcon = ThemedIcon;

/// Accessible button wrapping [ThemedIcon] ensuring at least a 48x48dp touch target.
class ThemedIconButton extends StatelessWidget {
  final SoniqoIcon icon;
  final VoidCallback? onPressed;
  final double size;
  final Color? color;
  final String? tooltip;
  final bool isSelected;
  final bool showIndicatorDot;

  const ThemedIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = 22.0,
    this.color,
    this.tooltip,
    this.isSelected = false,
    this.showIndicatorDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final resolvedColor = color ?? (isSelected ? theme.inverse : theme.textSecondary);

    return InkWell(
      onTap: onPressed,
      splashFactory: NoSplash.splashFactory,
      highlightColor: theme.inverse.withAlpha(25),
      child: Container(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ThemedIcon(
              icon: icon,
              size: size,
              color: resolvedColor,
              semanticLabel: tooltip,
            ),
            if (showIndicatorDot && isSelected) ...[
              const SizedBox(height: 3),
              Container(
                width: 3,
                height: 3,
                color: resolvedColor,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Original 1.5px monoline vector icon painter for transport & key controls.
class _MonoVectorIconPainter extends CustomPainter {
  final SoniqoIcon icon;
  final Color color;
  final double strokeWidth;

  _MonoVectorIconPainter({
    required this.icon,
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

    switch (icon) {
      case SoniqoIcon.play:
        // Gothic occult ritual dagger blade with indented talon back
        final path = Path()
          ..moveTo(w * 0.22, h * 0.16)
          ..lineTo(w * 0.82, h * 0.50)
          ..lineTo(w * 0.22, h * 0.84)
          ..lineTo(w * 0.34, h * 0.50)
          ..close();
        canvas.drawPath(path, fillPaint);
        break;

      case SoniqoIcon.pause:
        // Dual gothic bone monoliths with ritual stepped notches
        final m1 = Path()
          ..moveTo(w * 0.24, h * 0.18)
          ..lineTo(w * 0.40, h * 0.18)
          ..lineTo(w * 0.44, h * 0.24)
          ..lineTo(w * 0.44, h * 0.76)
          ..lineTo(w * 0.40, h * 0.82)
          ..lineTo(w * 0.24, h * 0.82)
          ..lineTo(w * 0.20, h * 0.76)
          ..lineTo(w * 0.20, h * 0.24)
          ..close();
        canvas.drawPath(m1, fillPaint);

        final m2 = Path()
          ..moveTo(w * 0.60, h * 0.18)
          ..lineTo(w * 0.76, h * 0.18)
          ..lineTo(w * 0.80, h * 0.24)
          ..lineTo(w * 0.80, h * 0.76)
          ..lineTo(w * 0.76, h * 0.82)
          ..lineTo(w * 0.60, h * 0.82)
          ..lineTo(w * 0.56, h * 0.76)
          ..lineTo(w * 0.56, h * 0.24)
          ..close();
        canvas.drawPath(m2, fillPaint);
        break;

      case SoniqoIcon.playCircle:
        // Occult ritual circle with cardinal bone notches and ritual blade
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.46, strokePaint);
        canvas.drawLine(Offset(w / 2, 0), Offset(w / 2, h * 0.08), strokePaint);
        canvas.drawLine(Offset(w / 2, h * 0.92), Offset(w / 2, h), strokePaint);
        canvas.drawLine(Offset(0, h / 2), Offset(w * 0.08, h / 2), strokePaint);
        canvas.drawLine(Offset(w * 0.92, h / 2), Offset(w, h / 2), strokePaint);
        final playPath = Path()
          ..moveTo(w * 0.36, h * 0.26)
          ..lineTo(w * 0.74, h * 0.50)
          ..lineTo(w * 0.36, h * 0.74)
          ..lineTo(w * 0.44, h * 0.50)
          ..close();
        canvas.drawPath(playPath, fillPaint);
        break;

      case SoniqoIcon.pauseCircle:
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.46, strokePaint);
        canvas.drawLine(Offset(w / 2, 0), Offset(w / 2, h * 0.08), strokePaint);
        canvas.drawLine(Offset(w / 2, h * 0.92), Offset(w / 2, h), strokePaint);
        canvas.drawLine(Offset(0, h / 2), Offset(w * 0.08, h / 2), strokePaint);
        canvas.drawLine(Offset(w * 0.92, h / 2), Offset(w, h / 2), strokePaint);
        final barW = (w * 0.10).clamp(2.0, 3.5);
        canvas.drawRect(Rect.fromLTWH(w * 0.36, h * 0.30, barW, h * 0.40), fillPaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.54, h * 0.30, barW, h * 0.40), fillPaint);
        break;

      case SoniqoIcon.next:
        // Spiked gothic ritual lance with barbed stop-pin
        final path = Path()
          ..moveTo(w * 0.18, h * 0.18)
          ..lineTo(w * 0.64, h * 0.50)
          ..lineTo(w * 0.18, h * 0.82)
          ..lineTo(w * 0.28, h * 0.50)
          ..close();
        canvas.drawPath(path, fillPaint);
        final bar = Path()
          ..moveTo(w * 0.72, h * 0.16)
          ..lineTo(w * 0.80, h * 0.22)
          ..lineTo(w * 0.80, h * 0.78)
          ..lineTo(w * 0.72, h * 0.84)
          ..close();
        canvas.drawPath(bar, fillPaint);
        break;

      case SoniqoIcon.previous:
        // Inverted spiked gothic ritual lance
        final bar = Path()
          ..moveTo(w * 0.28, h * 0.16)
          ..lineTo(w * 0.20, h * 0.22)
          ..lineTo(w * 0.20, h * 0.78)
          ..lineTo(w * 0.28, h * 0.84)
          ..close();
        canvas.drawPath(bar, fillPaint);
        final path = Path()
          ..moveTo(w * 0.82, h * 0.18)
          ..lineTo(w * 0.36, h * 0.50)
          ..lineTo(w * 0.82, h * 0.82)
          ..lineTo(w * 0.72, h * 0.50)
          ..close();
        canvas.drawPath(path, fillPaint);
        break;

      case SoniqoIcon.shuffle:
        // Crossed cursed scythe blades with hooked razor tips
        final scythe1 = Path()
          ..moveTo(w * 0.16, h * 0.30)
          ..lineTo(w * 0.42, h * 0.30)
          ..lineTo(w * 0.62, h * 0.72)
          ..lineTo(w * 0.84, h * 0.72);
        canvas.drawPath(scythe1, strokePaint);
        // Barbed hooked blade 1
        canvas.drawLine(Offset(w * 0.70, h * 0.58), Offset(w * 0.84, h * 0.72), strokePaint);
        canvas.drawLine(Offset(w * 0.70, h * 0.86), Offset(w * 0.84, h * 0.72), strokePaint);
        canvas.drawLine(Offset(w * 0.84, h * 0.72), Offset(w * 0.76, h * 0.72), strokePaint);

        final scythe2 = Path()
          ..moveTo(w * 0.16, h * 0.72)
          ..lineTo(w * 0.42, h * 0.72)
          ..lineTo(w * 0.49, h * 0.56);
        canvas.drawPath(scythe2, strokePaint);

        final scythe3 = Path()
          ..moveTo(w * 0.55, h * 0.44)
          ..lineTo(w * 0.62, h * 0.28)
          ..lineTo(w * 0.84, h * 0.28);
        canvas.drawPath(scythe3, strokePaint);
        // Barbed hooked blade 2
        canvas.drawLine(Offset(w * 0.70, h * 0.14), Offset(w * 0.84, h * 0.28), strokePaint);
        canvas.drawLine(Offset(w * 0.70, h * 0.42), Offset(w * 0.84, h * 0.28), strokePaint);
        break;

      case SoniqoIcon.repeat:
      case SoniqoIcon.repeatOne:
        // Gothic ouroboros cyclical loop with razor corner barbs
        final loopPath = Path()
          ..moveTo(w * 0.20, h * 0.46)
          ..lineTo(w * 0.20, h * 0.28)
          ..lineTo(w * 0.80, h * 0.28)
          ..lineTo(w * 0.80, h * 0.46);
        canvas.drawPath(loopPath, strokePaint);
        // Barbed fang top-right
        canvas.drawLine(Offset(w * 0.68, h * 0.36), Offset(w * 0.80, h * 0.46), strokePaint);
        canvas.drawLine(Offset(w * 0.92, h * 0.36), Offset(w * 0.80, h * 0.46), strokePaint);

        final loopPathBottom = Path()
          ..moveTo(w * 0.80, h * 0.54)
          ..lineTo(w * 0.80, h * 0.72)
          ..lineTo(w * 0.20, h * 0.72)
          ..lineTo(w * 0.20, h * 0.54);
        canvas.drawPath(loopPathBottom, strokePaint);
        // Barbed fang bottom-left
        canvas.drawLine(Offset(w * 0.08, h * 0.64), Offset(w * 0.20, h * 0.54), strokePaint);
        canvas.drawLine(Offset(w * 0.32, h * 0.64), Offset(w * 0.20, h * 0.54), strokePaint);

        if (icon == SoniqoIcon.repeatOne) {
          final textPainter = TextPainter(
            text: TextSpan(
              text: '1',
              style: TextStyle(
                fontFamily: AppTypography.monoFont,
                fontSize: size.width * 0.42,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          textPainter.paint(
            canvas,
            Offset((w - textPainter.width) / 2, (h - textPainter.height) / 2),
          );
        }
        break;

      case SoniqoIcon.favorite:
        // Gothic thorned talisman heart outline
        final path = Path()
          ..moveTo(w * 0.50, h * 0.86)
          ..lineTo(w * 0.12, h * 0.48)
          ..cubicTo(w * 0.02, h * 0.34, w * 0.05, h * 0.12, w * 0.26, h * 0.08)
          ..cubicTo(w * 0.38, h * 0.06, w * 0.46, h * 0.14, w * 0.50, h * 0.22)
          ..cubicTo(w * 0.54, h * 0.14, w * 0.62, h * 0.06, w * 0.74, h * 0.08)
          ..cubicTo(w * 0.95, h * 0.12, w * 0.98, h * 0.34, w * 0.88, h * 0.48)
          ..lineTo(w * 0.50, h * 0.86)
          ..close();
        canvas.drawPath(path, strokePaint);
        // Spiked inner talisman cleft
        canvas.drawLine(Offset(w * 0.50, h * 0.22), Offset(w * 0.50, h * 0.38), strokePaint);
        break;

      case SoniqoIcon.favoriteFilled:
        // Gothic thorned talisman heart filled
        final path = Path()
          ..moveTo(w * 0.50, h * 0.86)
          ..lineTo(w * 0.12, h * 0.48)
          ..cubicTo(w * 0.02, h * 0.34, w * 0.05, h * 0.12, w * 0.26, h * 0.08)
          ..cubicTo(w * 0.38, h * 0.06, w * 0.46, h * 0.14, w * 0.50, h * 0.22)
          ..cubicTo(w * 0.54, h * 0.14, w * 0.62, h * 0.06, w * 0.74, h * 0.08)
          ..cubicTo(w * 0.95, h * 0.12, w * 0.98, h * 0.34, w * 0.88, h * 0.48)
          ..lineTo(w * 0.50, h * 0.86)
          ..close();
        canvas.drawPath(path, fillPaint);
        break;

      case SoniqoIcon.equalizer:
        // Skeletal frequency staves with sharp diamond tuning daggers
        canvas.drawLine(Offset(w * 0.25, h * 0.16), Offset(w * 0.25, h * 0.84), strokePaint);
        final d1 = Path()
          ..moveTo(w * 0.25, h * 0.34)
          ..lineTo(w * 0.33, h * 0.40)
          ..lineTo(w * 0.25, h * 0.46)
          ..lineTo(w * 0.17, h * 0.40)
          ..close();
        canvas.drawPath(d1, fillPaint);

        canvas.drawLine(Offset(w * 0.50, h * 0.16), Offset(w * 0.50, h * 0.84), strokePaint);
        final d2 = Path()
          ..moveTo(w * 0.50, h * 0.54)
          ..lineTo(w * 0.58, h * 0.60)
          ..lineTo(w * 0.50, h * 0.66)
          ..lineTo(w * 0.42, h * 0.60)
          ..close();
        canvas.drawPath(d2, fillPaint);

        canvas.drawLine(Offset(w * 0.75, h * 0.16), Offset(w * 0.75, h * 0.84), strokePaint);
        final d3 = Path()
          ..moveTo(w * 0.75, h * 0.26)
          ..lineTo(w * 0.83, h * 0.32)
          ..lineTo(w * 0.75, h * 0.38)
          ..lineTo(w * 0.67, h * 0.32)
          ..close();
        canvas.drawPath(d3, fillPaint);
        break;

      case SoniqoIcon.playlist:
        // 3 horizontal hairline rows with note glyph
        canvas.drawLine(Offset(w * 0.18, h * 0.30), Offset(w * 0.60, h * 0.30), strokePaint);
        canvas.drawLine(Offset(w * 0.18, h * 0.50), Offset(w * 0.60, h * 0.50), strokePaint);
        canvas.drawLine(Offset(w * 0.18, h * 0.70), Offset(w * 0.48, h * 0.70), strokePaint);
        // Note flag
        canvas.drawLine(Offset(w * 0.76, h * 0.70), Offset(w * 0.76, h * 0.42), strokePaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.66, h * 0.64, 5, 4), fillPaint);
        canvas.drawLine(Offset(w * 0.76, h * 0.42), Offset(w * 0.86, h * 0.38), strokePaint);
        break;

      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MonoVectorIconPainter oldDelegate) =>
      oldDelegate.icon != icon || oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
