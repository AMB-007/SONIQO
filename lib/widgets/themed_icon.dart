import 'dart:math' as math;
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
  queue,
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
      case SoniqoIcon.queue:
      case SoniqoIcon.home:
      case SoniqoIcon.library:
      case SoniqoIcon.search:
      case SoniqoIcon.settings:
      case SoniqoIcon.album:
      case SoniqoIcon.artist:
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
      case SoniqoIcon.playlist:
        return Icons.queue_music_outlined;
      case SoniqoIcon.queue:
        return Icons.queue_music_outlined;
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
        // Solid right-pointing triangle, optically centered
        final path = Path()
          ..moveTo(w * 0.28, h * 0.20)
          ..lineTo(w * 0.78, h * 0.50)
          ..lineTo(w * 0.28, h * 0.80)
          ..close();
        canvas.drawPath(path, fillPaint);
        break;

      case SoniqoIcon.pause:
        // Two clean vertical bars, equal width, crisp gap
        final barW = w * 0.18;
        final barH = h * 0.60;
        final barY = h * 0.20;
        canvas.drawRect(Rect.fromLTWH(w * 0.24, barY, barW, barH), fillPaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.58, barY, barW, barH), fillPaint);
        break;

      case SoniqoIcon.playCircle:
        // Single circle outline with solid right-pointing triangle inside
        final cx = w / 2;
        final cy = h / 2;
        final r = w * 0.44;
        canvas.drawCircle(Offset(cx, cy), r, strokePaint);
        final playPath = Path()
          ..moveTo(w * 0.38, h * 0.30)
          ..lineTo(w * 0.70, h * 0.50)
          ..lineTo(w * 0.38, h * 0.70)
          ..close();
        canvas.drawPath(playPath, fillPaint);
        break;

      case SoniqoIcon.pauseCircle:
        // Single circle outline with two clean vertical bars inside
        final cx = w / 2;
        final cy = h / 2;
        final r = w * 0.44;
        canvas.drawCircle(Offset(cx, cy), r, strokePaint);
        final barW = w * 0.11;
        final barH = h * 0.38;
        final barY = h * 0.31;
        canvas.drawRect(Rect.fromLTWH(w * 0.36, barY, barW, barH), fillPaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.53, barY, barW, barH), fillPaint);
        break;

      case SoniqoIcon.next:
        // Clean right-pointing triangle + vertical bar
        final path = Path()
          ..moveTo(w * 0.22, h * 0.22)
          ..lineTo(w * 0.62, h * 0.50)
          ..lineTo(w * 0.22, h * 0.78)
          ..close();
        canvas.drawPath(path, fillPaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.70, h * 0.22, w * 0.10, h * 0.56), fillPaint);
        break;

      case SoniqoIcon.previous:
        // Vertical bar + clean left-pointing triangle
        canvas.drawRect(Rect.fromLTWH(w * 0.20, h * 0.22, w * 0.10, h * 0.56), fillPaint);
        final path = Path()
          ..moveTo(w * 0.78, h * 0.22)
          ..lineTo(w * 0.38, h * 0.50)
          ..lineTo(w * 0.78, h * 0.78)
          ..close();
        canvas.drawPath(path, fillPaint);
        break;

      case SoniqoIcon.shuffle:
        // Two crossed arrows with clean arrowheads
        final arrow1 = Path()
          ..moveTo(w * 0.16, h * 0.74)
          ..lineTo(w * 0.36, h * 0.74)
          ..lineTo(w * 0.64, h * 0.26)
          ..lineTo(w * 0.80, h * 0.26);
        canvas.drawPath(arrow1, strokePaint);

        // Arrowhead 1 (top-right)
        final head1 = Path()
          ..moveTo(w * 0.66, h * 0.15)
          ..lineTo(w * 0.84, h * 0.26)
          ..lineTo(w * 0.66, h * 0.37);
        canvas.drawPath(head1, strokePaint);

        // Arrow 2 (bottom-left to top-center, break, bottom-right)
        final arrow2a = Path()
          ..moveTo(w * 0.16, h * 0.26)
          ..lineTo(w * 0.36, h * 0.26)
          ..lineTo(w * 0.45, h * 0.42);
        canvas.drawPath(arrow2a, strokePaint);

        final arrow2b = Path()
          ..moveTo(w * 0.55, h * 0.58)
          ..lineTo(w * 0.64, h * 0.74)
          ..lineTo(w * 0.80, h * 0.74);
        canvas.drawPath(arrow2b, strokePaint);

        // Arrowhead 2 (bottom-right)
        final head2 = Path()
          ..moveTo(w * 0.66, h * 0.63)
          ..lineTo(w * 0.84, h * 0.74)
          ..lineTo(w * 0.66, h * 0.85);
        canvas.drawPath(head2, strokePaint);
        break;

      case SoniqoIcon.repeat:
      case SoniqoIcon.repeatOne:
        // Rectangular looped arrows
        final topLoop = Path()
          ..moveTo(w * 0.24, h * 0.50)
          ..lineTo(w * 0.24, h * 0.28)
          ..lineTo(w * 0.76, h * 0.28);
        canvas.drawPath(topLoop, strokePaint);

        final topHead = Path()
          ..moveTo(w * 0.64, h * 0.17)
          ..lineTo(w * 0.80, h * 0.28)
          ..lineTo(w * 0.64, h * 0.39);
        canvas.drawPath(topHead, strokePaint);

        final bottomLoop = Path()
          ..moveTo(w * 0.76, h * 0.50)
          ..lineTo(w * 0.76, h * 0.72)
          ..lineTo(w * 0.24, h * 0.72);
        canvas.drawPath(bottomLoop, strokePaint);

        final bottomHead = Path()
          ..moveTo(w * 0.36, h * 0.61)
          ..lineTo(w * 0.20, h * 0.72)
          ..lineTo(w * 0.36, h * 0.83);
        canvas.drawPath(bottomHead, strokePaint);

        if (icon == SoniqoIcon.repeatOne) {
          final onePath = Path()
            ..moveTo(w * 0.44, h * 0.44)
            ..lineTo(w * 0.51, h * 0.38)
            ..lineTo(w * 0.51, h * 0.62);
          canvas.drawPath(onePath, strokePaint);
          canvas.drawLine(Offset(w * 0.43, h * 0.62), Offset(w * 0.59, h * 0.62), strokePaint);
        }
        break;

      case SoniqoIcon.favorite:
      case SoniqoIcon.favoriteFilled:
        // Clean symmetrical heart
        final path = Path()
          ..moveTo(w * 0.50, h * 0.32)
          ..cubicTo(w * 0.44, h * 0.18, w * 0.18, h * 0.18, w * 0.18, h * 0.44)
          ..cubicTo(w * 0.18, h * 0.62, w * 0.38, h * 0.76, w * 0.50, h * 0.88)
          ..cubicTo(w * 0.62, h * 0.76, w * 0.82, h * 0.62, w * 0.82, h * 0.44)
          ..cubicTo(w * 0.82, h * 0.18, w * 0.56, h * 0.18, w * 0.50, h * 0.32)
          ..close();
        if (icon == SoniqoIcon.favoriteFilled) {
          canvas.drawPath(path, fillPaint);
        } else {
          canvas.drawPath(path, strokePaint);
        }
        break;

      case SoniqoIcon.equalizer:
        // 3 vertical sliders with horizontal thumb blocks (60%, 20%, 80%)
        final topY = h * 0.16;
        final bottomY = h * 0.84;
        final thumbW = w * 0.22;
        final thumbH = h * 0.14;

        final tracks = [
          (x: w * 0.24, thumbY: h * 0.60),
          (x: w * 0.50, thumbY: h * 0.24),
          (x: w * 0.76, thumbY: h * 0.80),
        ];

        for (final track in tracks) {
          canvas.drawLine(Offset(track.x, topY), Offset(track.x, bottomY), strokePaint);

          final thumbRect = Rect.fromCenter(
            center: Offset(track.x, track.thumbY),
            width: thumbW,
            height: thumbH,
          );
          canvas.drawRect(thumbRect, fillPaint);
        }
        break;

      case SoniqoIcon.playlist:
        // 3 horizontal lines with note badge
        canvas.drawLine(Offset(w * 0.16, h * 0.28), Offset(w * 0.58, h * 0.28), strokePaint);
        canvas.drawLine(Offset(w * 0.16, h * 0.50), Offset(w * 0.50, h * 0.50), strokePaint);
        canvas.drawLine(Offset(w * 0.16, h * 0.72), Offset(w * 0.42, h * 0.72), strokePaint);

        // Music note badge on right
        final stemX = w * 0.76;
        canvas.drawLine(Offset(stemX, h * 0.30), Offset(stemX, h * 0.68), strokePaint);
        canvas.drawLine(Offset(stemX, h * 0.30), Offset(w * 0.88, h * 0.38), strokePaint);
        canvas.drawCircle(Offset(stemX - 2.5, h * 0.68), 3.0, fillPaint);
        break;

      case SoniqoIcon.queue:
        // 3 horizontal lines with small play triangle
        canvas.drawLine(Offset(w * 0.16, h * 0.28), Offset(w * 0.56, h * 0.28), strokePaint);
        canvas.drawLine(Offset(w * 0.16, h * 0.50), Offset(w * 0.50, h * 0.50), strokePaint);
        canvas.drawLine(Offset(w * 0.16, h * 0.72), Offset(w * 0.50, h * 0.72), strokePaint);

        // Small play triangle on right
        final playTri = Path()
          ..moveTo(w * 0.64, h * 0.36)
          ..lineTo(w * 0.86, h * 0.50)
          ..lineTo(w * 0.64, h * 0.64)
          ..close();
        canvas.drawPath(playTri, fillPaint);
        break;

      case SoniqoIcon.home:
        // Clean house outline
        final roof = Path()
          ..moveTo(w * 0.16, h * 0.46)
          ..lineTo(w * 0.50, h * 0.16)
          ..lineTo(w * 0.84, h * 0.46);
        canvas.drawPath(roof, strokePaint);

        final walls = Path()
          ..moveTo(w * 0.25, h * 0.42)
          ..lineTo(w * 0.25, h * 0.82)
          ..lineTo(w * 0.42, h * 0.82)
          ..lineTo(w * 0.42, h * 0.58)
          ..lineTo(w * 0.58, h * 0.58)
          ..lineTo(w * 0.58, h * 0.82)
          ..lineTo(w * 0.75, h * 0.82)
          ..lineTo(w * 0.75, h * 0.42);
        canvas.drawPath(walls, strokePaint);
        break;

      case SoniqoIcon.library:
        // Stacked albums / records
        final backSleeve = Path()
          ..moveTo(w * 0.18, h * 0.32)
          ..lineTo(w * 0.18, h * 0.18)
          ..lineTo(w * 0.72, h * 0.18);
        canvas.drawPath(backSleeve, strokePaint);

        final frontRect = Rect.fromLTWH(w * 0.26, h * 0.26, w * 0.58, h * 0.58);
        canvas.drawRect(frontRect, strokePaint);

        final cx = w * 0.55;
        final cy = h * 0.55;
        canvas.drawCircle(Offset(cx, cy), w * 0.16, strokePaint);
        canvas.drawCircle(Offset(cx, cy), 2.0, fillPaint);
        break;

      case SoniqoIcon.search:
        // Classic 45-degree magnifying glass
        final cx = w * 0.42;
        final cy = h * 0.42;
        final r = w * 0.25;
        canvas.drawCircle(Offset(cx, cy), r, strokePaint);

        final handlePaint = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth * 1.3
          ..strokeCap = StrokeCap.square;
        canvas.drawLine(
          Offset(w * 0.60, h * 0.60),
          Offset(w * 0.82, h * 0.82),
          handlePaint,
        );
        break;

      case SoniqoIcon.settings:
        // Clean gear: center hole + 8 radial gear teeth
        final cx = w / 2;
        final cy = h / 2;
        final innerR = w * 0.18;
        final outerR = w * 0.38;
        canvas.drawCircle(Offset(cx, cy), innerR, strokePaint);
        for (int i = 0; i < 8; i++) {
          final angle = i * (math.pi / 4);
          final p1 = Offset(cx + math.cos(angle) * innerR, cy + math.sin(angle) * innerR);
          final p2 = Offset(cx + math.cos(angle) * outerR, cy + math.sin(angle) * outerR);
          canvas.drawLine(p1, p2, strokePaint);
        }
        break;

      case SoniqoIcon.album:
        // Clean vinyl disc
        final cx = w / 2;
        final cy = h / 2;
        canvas.drawCircle(Offset(cx, cy), w * 0.42, strokePaint);
        canvas.drawCircle(Offset(cx, cy), w * 0.18, strokePaint);
        canvas.drawCircle(Offset(cx, cy), 2.5, fillPaint);
        break;

      case SoniqoIcon.artist:
        // Clean person silhouette
        canvas.drawCircle(Offset(w * 0.50, h * 0.32), w * 0.16, strokePaint);
        final body = Path()
          ..moveTo(w * 0.22, h * 0.82)
          ..quadraticBezierTo(w * 0.26, h * 0.58, w * 0.50, h * 0.58)
          ..quadraticBezierTo(w * 0.74, h * 0.58, w * 0.78, h * 0.82);
        canvas.drawPath(body, strokePaint);
        break;

      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MonoVectorIconPainter oldDelegate) =>
      oldDelegate.icon != icon || oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
