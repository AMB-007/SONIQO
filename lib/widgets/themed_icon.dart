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
/// Automatically adapts its shape, corner rounding, weight, slant, pixelation, and glow
/// based on the active [ThemePack]'s [IconStyleConfig].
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
    final pack = ThemeManager.instance.activePack;
    final iconConfig = pack.iconStyle;
    final resolvedColor = color ?? context.soniqo.textPrimary;
    final shouldGlow = glow ?? (iconConfig.glowStrength > 0.0);

    Widget iconWidget;

    // 1. Matrix Hacker pixelated terminal representation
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
    } else {
      iconWidget = Icon(
        _resolveIconData(icon, iconConfig.cornerRounding),
        size: size,
        color: resolvedColor,
      );
    }

    // 2. 80s Synthwave slant skew (e.g. 8 degrees forward)
    if (iconConfig.skewAngle != 0.0) {
      final rad = -iconConfig.skewAngle * (math.pi / 180.0);
      iconWidget = Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(rad),
        child: iconWidget,
      );
    }

    // 3. Neon glow halo (Synthwave)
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
