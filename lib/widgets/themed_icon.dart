import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/theme_manager.dart';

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
  ambience,
}

/// Unified, theme-reactive icon component.
/// In Full Skin Level mode (SkinLevel.fullWorld), renders bespoke vector silhouette symbol packs
/// procedurally drawn in code for each of the 10 themed worlds.
/// In Minimal Skin Level mode (SkinLevel.minimal), cleanly falls back to clean, linear Material icons.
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

  bool _hasCustomVectorSymbol(SoniqoIcon icon) {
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
        return true;
      default:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pack = ThemeManager.instance.activePack;
    final skinLevel = ThemeManager.instance.skinLevel;
    final iconConfig = pack.iconStyle;
    final resolvedColor = color ?? context.soniqo.textPrimary;
    final shouldGlow = glow ?? (iconConfig.glowStrength > 0.0);

    Widget iconWidget;

    // 1. Matrix Hacker pixelated terminal typography
    if (iconConfig.isPixelated) {
      final pixelText = _resolvePixelGlyph(icon);
      if (pixelText != null) {
        iconWidget = Text(
          pixelText,
          style: TextStyle(
            fontFamily: 'JetBrains Mono',
            color: resolvedColor,
            fontSize: size * 0.82,
            fontWeight: FontWeight.w700,
            height: 1.0,
          ),
        );
      } else {
        iconWidget = Icon(
          _resolveIconData(icon, iconConfig.cornerRounding),
          size: size,
          color: resolvedColor,
        );
      }
    }
    // 2. Full Skin Level: Bespoke procedural vector symbol silhouette pack per theme
    else if (skinLevel == SkinLevel.fullWorld && _hasCustomVectorSymbol(icon)) {
      iconWidget = SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          size: Size(size, size),
          painter: _ThemedSymbolPainter(
            icon: icon,
            themeId: pack.id,
            color: resolvedColor,
          ),
        ),
      );
    }
    // 3. Minimal Skin Level / Fallback: Clean minimalist linear Material icons
    else {
      iconWidget = Icon(
        _resolveIconData(icon, iconConfig.cornerRounding),
        size: size,
        color: resolvedColor,
      );
    }

    // 80s Synthwave forward slant skew
    if (iconConfig.skewAngle != 0.0) {
      final rad = -iconConfig.skewAngle * (math.pi / 180.0);
      iconWidget = Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(rad),
        child: iconWidget,
      );
    }

    // Neon glow halo
    if (shouldGlow && iconConfig.glowStrength > 0.0) {
      iconWidget = Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: pack.accent.withValues(alpha: (iconConfig.glowStrength * 0.45).clamp(0.0, 0.6)),
              blurRadius: iconConfig.glowStrength * 12.0,
              spreadRadius: 1.0,
            ),
          ],
        ),
        child: iconWidget,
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

  String? _resolvePixelGlyph(SoniqoIcon icon) {
    switch (icon) {
      case SoniqoIcon.play:
      case SoniqoIcon.playCircle:
        return '>';
      case SoniqoIcon.pause:
      case SoniqoIcon.pauseCircle:
        return '||';
      case SoniqoIcon.next:
        return '>>';
      case SoniqoIcon.previous:
        return '<<';
      case SoniqoIcon.shuffle:
        return '><';
      case SoniqoIcon.repeat:
        return '[]';
      case SoniqoIcon.repeatOne:
        return '[1]';
      case SoniqoIcon.favorite:
      case SoniqoIcon.favoriteFilled:
        return '<3';
      case SoniqoIcon.home:
        return '~';
      case SoniqoIcon.library:
        return '[]';
      case SoniqoIcon.playlist:
        return '::';
      case SoniqoIcon.equalizer:
        return '|||';
      case SoniqoIcon.artist:
        return '@';
      case SoniqoIcon.search:
        return '/';
      case SoniqoIcon.settings:
        return '#';
      case SoniqoIcon.close:
        return 'X';
      case SoniqoIcon.check:
        return 'OK';
      default:
        return null;
    }
  }

  IconData _resolveIconData(SoniqoIcon icon, double cornerRounding) {
    final isSharp = cornerRounding <= 1.0;

    switch (icon) {
      case SoniqoIcon.home:
        return isSharp ? Icons.home : Icons.home_rounded;
      case SoniqoIcon.play:
        return isSharp ? Icons.play_arrow : Icons.play_arrow_rounded;
      case SoniqoIcon.pause:
        return isSharp ? Icons.pause : Icons.pause_rounded;
      case SoniqoIcon.playCircle:
        return isSharp ? Icons.play_circle_filled : Icons.play_circle_filled_rounded;
      case SoniqoIcon.pauseCircle:
        return isSharp ? Icons.pause_circle_filled : Icons.pause_circle_filled_rounded;
      case SoniqoIcon.next:
        return isSharp ? Icons.skip_next : Icons.skip_next_rounded;
      case SoniqoIcon.previous:
        return isSharp ? Icons.skip_previous : Icons.skip_previous_rounded;
      case SoniqoIcon.shuffle:
        return isSharp ? Icons.shuffle : Icons.shuffle_rounded;
      case SoniqoIcon.repeat:
        return isSharp ? Icons.repeat : Icons.repeat_rounded;
      case SoniqoIcon.repeatOne:
        return isSharp ? Icons.repeat_one : Icons.repeat_one_rounded;
      case SoniqoIcon.favorite:
        return isSharp ? Icons.favorite_border : Icons.favorite_border_rounded;
      case SoniqoIcon.favoriteFilled:
        return isSharp ? Icons.favorite : Icons.favorite_rounded;
      case SoniqoIcon.equalizer:
        return isSharp ? Icons.equalizer : Icons.equalizer_rounded;
      case SoniqoIcon.settings:
        return isSharp ? Icons.tune : Icons.tune_rounded;
      case SoniqoIcon.library:
        return isSharp ? Icons.library_music : Icons.library_music_rounded;
      case SoniqoIcon.search:
        return isSharp ? Icons.search : Icons.search_rounded;
      case SoniqoIcon.playlist:
        return isSharp ? Icons.queue_music : Icons.queue_music_rounded;
      case SoniqoIcon.album:
        return isSharp ? Icons.album : Icons.album_rounded;
      case SoniqoIcon.artist:
        return isSharp ? Icons.person : Icons.person_rounded;
      case SoniqoIcon.folder:
        return isSharp ? Icons.folder : Icons.folder_rounded;
      case SoniqoIcon.sleepTimer:
        return isSharp ? Icons.bedtime : Icons.bedtime_rounded;
      case SoniqoIcon.volume:
        return isSharp ? Icons.volume_up : Icons.volume_up_rounded;
      case SoniqoIcon.share:
        return isSharp ? Icons.share : Icons.share_rounded;
      case SoniqoIcon.more:
        return isSharp ? Icons.more_vert : Icons.more_vert_rounded;
      case SoniqoIcon.back:
        return isSharp ? Icons.arrow_back : Icons.arrow_back_rounded;
      case SoniqoIcon.close:
        return isSharp ? Icons.close : Icons.close_rounded;
      case SoniqoIcon.check:
        return isSharp ? Icons.check : Icons.check_rounded;
      case SoniqoIcon.speaker:
        return isSharp ? Icons.speaker : Icons.speaker_rounded;
      case SoniqoIcon.wired:
        return isSharp ? Icons.headphones : Icons.headphones_rounded;
      case SoniqoIcon.bluetooth:
        return isSharp ? Icons.bluetooth_audio : Icons.bluetooth_audio_rounded;
      case SoniqoIcon.importMusic:
        return isSharp ? Icons.drive_folder_upload : Icons.drive_folder_upload_rounded;
      case SoniqoIcon.mood:
        return isSharp ? Icons.auto_awesome : Icons.auto_awesome_rounded;
      case SoniqoIcon.ambience:
        return isSharp ? Icons.waves : Icons.waves_rounded;
    }
  }
}

