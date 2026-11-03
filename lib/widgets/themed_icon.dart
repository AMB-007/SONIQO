import 'package:flutter/material.dart';
import '../theme/theme_manager.dart';

/// Semantic token representing standard player and navigation iconography.
enum SoniqoIcon {
  play,
  pause,
  next,
  previous,
  shuffle,
  repeat,
  favorite,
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
}

/// Unified, theme-reactive icon component.
/// Automatically adapts its shape, corner rounding, weight, and glow
/// based on the active [ThemePack]'s [IconStyleConfig].
class ThemedIcon extends StatelessWidget {
  final SoniqoIcon icon;
  final double size;
  final Color? color;
  final bool? glow;

  const ThemedIcon({
    super.key,
    required this.icon,
    this.size = 24.0,
    this.color,
    this.glow,
  });

  @override
  Widget build(BuildContext context) {
    final pack = ThemeManager.instance.activePack;
    final iconConfig = pack.iconStyle;
    final resolvedColor = color ?? context.soniqo.textPrimary;
    final iconData = _resolveIconData(icon, iconConfig.cornerRounding);
    final shouldGlow = glow ?? (iconConfig.glowStrength > 0.0);

    if (shouldGlow && iconConfig.glowStrength > 0.0) {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: pack.accent.withValues(alpha: (iconConfig.glowStrength * 0.4).clamp(0.0, 0.4)),
              blurRadius: iconConfig.glowStrength * 12.0,
              spreadRadius: 1.0,
            ),
          ],
        ),
        child: Icon(
          iconData,
          size: size,
          color: resolvedColor,
        ),
      );
    }

    return Icon(
      iconData,
      size: size,
      color: resolvedColor,
    );
  }

  IconData _resolveIconData(SoniqoIcon icon, double cornerRounding) {
    final isSharp = cornerRounding <= 1.0;

    switch (icon) {
      case SoniqoIcon.play:
        return isSharp ? Icons.play_arrow : Icons.play_arrow_rounded;
      case SoniqoIcon.pause:
        return isSharp ? Icons.pause : Icons.pause_rounded;
      case SoniqoIcon.next:
        return isSharp ? Icons.skip_next : Icons.skip_next_rounded;
      case SoniqoIcon.previous:
        return isSharp ? Icons.skip_previous : Icons.skip_previous_rounded;
      case SoniqoIcon.shuffle:
        return isSharp ? Icons.shuffle : Icons.shuffle_rounded;
      case SoniqoIcon.repeat:
        return isSharp ? Icons.repeat : Icons.repeat_rounded;
      case SoniqoIcon.favorite:
        return isSharp ? Icons.favorite_border : Icons.favorite_rounded;
      case SoniqoIcon.equalizer:
        return isSharp ? Icons.graphic_eq : Icons.graphic_eq_rounded;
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
    }
  }
}

