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
        // Razor-sharp gothic occult ritual dagger / curved talon blade
        final path = Path()
          ..moveTo(w * 0.20, h * 0.14) // Top hilt barb
          ..lineTo(w * 0.32, h * 0.28)
          ..lineTo(w * 0.26, h * 0.34) // Spine notch
          ..lineTo(w * 0.88, h * 0.50) // Razor piercing tip
          ..lineTo(w * 0.26, h * 0.66)
          ..lineTo(w * 0.32, h * 0.72) // Bottom spine notch
          ..lineTo(w * 0.20, h * 0.86) // Bottom hilt barb
          ..lineTo(w * 0.30, h * 0.50) // Inward hilt cleft
          ..close();
        canvas.drawPath(path, fillPaint);
        break;

      case SoniqoIcon.pause:
        // Dual stepped gothic bone monoliths / ritual sacrificial obelisks
        final colW = (w * 0.18).clamp(3.0, 7.0);
        // Left monolith
        final leftPath = Path()
          ..moveTo(w * 0.20, h * 0.84)
          ..lineTo(w * 0.20 + colW, h * 0.84)
          ..lineTo(w * 0.20 + colW, h * 0.54)
          ..lineTo(w * 0.20 + colW + 2, h * 0.50)
          ..lineTo(w * 0.20 + colW, h * 0.46)
          ..lineTo(w * 0.20 + colW, h * 0.24)
          ..lineTo(w * 0.20 + colW * 0.5, h * 0.14) // Sharp pinnacle spike
          ..lineTo(w * 0.20, h * 0.24)
          ..close();
        canvas.drawPath(leftPath, fillPaint);

        // Right monolith
        final rightX = w * 0.62;
        final rightPath = Path()
          ..moveTo(rightX, h * 0.84)
          ..lineTo(rightX + colW, h * 0.84)
          ..lineTo(rightX + colW, h * 0.24)
          ..lineTo(rightX + colW * 0.5, h * 0.14) // Sharp pinnacle spike
          ..lineTo(rightX, h * 0.24)
          ..lineTo(rightX, h * 0.46)
          ..lineTo(rightX - 2, h * 0.50)
          ..lineTo(rightX, h * 0.54)
          ..close();
        canvas.drawPath(rightPath, fillPaint);
        break;

      case SoniqoIcon.playCircle:
        // Occult ritual ring with cardinal bone thorns + center ritual blade
        final cx = w / 2;
        final cy = h / 2;
        final r = w * 0.44;
        canvas.drawCircle(Offset(cx, cy), r, strokePaint);
        // 4 Cardinal ritual thorns
        canvas.drawLine(Offset(cx, cy - r - 3), Offset(cx, cy - r + 3), strokePaint);
        canvas.drawLine(Offset(cx, cy + r - 3), Offset(cx, cy + r + 3), strokePaint);
        canvas.drawLine(Offset(cx - r - 3, cy), Offset(cx - r + 3, cy), strokePaint);
        canvas.drawLine(Offset(cx + r - 3, cy), Offset(cx + r + 3, cy), strokePaint);

        // Scaled ritual dagger blade in center
        final playPath = Path()
          ..moveTo(w * 0.38, h * 0.32)
          ..lineTo(w * 0.44, h * 0.38)
          ..lineTo(w * 0.72, h * 0.50)
          ..lineTo(w * 0.44, h * 0.62)
          ..lineTo(w * 0.38, h * 0.68)
          ..lineTo(w * 0.42, h * 0.50)
          ..close();
        canvas.drawPath(playPath, fillPaint);
        break;

      case SoniqoIcon.pauseCircle:
        // Occult ritual ring with cardinal bone thorns + center dual monoliths
        final cx = w / 2;
        final cy = h / 2;
        final r = w * 0.44;
        canvas.drawCircle(Offset(cx, cy), r, strokePaint);
        canvas.drawLine(Offset(cx, cy - r - 3), Offset(cx, cy - r + 3), strokePaint);
        canvas.drawLine(Offset(cx, cy + r - 3), Offset(cx, cy + r + 3), strokePaint);
        canvas.drawLine(Offset(cx - r - 3, cy), Offset(cx - r + 3, cy), strokePaint);
        canvas.drawLine(Offset(cx + r - 3, cy), Offset(cx + r + 3, cy), strokePaint);

        final barW = (w * 0.12).clamp(2.0, 4.0);
        canvas.drawRect(Rect.fromLTWH(w * 0.36, h * 0.34, barW, h * 0.32), fillPaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.52, h * 0.34, barW, h * 0.32), fillPaint);
        break;

      case SoniqoIcon.next:
        // Barbed ritual lance & double-barbed stop stela
        final lancePath = Path()
          ..moveTo(w * 0.16, h * 0.18)
          ..lineTo(w * 0.24, h * 0.30)
          ..lineTo(w * 0.18, h * 0.36)
          ..lineTo(w * 0.64, h * 0.50) // Piercing tip
          ..lineTo(w * 0.18, h * 0.64)
          ..lineTo(w * 0.24, h * 0.70)
          ..lineTo(w * 0.16, h * 0.82)
          ..lineTo(w * 0.26, h * 0.50)
          ..close();
        canvas.drawPath(lancePath, fillPaint);

        // Double-spiked ritual stop stela
        final stelaPath = Path()
          ..moveTo(w * 0.75, h * 0.12) // Top spike
          ..lineTo(w * 0.83, h * 0.20)
          ..lineTo(w * 0.83, h * 0.80)
          ..lineTo(w * 0.75, h * 0.88) // Bottom spike
          ..lineTo(w * 0.67, h * 0.80)
          ..lineTo(w * 0.67, h * 0.20)
          ..close();
        canvas.drawPath(stelaPath, fillPaint);
        break;

      case SoniqoIcon.previous:
        // Mirrored double-spiked stop stela + barbed ritual lance
        final stelaPath = Path()
          ..moveTo(w * 0.25, h * 0.12) // Top spike
          ..lineTo(w * 0.33, h * 0.20)
          ..lineTo(w * 0.33, h * 0.80)
          ..lineTo(w * 0.25, h * 0.88) // Bottom spike
          ..lineTo(w * 0.17, h * 0.80)
          ..lineTo(w * 0.17, h * 0.20)
          ..close();
        canvas.drawPath(stelaPath, fillPaint);

        final lancePath = Path()
          ..moveTo(w * 0.84, h * 0.18)
          ..lineTo(w * 0.76, h * 0.30)
          ..lineTo(w * 0.82, h * 0.36)
          ..lineTo(w * 0.36, h * 0.50) // Piercing tip
          ..lineTo(w * 0.82, h * 0.64)
          ..lineTo(w * 0.76, h * 0.70)
          ..lineTo(w * 0.84, h * 0.82)
          ..lineTo(w * 0.74, h * 0.50)
          ..close();
        canvas.drawPath(lancePath, fillPaint);
        break;

      case SoniqoIcon.shuffle:
        // Intersecting cursed scythe blades with hooked sickle tips
        final scythe1 = Path()
          ..moveTo(w * 0.14, h * 0.24)
          ..lineTo(w * 0.38, h * 0.24)
          ..lineTo(w * 0.62, h * 0.74)
          ..lineTo(w * 0.76, h * 0.74);
        canvas.drawPath(scythe1, strokePaint);

        // Hooked scythe blade 1
        final hook1 = Path()
          ..moveTo(w * 0.72, h * 0.86)
          ..lineTo(w * 0.88, h * 0.74)
          ..lineTo(w * 0.82, h * 0.60)
          ..lineTo(w * 0.76, h * 0.74)
          ..close();
        canvas.drawPath(hook1, fillPaint);

        // Scythe 2
        final scythe2 = Path()
          ..moveTo(w * 0.14, h * 0.74)
          ..lineTo(w * 0.38, h * 0.74)
          ..lineTo(w * 0.47, h * 0.56);
        canvas.drawPath(scythe2, strokePaint);

        final scythe2b = Path()
          ..moveTo(w * 0.53, h * 0.44)
          ..lineTo(w * 0.62, h * 0.26)
          ..lineTo(w * 0.76, h * 0.26);
        canvas.drawPath(scythe2b, strokePaint);

        // Hooked scythe blade 2
        final hook2 = Path()
          ..moveTo(w * 0.72, h * 0.14)
          ..lineTo(w * 0.88, h * 0.26)
          ..lineTo(w * 0.82, h * 0.40)
          ..lineTo(w * 0.76, h * 0.26)
          ..close();
        canvas.drawPath(hook2, fillPaint);
        break;

      case SoniqoIcon.repeat:
      case SoniqoIcon.repeatOne:
        // Hexagonal bone ouroboros serpent loop with outward razor corner fangs
        final loop = Path()
          ..moveTo(w * 0.24, h * 0.46)
          ..lineTo(w * 0.20, h * 0.22) // Top-left fang
          ..lineTo(w * 0.28, h * 0.26)
          ..lineTo(w * 0.76, h * 0.26)
          ..lineTo(w * 0.84, h * 0.20) // Top-right fang
          ..lineTo(w * 0.80, h * 0.44);
        canvas.drawPath(loop, strokePaint);

        // Top-right razor barb
        final barb1 = Path()
          ..moveTo(w * 0.70, h * 0.38)
          ..lineTo(w * 0.80, h * 0.48)
          ..lineTo(w * 0.90, h * 0.38)
          ..close();
        canvas.drawPath(barb1, fillPaint);

        final loopBottom = Path()
          ..moveTo(w * 0.76, h * 0.54)
          ..lineTo(w * 0.80, h * 0.78) // Bottom-right fang
          ..lineTo(w * 0.72, h * 0.74)
          ..lineTo(w * 0.24, h * 0.74)
          ..lineTo(w * 0.16, h * 0.80) // Bottom-left fang
          ..lineTo(w * 0.20, h * 0.56);
        canvas.drawPath(loopBottom, strokePaint);

        // Bottom-left razor barb
        final barb2 = Path()
          ..moveTo(w * 0.10, h * 0.62)
          ..lineTo(w * 0.20, h * 0.52)
          ..lineTo(w * 0.30, h * 0.62)
          ..close();
        canvas.drawPath(barb2, fillPaint);

        if (icon == SoniqoIcon.repeatOne) {
          // Sharp gothic dagger '1'
          final daggerOne = Path()
            ..moveTo(w * 0.44, h * 0.42)
            ..lineTo(w * 0.50, h * 0.36)
            ..lineTo(w * 0.54, h * 0.36)
            ..lineTo(w * 0.54, h * 0.64)
            ..lineTo(w * 0.44, h * 0.64)
            ..close();
          canvas.drawPath(daggerOne, fillPaint);
        }
        break;

      case SoniqoIcon.favorite:
        // Gothic thorned talisman heart outline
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
        break;

      case SoniqoIcon.favoriteFilled:
        // Gothic thorned talisman heart filled with central occult eye aperture
        final path = Path()
          ..moveTo(w * 0.50, h * 0.28)
          ..lineTo(w * 0.30, h * 0.10)
          ..lineTo(w * 0.18, h * 0.22)
          ..lineTo(w * 0.08, h * 0.28)
          ..lineTo(w * 0.14, h * 0.38)
          ..lineTo(w * 0.04, h * 0.46)
          ..lineTo(w * 0.16, h * 0.54)
          ..lineTo(w * 0.50, h * 0.92)
          ..lineTo(w * 0.84, h * 0.54)
          ..lineTo(w * 0.96, h * 0.46)
          ..lineTo(w * 0.86, h * 0.38)
          ..lineTo(w * 0.92, h * 0.28)
          ..lineTo(w * 0.82, h * 0.22)
          ..lineTo(w * 0.70, h * 0.10)
          ..close();
        canvas.drawPath(path, fillPaint);
        break;

      case SoniqoIcon.equalizer:
        // Precision 3-track tactile hardware mixing console faders
        final topY = h * 0.14;
        final bottomY = h * 0.86;
        final faderW = (w * 0.22).clamp(4.0, 7.0);
        final faderH = (h * 0.18).clamp(3.5, 6.0);

        final tracks = [
          (x: w * 0.24, knobY: h * 0.64), // Left fader: low-mid
          (x: w * 0.50, knobY: h * 0.28), // Center fader: high
          (x: w * 0.76, knobY: h * 0.46), // Right fader: center
        ];

        for (final track in tracks) {
          // Continuous vertical slider track
          canvas.drawLine(Offset(track.x, topY), Offset(track.x, bottomY), strokePaint);

          // Tactile 0dp sharp hardware fader block
          final knobRect = Rect.fromCenter(
            center: Offset(track.x, track.knobY),
            width: faderW,
            height: faderH,
          );
          canvas.drawRect(knobRect, fillPaint);

          // Center hairline tactile grip notch across fader block
          final notchPaint = Paint()
            ..color = strokePaint.color == Colors.black ? Colors.white : Colors.black
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0;
          canvas.drawLine(
            Offset(track.x - faderW * 0.35, track.knobY),
            Offset(track.x + faderW * 0.35, track.knobY),
            notchPaint,
          );
        }
        break;

      case SoniqoIcon.playlist:
        // Cursed arcane tablets with ritual rune notches
        canvas.drawLine(Offset(w * 0.16, h * 0.28), Offset(w * 0.68, h * 0.28), strokePaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.16, h * 0.24, 3, 5), fillPaint);

        canvas.drawLine(Offset(w * 0.16, h * 0.48), Offset(w * 0.60, h * 0.48), strokePaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.16, h * 0.44, 3, 5), fillPaint);

        canvas.drawLine(Offset(w * 0.16, h * 0.68), Offset(w * 0.52, h * 0.68), strokePaint);
        canvas.drawRect(Rect.fromLTWH(w * 0.16, h * 0.64, 3, 5), fillPaint);

        // Occult ritual stylus / sickle flag
        final stylus = Path()
          ..moveTo(w * 0.78, h * 0.76)
          ..lineTo(w * 0.78, h * 0.38)
          ..lineTo(w * 0.88, h * 0.30)
          ..lineTo(w * 0.88, h * 0.44)
          ..lineTo(w * 0.78, h * 0.52)
          ..close();
        canvas.drawPath(stylus, fillPaint);
        break;

      case SoniqoIcon.home:
        // Gothic crypt / occult sanctuary
        final sanctuary = Path()
          ..moveTo(w * 0.50, h * 0.12) // Needle spire
          ..lineTo(w * 0.86, h * 0.44)
          ..lineTo(w * 0.76, h * 0.44)
          ..lineTo(w * 0.76, h * 0.84)
          ..lineTo(w * 0.58, h * 0.84)
          ..lineTo(w * 0.58, h * 0.58)
          ..lineTo(w * 0.50, h * 0.50) // Pointed crypt entrance
          ..lineTo(w * 0.42, h * 0.58)
          ..lineTo(w * 0.42, h * 0.84)
          ..lineTo(w * 0.24, h * 0.84)
          ..lineTo(w * 0.24, h * 0.44)
          ..lineTo(w * 0.14, h * 0.44)
          ..close();
        canvas.drawPath(sanctuary, strokePaint);
        break;

      case SoniqoIcon.library:
        // Grimoire / arcane tome with ritual spine notches
        final grimoire = Path()
          ..moveTo(w * 0.22, h * 0.16)
          ..lineTo(w * 0.78, h * 0.16)
          ..lineTo(w * 0.78, h * 0.84)
          ..lineTo(w * 0.22, h * 0.84)
          ..close();
        canvas.drawPath(grimoire, strokePaint);
        // Spine rib
        canvas.drawLine(Offset(w * 0.34, h * 0.16), Offset(w * 0.34, h * 0.84), strokePaint);
        // Cover sigil diamond
        final sigil = Path()
          ..moveTo(w * 0.56, h * 0.42)
          ..lineTo(w * 0.64, h * 0.50)
          ..lineTo(w * 0.56, h * 0.58)
          ..lineTo(w * 0.48, h * 0.50)
          ..close();
        canvas.drawPath(sigil, fillPaint);
        break;

      case SoniqoIcon.search:
        // Occult piercing seer's eye with central diamond pupil
        final eye = Path()
          ..moveTo(w * 0.12, h * 0.46)
          ..quadraticBezierTo(w * 0.46, h * 0.18, w * 0.80, h * 0.46)
          ..quadraticBezierTo(w * 0.46, h * 0.74, w * 0.12, h * 0.46)
          ..close();
        canvas.drawPath(eye, strokePaint);

        // Diamond pupil
        final pupil = Path()
          ..moveTo(w * 0.46, h * 0.38)
          ..lineTo(w * 0.52, h * 0.46)
          ..lineTo(w * 0.46, h * 0.54)
          ..lineTo(w * 0.40, h * 0.46)
          ..close();
        canvas.drawPath(pupil, fillPaint);

        // Occult seer handle needle
        canvas.drawLine(Offset(w * 0.68, h * 0.62), Offset(w * 0.90, h * 0.86), strokePaint);
        break;

      case SoniqoIcon.settings:
        // Gothic 8-blade ritual sun gear / occult wheel
        final cx = w / 2;
        final cy = h / 2;
        final r = w * 0.36;
        canvas.drawCircle(Offset(cx, cy), r * 0.5, strokePaint);
        for (int i = 0; i < 8; i++) {
          final angle = i * (math.pi / 4);
          final p1 = Offset(cx + math.cos(angle) * (r * 0.65), cy + math.sin(angle) * (r * 0.65));
          final p2 = Offset(cx + math.cos(angle) * (r * 1.05), cy + math.sin(angle) * (r * 1.05));
          canvas.drawLine(p1, p2, strokePaint);
        }
        break;

      case SoniqoIcon.album:
        // Obsidian relic disk with ritual quadrant notches
        final cx = w / 2;
        final cy = h / 2;
        canvas.drawCircle(Offset(cx, cy), w * 0.42, strokePaint);
        canvas.drawCircle(Offset(cx, cy), w * 0.15, strokePaint);
        canvas.drawLine(Offset(cx - 3, cy), Offset(cx + 3, cy), strokePaint);
        canvas.drawLine(Offset(cx, cy - 3), Offset(cx, cy + 3), strokePaint);
        break;

      case SoniqoIcon.artist:
        // Occult hooded figure / horned skull silhouette
        final skull = Path()
          ..moveTo(w * 0.50, h * 0.14) // Horn peak
          ..lineTo(w * 0.72, h * 0.28)
          ..lineTo(w * 0.66, h * 0.54)
          ..lineTo(w * 0.58, h * 0.62)
          ..lineTo(w * 0.82, h * 0.86) // Robe flair right
          ..lineTo(w * 0.18, h * 0.86) // Robe flair left
          ..lineTo(w * 0.42, h * 0.62)
          ..lineTo(w * 0.34, h * 0.54)
          ..lineTo(w * 0.28, h * 0.28)
          ..close();
        canvas.drawPath(skull, strokePaint);
        break;

      default:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _MonoVectorIconPainter oldDelegate) =>
      oldDelegate.icon != icon || oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