/// An accessible button wrapping [ThemedIcon] ensuring at least a 48x48dp touch target.
class ThemedIconButton extends StatelessWidget {
  final SoniqoIcon icon;
  final VoidCallback? onPressed;
  final double size;
  final Color? color;
  final String? tooltip;

  const ThemedIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.size = 22.0,
    this.color,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: ThemedIcon(
        icon: icon,
        size: size,
        color: color,
        semanticLabel: tooltip,
      ),
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      padding: EdgeInsets.zero,
    );
  }
}

/// Procedural vector symbol silhouette renderer for 10 themed worlds.
class _ThemedSymbolPainter extends CustomPainter {
  final SoniqoIcon icon;
  final String themeId;
  final Color color;

  _ThemedSymbolPainter({
    required this.icon,
    required this.themeId,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.width * 0.08).clamp(1.4, 2.8)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (icon) {
      case SoniqoIcon.play:
      case SoniqoIcon.playCircle:
        _paintThemedPlay(canvas, size, fillPaint, strokePaint);
        break;
      case SoniqoIcon.pause:
      case SoniqoIcon.pauseCircle:
        _paintThemedPause(canvas, size, fillPaint);
        break;
      case SoniqoIcon.next:
        _paintThemedNext(canvas, size, fillPaint);
        break;
      case SoniqoIcon.previous:
        _paintThemedPrevious(canvas, size, fillPaint);
        break;
      case SoniqoIcon.shuffle:
        _paintThemedShuffle(canvas, size, strokePaint);
        break;
      case SoniqoIcon.repeat:
      case SoniqoIcon.repeatOne:
        _paintThemedRepeat(canvas, size, strokePaint, isOne: icon == SoniqoIcon.repeatOne);
        break;
      case SoniqoIcon.favorite:
        _paintThemedFavorite(canvas, size, strokePaint, isFilled: false);
        break;
      case SoniqoIcon.favoriteFilled:
        _paintThemedFavorite(canvas, size, fillPaint, isFilled: true);
        break;
      case SoniqoIcon.equalizer:
        _paintThemedEqualizer(canvas, size, fillPaint);
        break;
      default:
        break;
    }
  }

  void _paintThemedPlay(Canvas canvas, Size size, Paint fillPaint, Paint strokePaint) {
    final w = size.width;
    final h = size.height;
    final path = Path();

    switch (themeId) {
      case 'obsidian_gold':
        // Beveled precision gold wedge
        path.moveTo(w * 0.28, h * 0.18);
        path.lineTo(w * 0.78, h * 0.50);
        path.lineTo(w * 0.28, h * 0.82);
        path.lineTo(w * 0.22, h * 0.74);
        path.lineTo(w * 0.22, h * 0.26);
        path.close();
        canvas.drawPath(path, fillPaint);
        break;

      case 'midnight_jazz':
        // Brass trumpet-bell acoustic curve
        path.moveTo(w * 0.25, h * 0.20);
        path.quadraticBezierTo(w * 0.46, h * 0.36, w * 0.78, h * 0.50);
        path.quadraticBezierTo(w * 0.46, h * 0.64, w * 0.25, h * 0.80);
        path.quadraticBezierTo(w * 0.30, h * 0.50, w * 0.25, h * 0.20);
        path.close();
        canvas.drawPath(path, fillPaint);
        break;

      case 'nordic_frost':
        // 60-degree crystalline prism shard
        path.moveTo(w * 0.26, h * 0.16);
        path.lineTo(w * 0.82, h * 0.50);
        path.lineTo(w * 0.26, h * 0.84);
        path.close();
        canvas.drawPath(path, fillPaint);
        break;

      case 'deep_ocean':
        // Fluid hydrodynamic manta fin wedge
        path.moveTo(w * 0.24, h * 0.18);
        path.cubicTo(w * 0.44, h * 0.32, w * 0.66, h * 0.44, w * 0.80, h * 0.50);
        path.cubicTo(w * 0.66, h * 0.56, w * 0.44, h * 0.68, w * 0.24, h * 0.82);
        path.quadraticBezierTo(w * 0.32, h * 0.50, w * 0.24, h * 0.18);
        path.close();
        canvas.drawPath(path, fillPaint);
        break;

      case 'synthwave_80s':
        // Neon wireframe triangle
        path.moveTo(w * 0.30, h * 0.20);
        path.lineTo(w * 0.80, h * 0.50);
        path.lineTo(w * 0.22, h * 0.80);
        path.close();
        canvas.drawPath(path, fillPaint);
        break;

      case 'vintage_lofi':
        // Chunky blunt cassette tape play block
        path.moveTo(w * 0.24, h * 0.22);
        path.lineTo(w * 0.72, h * 0.47);
        path.lineTo(w * 0.72, h * 0.53);
        path.lineTo(w * 0.24, h * 0.78);
        path.close();
        canvas.drawPath(path, fillPaint);
        break;

      case 'bloodmoon_horror':
        // Gothic dagger thorn
        path.moveTo(w * 0.20, h * 0.20);
        path.lineTo(w * 0.86, h * 0.50);
        path.lineTo(w * 0.20, h * 0.80);
        path.lineTo(w * 0.30, h * 0.50);
        path.close();
        canvas.drawPath(path, fillPaint);
        break;

      case 'sweetheart_romance':
        // Soft rose petal play curve
        path.moveTo(w * 0.26, h * 0.20);
        path.quadraticBezierTo(w * 0.52, h * 0.28, w * 0.76, h * 0.50);
        path.quadraticBezierTo(w * 0.52, h * 0.72, w * 0.26, h * 0.80);
        path.quadraticBezierTo(w * 0.22, h * 0.50, w * 0.26, h * 0.20);
        path.close();
        canvas.drawPath(path, fillPaint);
        break;

      case 'platinum_aurora':
      default:
        // Liquid aerodynamic mercury capsule wedge
        path.moveTo(w * 0.28, h * 0.20);
        path.cubicTo(w * 0.50, h * 0.32, w * 0.70, h * 0.42, w * 0.80, h * 0.50);
        path.cubicTo(w * 0.70, h * 0.58, w * 0.50, h * 0.68, w * 0.28, h * 0.80);
        path.cubicTo(w * 0.22, h * 0.65, w * 0.22, h * 0.35, w * 0.28, h * 0.20);
        path.close();
        canvas.drawPath(path, fillPaint);
        break;
    }
  }

  void _paintThemedPause(Canvas canvas, Size size, Paint fillPaint) {
    final w = size.width;
    final h = size.height;

    switch (themeId) {
      case 'obsidian_gold':
        // Twin beveled golden pillars
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.24, h * 0.20, w * 0.18, h * 0.60), const Radius.circular(2)),
          fillPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.58, h * 0.20, w * 0.18, h * 0.60), const Radius.circular(2)),
          fillPaint,
        );
        break;

      case 'nordic_frost':
        // Twin crystalline icicles tapering downward
        final p1 = Path()
          ..moveTo(w * 0.24, h * 0.20)
          ..lineTo(w * 0.40, h * 0.20)
          ..lineTo(w * 0.34, h * 0.80)
          ..lineTo(w * 0.28, h * 0.80)
          ..close();
        final p2 = Path()
          ..moveTo(w * 0.60, h * 0.20)
          ..lineTo(w * 0.76, h * 0.20)
          ..lineTo(w * 0.70, h * 0.80)
          ..lineTo(w * 0.64, h * 0.80)
          ..close();
        canvas.drawPath(p1, fillPaint);
        canvas.drawPath(p2, fillPaint);
        break;

      case 'bloodmoon_horror':
        // Twin gothic monolith spires with pointed tops
        final sp1 = Path()
          ..moveTo(w * 0.32, h * 0.16)
          ..lineTo(w * 0.40, h * 0.24)
          ..lineTo(w * 0.40, h * 0.80)
          ..lineTo(w * 0.24, h * 0.80)
          ..lineTo(w * 0.24, h * 0.24)
          ..close();
        final sp2 = Path()
          ..moveTo(w * 0.68, h * 0.16)
          ..lineTo(w * 0.76, h * 0.24)
          ..lineTo(w * 0.76, h * 0.80)
          ..lineTo(w * 0.60, h * 0.80)
          ..lineTo(w * 0.60, h * 0.24)
          ..close();
        canvas.drawPath(sp1, fillPaint);
        canvas.drawPath(sp2, fillPaint);
        break;

      case 'sweetheart_romance':
      case 'platinum_aurora':
      case 'deep_ocean':
      default:
        // Soft rounded capsule bars
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.25, h * 0.20, w * 0.17, h * 0.60), Radius.circular(w * 0.08)),
          fillPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.58, h * 0.20, w * 0.17, h * 0.60), Radius.circular(w * 0.08)),
          fillPaint,
        );
        break;
    }
  }

  void _paintThemedNext(Canvas canvas, Size size, Paint fillPaint) {
    final w = size.width;
    final h = size.height;

    // Themed play wedge + stop bar
    final p = Path()
      ..moveTo(w * 0.20, h * 0.22)
      ..lineTo(w * 0.56, h * 0.50)
      ..lineTo(w * 0.20, h * 0.78)
      ..close();
    canvas.drawPath(p, fillPaint);

    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.66, h * 0.22, w * 0.14, h * 0.56), const Radius.circular(2)),
      fillPaint,
    );
  }

  void _paintThemedPrevious(Canvas canvas, Size size, Paint fillPaint) {
    final w = size.width;
    final h = size.height;

    // Stop bar + reversed themed play wedge
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.20, h * 0.22, w * 0.14, h * 0.56), const Radius.circular(2)),
      fillPaint,
    );

    final p = Path()
      ..moveTo(w * 0.80, h * 0.22)
      ..lineTo(w * 0.44, h * 0.50)
      ..lineTo(w * 0.80, h * 0.78)
      ..close();
    canvas.drawPath(p, fillPaint);
  }

  void _paintThemedShuffle(Canvas canvas, Size size, Paint strokePaint) {
    final w = size.width;
    final h = size.height;

    final p1 = Path()
      ..moveTo(w * 0.18, h * 0.32)
      ..cubicTo(w * 0.42, h * 0.32, w * 0.58, h * 0.68, w * 0.76, h * 0.68);
    canvas.drawPath(p1, strokePaint);

    final p2 = Path()
      ..moveTo(w * 0.18, h * 0.68)
      ..cubicTo(w * 0.42, h * 0.68, w * 0.58, h * 0.32, w * 0.76, h * 0.32);
    canvas.drawPath(p2, strokePaint);

    // Arrowheads
    final fill = Paint()..color = color..style = PaintingStyle.fill;
    final arr1 = Path()
      ..moveTo(w * 0.74, h * 0.22)
      ..lineTo(w * 0.88, h * 0.32)
      ..lineTo(w * 0.74, h * 0.42)
      ..close();
    final arr2 = Path()
      ..moveTo(w * 0.74, h * 0.58)
      ..lineTo(w * 0.88, h * 0.68)
      ..lineTo(w * 0.74, h * 0.78)
      ..close();
    canvas.drawPath(arr1, fill);
    canvas.drawPath(arr2, fill);
  }

  void _paintThemedRepeat(Canvas canvas, Size size, Paint strokePaint, {bool isOne = false}) {
    final w = size.width;
    final h = size.height;

    final rect = Rect.fromCenter(center: Offset(w * 0.5, h * 0.5), width: w * 0.62, height: h * 0.56);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(w * 0.18));
    canvas.drawRRect(rrect, strokePaint);

    // Arrowhead top right
    final fill = Paint()..color = color..style = PaintingStyle.fill;
    final arr = Path()
      ..moveTo(w * 0.70, h * 0.14)
      ..lineTo(w * 0.84, h * 0.24)
      ..lineTo(w * 0.70, h * 0.34)
      ..close();
    canvas.drawPath(arr, fill);

    if (isOne) {
      final tp = TextPainter(
        text: TextSpan(
          text: '1',
          style: TextStyle(
            color: color,
            fontSize: w * 0.36,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(w * 0.5 - tp.width / 2, h * 0.5 - tp.height / 2));
    }
  }

  void _paintThemedFavorite(Canvas canvas, Size size, Paint paint, {required bool isFilled}) {
    final w = size.width;
    final h = size.height;
    final path = Path();

    switch (themeId) {
      case 'obsidian_gold':
        // Precision diamond faceted heart
        path.moveTo(w * 0.50, h * 0.84);
        path.lineTo(w * 0.18, h * 0.44);
        path.lineTo(w * 0.18, h * 0.30);
        path.lineTo(w * 0.34, h * 0.18);
        path.lineTo(w * 0.50, h * 0.32);
        path.lineTo(w * 0.66, h * 0.18);
        path.lineTo(w * 0.82, h * 0.30);
        path.lineTo(w * 0.82, h * 0.44);
        path.close();
        break;

      case 'bloodmoon_horror':
        // Gothic sharp thorn vampire heart
        path.moveTo(w * 0.50, h * 0.88);
        path.lineTo(w * 0.16, h * 0.46);
        path.quadraticBezierTo(w * 0.14, h * 0.22, w * 0.34, h * 0.20);
        path.lineTo(w * 0.50, h * 0.36);
        path.lineTo(w * 0.66, h * 0.20);
        path.quadraticBezierTo(w * 0.86, h * 0.22, w * 0.84, h * 0.46);
        path.close();
        break;

      case 'sweetheart_romance':
      default:
        // Elegant curved romantic heart
        path.moveTo(w * 0.50, h * 0.82);
        path.cubicTo(w * 0.16, h * 0.52, w * 0.16, h * 0.24, w * 0.34, h * 0.20);
        path.cubicTo(w * 0.44, h * 0.18, w * 0.50, h * 0.28, w * 0.50, h * 0.32);
        path.cubicTo(w * 0.50, h * 0.28, w * 0.56, h * 0.18, w * 0.66, h * 0.20);
        path.cubicTo(w * 0.84, h * 0.24, w * 0.84, h * 0.52, w * 0.50, h * 0.82);
        path.close();
        break;
    }

    canvas.drawPath(path, paint);
  }

  void _paintThemedEqualizer(Canvas canvas, Size size, Paint fillPaint) {
    final w = size.width;
    final h = size.height;

    // 3 stepped frequency bars
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.20, h * 0.42, w * 0.16, h * 0.42), const Radius.circular(2)),
      fillPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.42, h * 0.18, w * 0.16, h * 0.66), const Radius.circular(2)),
      fillPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.64, h * 0.30, w * 0.16, h * 0.54), const Radius.circular(2)),
      fillPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ThemedSymbolPainter oldDelegate) {
    return oldDelegate.icon != icon ||
        oldDelegate.themeId != themeId ||
        oldDelegate.color != color;
  }
}
