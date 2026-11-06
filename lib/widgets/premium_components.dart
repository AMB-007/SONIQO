import 'themed_surface.dart';
import 'themed_icon.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';
import 'soniqo_brand_assets.dart';
import 'song_actions_bottom_sheet.dart';

/// ============================================================================
/// MONOCHROME OBSIDIAN & SILVER LUXURY COMPONENT SYSTEM — SONIQO MOBILE
/// ============================================================================

/// Mobile-first luxury application scaffold respecting system insets and safe areas.
class PremiumAppScaffold extends StatelessWidget {
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? miniPlayer;
  final FloatingActionButton? floatingActionButton;
  final Color? backgroundColor;

  const PremiumAppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.miniPlayer,
    this.floatingActionButton,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return ThemedBackground(
      child: Scaffold(
        backgroundColor: backgroundColor ?? Colors.transparent,
        appBar: appBar,
        floatingActionButton: floatingActionButton,
        body: SafeArea(
          top: appBar == null,
          bottom: bottomNavigationBar == null && miniPlayer == null,
          child: Column(
            children: [
              Expanded(child: body),
              ?miniPlayer,
            ],
          ),
        ),
        bottomNavigationBar: bottomNavigationBar,
      ),
    );
  }
}

/// Minimalist header bar with porcelain typography and optional leading/trailing actions.
/// Uses native AppBar semantics to automatically adapt to Android status bar insets.
class PremiumAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showAccent;
  final Color? backgroundColor;

  const PremiumAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.showAccent = false,
    this.backgroundColor,
  });

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight + (subtitle != null ? 22.0 : 0.0));

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return AppBar(
      backgroundColor: backgroundColor ?? theme.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: leading,
      centerTitle: false,
      titleSpacing: leading != null ? 0 : 16,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  title,
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (showAccent) ...[
                const SizedBox(width: 6),
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: theme.accent,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: TextStyle(
                fontFamily: theme.bodyFont,
                color: theme.textSecondary,
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
                letterSpacing: 0.1,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
      actions: actions,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1.0),
        child: Divider(color: theme.border, height: 1.0, thickness: 0.8),
      ),
    );
  }
}

/// Five-destination bottom navigation bar with refined active indicators.
class PremiumBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const PremiumBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.bottomNav,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              _buildNavItem(context, 0, SoniqoIcon.home, 'Home'),
              _buildNavItem(context, 1, SoniqoIcon.library, 'Library'),
              _buildNavItem(context, 2, SoniqoIcon.playlist, 'Playlists'),
              _buildNavItem(context, 3, SoniqoIcon.equalizer, 'Equalizer'),
              _buildNavItem(context, 4, SoniqoIcon.artist, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, int index, SoniqoIcon icon, String label) {
    final theme = context.soniqo;
    final isSelected = currentIndex == index;
    return Expanded(
      child: InkResponse(
        onTap: () => onTap(index),
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        splashColor: theme.accent.withAlpha(30),
        highlightColor: Colors.transparent,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: isSelected ? theme.accentContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ThemedIcon(
                  icon: icon,
                  size: 20,
                  color: isSelected ? theme.accent : theme.textDisabled,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected ? theme.accent : theme.textDisabled,
                    letterSpacing: 0.1,
                  ),
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Refined button with filled porcelain or outline silver styling.
class PremiumButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isOutlined;
  final bool isExpanded;
  final Color? customColor;
  final double height;

  const PremiumButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isOutlined = false,
    this.isExpanded = false,
    this.customColor,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final accent = customColor ?? theme.accent;
    final child = Row(
      mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: isOutlined ? accent : theme.onAccent),
          const SizedBox(width: 8),
        ],
        Text(
          text,
          style: TextStyle(
            color: isOutlined ? accent : theme.onAccent,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );

    if (isOutlined) {
      return SizedBox(
        height: height,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: accent, width: 1.2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: child,
        ),
      );
    }

    return SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: theme.onAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: child,
      ),
    );
  }
}

/// Circular touch target icon button with silver highlight.
class PremiumIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color;
  final double size;
  final double padding;

  const PremiumIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.color,
    this.size = 22,
    this.padding = 10,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return IconButton(
      icon: Icon(icon, size: size),
      color: color ?? theme.textPrimary,
      tooltip: tooltip,
      padding: EdgeInsets.all(padding),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      splashRadius: 22,
      splashColor: theme.accent.withAlpha(25),
      highlightColor: Colors.transparent,
      onPressed: onPressed,
    );
  }
}

/// Square or circular album/track artwork viewer that NEVER tints or filters real artwork,
/// and features a responsive, bespoke monochrome vinyl groove placeholder when artwork is absent.
class PremiumArtwork extends StatelessWidget {
  final String? artworkPath;
  final Uint8List? artworkBytes;
  final Song? song;
  final double size;
  final double borderRadius;
  final IconData fallbackIcon;
  final bool isCircular;
  final String? heroTag;

  const PremiumArtwork({
    super.key,
    this.artworkPath,
    this.artworkBytes,
    this.song,
    this.size = 48,
    this.borderRadius = 8,
    this.fallbackIcon = Icons.music_note_rounded,
    this.isCircular = false,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    if (size == double.infinity) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final effective = constraints.biggest.isFinite && constraints.biggest.shortestSide > 0
              ? constraints.biggest.shortestSide
              : 240.0;
          return _buildContent(context, effective);
        },
      );
    }
    return _buildContent(context, size);
  }

  Widget _buildContent(BuildContext context, double effectiveSize) {
    final clipRadius = isCircular
        ? BorderRadius.circular(effectiveSize / 2)
        : BorderRadius.circular(borderRadius);

    Widget content;

    // 1. In-memory bytes
    final effectiveBytes = artworkBytes ?? song?.artworkBytes;
    if (effectiveBytes != null && effectiveBytes.isNotEmpty) {
      content = ClipRRect(
        borderRadius: clipRadius,
        child: Image.memory(
          effectiveBytes,
          width: effectiveSize,
          height: effectiveSize,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (ctx, err, stack) => _buildFallback(context, effectiveSize, clipRadius),
        ),
      );
    } else {
      // 2. Local disk file
      final effectivePath = artworkPath ?? song?.artworkPath;
      if (effectivePath != null && effectivePath.isNotEmpty) {
        final file = File(effectivePath);
        if (file.existsSync() && file.lengthSync() > 0) {
          final pixelRatio = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 2.0;
          final cacheDim = (effectiveSize * pixelRatio).round().clamp(64, 1200);

          content = ClipRRect(
            borderRadius: clipRadius,
            child: Image.file(
              file,
              width: effectiveSize,
              height: effectiveSize,
              cacheWidth: cacheDim,
              cacheHeight: cacheDim,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (ctx, err, stack) => _buildFallback(context, effectiveSize, clipRadius),
            ),
          );
        } else {
          content = _buildFallback(context, effectiveSize, clipRadius);
        }
      } else {
        content = _buildFallback(context, effectiveSize, clipRadius);
      }
    }

    // Wrap with subtle container border for luxury edge definition
    content = Container(
      width: effectiveSize,
      height: effectiveSize,
      decoration: BoxDecoration(
        borderRadius: clipRadius,
        border: Border.all(color: context.soniqo.border, width: 0.8),
      ),
      child: content,
    );

    if (heroTag != null && heroTag!.isNotEmpty) {
      return Hero(
        tag: heroTag!,
        child: content,
      );
    }
    return content;
  }

  Widget _buildFallback(BuildContext context, double dim, BorderRadius radius) {
    final theme = context.soniqo;
    final iconSize = (dim * 0.36).clamp(16.0, 72.0);
    return ClipRRect(
      borderRadius: radius,
      child: CustomPaint(
        size: Size(dim, dim),
        painter: MonochromeVinylFallbackPainter(
          surfaceColor: theme.surface,
          grooveColor: theme.border,
          labelColor: theme.surfaceRaised,
          spindleColor: theme.accent,
          holeColor: theme.background,
        ),
        child: Center(
          child: Icon(
            fallbackIcon,
            size: iconSize,
            color: theme.accent.withAlpha(200),
          ),
        ),
      ),
    );
  }
}

/// Circular artist avatar displaying initials on a deterministic color background
/// if no artwork is available.
class ArtistAvatar extends StatelessWidget {
  final String name;
  final double size;
  final String? artworkPath;
  final Uint8List? artworkBytes;

  const ArtistAvatar({
    super.key,
    required this.name,
    this.size = 78,
    this.artworkPath,
    this.artworkBytes,
  });

  @override
  Widget build(BuildContext context) {
    final hasArt = (artworkPath != null && artworkPath!.isNotEmpty) ||
                   (artworkBytes != null && artworkBytes!.isNotEmpty);

    final theme = context.soniqo;
    if (hasArt) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: theme.border, width: 1.5),
        ),
        child: ClipOval(
          child: PremiumArtwork(
            size: size,
            isCircular: true,
            artworkPath: artworkPath,
            artworkBytes: artworkBytes,
          ),
        ),
      );
    }

    final bgColor = AppColors.deterministicColor(name);
    final initials = AppColors.initials(name);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bgColor,
        boxShadow: [
          BoxShadow(
            color: bgColor.withAlpha(60),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(color: theme.textPrimary.withAlpha(50), width: 1.5),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: theme.onAccent,
            fontSize: size * 0.38,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),
      ),
    );
  }
}

/// Monochrome luxury song tile with artwork, title, artist, duration, favorite heart, and options menu.
class PremiumSongTile extends StatelessWidget {
  final Song song;
  final bool isPlaying;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavoriteToggle;
  final VoidCallback? onMoreOptions;
  final Widget? trailing;

  const PremiumSongTile({
    super.key,
    required this.song,
    required this.isPlaying,
    required this.isFavorite,
    required this.onTap,
    required this.onFavoriteToggle,
    this.onMoreOptions,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final durationStr = _formatDuration(song.duration);

    return InkWell(
      onTap: onTap,
      splashColor: theme.accent.withAlpha(20),
      highlightColor: theme.surfaceRaised,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isPlaying ? theme.surfaceRaised.withAlpha(180) : Colors.transparent,
          border: Border(
            bottom: BorderSide(color: theme.border, width: 0.5),
          ),
        ),
        child: Row(
          children: [
            // Artwork with playing overlay
            Stack(
              alignment: Alignment.center,
              children: [
                PremiumArtwork(
                  artworkPath: song.artworkPath,
                  artworkBytes: song.artworkBytes,
                  size: 46,
                  borderRadius: 8,
                ),
                if (isPlaying)
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: theme.background.withAlpha(170),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.volume_up_rounded,
                      color: theme.accent,
                      size: 20,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),

            // Title & Artist
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    song.title,
                    style: TextStyle(
                      color: isPlaying ? theme.accent : theme.textPrimary,
                      fontSize: 14.5,
                      fontWeight: isPlaying ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    song.artist,
                    style: TextStyle(
                      color: theme.textSecondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Duration in tabular numbers
            Text(
              durationStr,
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 12,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 2),

            // Favorite button
            ThemedIconButton(
              icon: isFavorite ? SoniqoIcon.favoriteFilled : SoniqoIcon.favorite,
              color: isFavorite ? theme.accent : theme.textDisabled,
              size: 20,
              tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
              onPressed: onFavoriteToggle,
            ),

            // Trailing / More Actions Button
            if (trailing != null)
              trailing!
            else
              IconButton(
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: theme.textSecondary,
                  size: 20,
                ),
                tooltip: 'Track actions',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                splashRadius: 18,
                onPressed: onMoreOptions ?? () => SongActionsBottomSheet.show(context, song),
              ),
          ],
        ),
      ),
    );
  }

  static String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

/// Square Album Card for carousels and grids.
class PremiumAlbumCard extends StatelessWidget {
  final String title;
  final String artist;
  final String? artworkPath;
  final Uint8List? artworkBytes;
  final int songCount;
  final VoidCallback onTap;

  const PremiumAlbumCard({
    super.key,
    required this.title,
    required this.artist,
    this.artworkPath,
    this.artworkBytes,
    this.songCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 138,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumArtwork(
              artworkPath: artworkPath,
              artworkBytes: artworkBytes,
              size: 138,
              borderRadius: 10,
              fallbackIcon: Icons.album_rounded,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              artist,
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 12,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

/// Circular Artist Card with silver border accent.
class PremiumArtistCard extends StatelessWidget {
  final String artistName;
  final int songCount;
  final String? artworkPath;
  final Uint8List? artworkBytes;
  final VoidCallback onTap;

  const PremiumArtistCard({
    super.key,
    required this.artistName,
    this.songCount = 0,
    this.artworkPath,
    this.artworkBytes,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(60),
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: theme.border, width: 1.5),
              ),
              child: PremiumArtwork(
                artworkPath: artworkPath,
                artworkBytes: artworkBytes,
                size: 78,
                isCircular: true,
                fallbackIcon: Icons.person_rounded,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              artistName,
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            if (songCount > 0) ...[
              const SizedBox(height: 2),
              Text(
                '$songCount tracks',
                style: TextStyle(
                  color: theme.textDisabled,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Playlist Card with rounded silver accent.
class PremiumPlaylistCard extends StatelessWidget {
  final String title;
  final int songCount;
  final String? artworkPath;
  final Uint8List? artworkBytes;
  final Widget? customArtwork;
  final VoidCallback onTap;

  const PremiumPlaylistCard({
    super.key,
    required this.title,
    this.songCount = 0,
    this.artworkPath,
    this.artworkBytes,
    this.customArtwork,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 124,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (customArtwork != null)
              SizedBox(
                width: 124,
                height: 124,
                child: customArtwork!,
              )
            else
              PremiumArtwork(
                artworkPath: artworkPath,
                artworkBytes: artworkBytes,
                size: 124,
                borderRadius: 10,
                fallbackIcon: Icons.queue_music_rounded,
              ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              '$songCount song${songCount == 1 ? '' : 's'}',
              style: TextStyle(
                color: theme.textDisabled,
                fontSize: 11.5,
              ),
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }
}

/// Persistent Mini-Player positioned directly above the bottom navigation bar.
class PremiumMiniPlayer extends StatelessWidget {
  final Song? song;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final ValueNotifier<Duration>? positionListenable;
  final bool isShuffle;
  final VoidCallback onPlayPause;
  final VoidCallback onNext;
  final VoidCallback onTap;
  final VoidCallback? onShuffleToggle;

  const PremiumMiniPlayer({
    super.key,
    required this.song,
    required this.isPlaying,
    required this.position,
    required this.duration,
    this.positionListenable,
    this.isShuffle = false,
    required this.onPlayPause,
    required this.onNext,
    required this.onTap,
    this.onShuffleToggle,
  });

  @override
  Widget build(BuildContext context) {
    if (song == null) return const SizedBox.shrink();

    final theme = context.soniqo;
    final progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Semantics(
      label: 'Now Playing: ${song!.title} by ${song!.artist}. Tap to open player.',
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ThemedSurface(
          variant: ThemedSurfaceVariant.miniPlayer,
          height: 64,
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(
            children: [
              // Hairline accent progress track with isolated RepaintBoundary
              RepaintBoundary(
                child: positionListenable != null
                    ? ValueListenableBuilder<Duration>(
                        valueListenable: positionListenable!,
                        builder: (context, livePos, _) {
                          final currentProgress = duration.inMilliseconds > 0
                              ? (livePos.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
                              : 0.0;
                          return LinearProgressIndicator(
                            value: currentProgress,
                            minHeight: 2.5,
                            backgroundColor: theme.surface,
                            valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
                          );
                        },
                      )
                    : LinearProgressIndicator(
                        value: progress,
                        minHeight: 2.5,
                        backgroundColor: theme.surface,
                        valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
                      ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      // Square Artwork with Hero transition
                      Hero(
                        tag: 'now_playing_art_${song!.id}',
                        child: PremiumArtwork(
                          artworkPath: song!.artworkPath,
                          artworkBytes: song!.artworkBytes,
                          size: 42,
                          borderRadius: 8,
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Title & Artist
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song!.title,
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              song!.artist,
                              style: TextStyle(
                                color: theme.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),

                      // Controls
                      if (onShuffleToggle != null)
                        ThemedIconButton(
                          icon: SoniqoIcon.shuffle,
                          color: isShuffle ? theme.accent : theme.textDisabled,
                          size: 20,
                          tooltip: isShuffle ? 'Shuffle: On' : 'Shuffle: Off',
                          onPressed: onShuffleToggle,
                        ),
                      ThemedIconButton(
                        icon: isPlaying ? SoniqoIcon.pauseCircle : SoniqoIcon.playCircle,
                        color: theme.accent,
                        size: 34,
                        tooltip: isPlaying ? 'Pause' : 'Play',
                        onPressed: onPlayPause,
                      ),
                      ThemedIconButton(
                        icon: SoniqoIcon.next,
                        color: theme.textPrimary,
                        size: 24,
                        tooltip: 'Next Track',
                        onPressed: onNext,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom silver slider for seekbar and equalizer bands.
class PremiumSlider extends StatelessWidget {
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  const PremiumSlider({
    super.key,
    required this.value,
    this.min = 0.0,
    this.max = 1.0,
    required this.onChanged,
    this.onChangeEnd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: theme.accent,
        inactiveTrackColor: theme.border,
        trackHeight: 3.5,
        thumbColor: theme.accent,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
        overlayColor: theme.accent.withAlpha(25),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
      ),
      child: Slider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        onChanged: onChanged,
        onChangeEnd: onChangeEnd,
      ),
    );
  }
}

/// Section header with silver vertical indicator and optional trailing action.
class PremiumSectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;
  final VoidCallback? onAction;

  const PremiumSectionHeader({
    super.key,
    required this.title,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 15,
                  decoration: BoxDecoration(
                    color: theme.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: theme.headingFont,
                      color: theme.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (actionText != null && onAction != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  actionText!,
                  style: TextStyle(
                    color: theme.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Refined empty state with silver accent icon and action button.
class PremiumEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? buttonText;
  final VoidCallback? onButtonPressed;

  const PremiumEmptyState({
    super.key,
    this.icon = Icons.music_off_rounded,
    required this.title,
    required this.message,
    this.buttonText,
    this.onButtonPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.surfaceRaised,
                shape: BoxShape.circle,
                border: Border.all(color: theme.border, width: 1),
              ),
              child: Icon(
                icon,
                size: 38,
                color: theme.accent,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 13.5,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            if (buttonText != null && onButtonPressed != null) ...[
              const SizedBox(height: 20),
              PremiumButton(
                text: buttonText!,
                onPressed: onButtonPressed,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Subtle themed loading spinner with optional message.
class PremiumLoadingState extends StatelessWidget {
  final String? message;

  const PremiumLoadingState({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 30,
            height: 30,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(theme.accent),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 14),
            Text(
              message!,
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Dialog styled with active theme for destructive actions or confirmations.
class PremiumConfirmationDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmText;
  final String cancelText;
  final VoidCallback onConfirm;
  final bool isDestructive;

  const PremiumConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmText = 'Confirm',
    this.cancelText = 'Cancel',
    required this.onConfirm,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return AlertDialog(
      backgroundColor: theme.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.border, width: 1),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: theme.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Text(
        message,
        style: TextStyle(
          color: theme.textSecondary,
          fontSize: 14,
          height: 1.4,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            cancelText,
            style: TextStyle(color: theme.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: isDestructive ? theme.accentDeep : theme.accent,
            foregroundColor: theme.onAccent,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          onPressed: () {
            Navigator.of(context).pop();
            onConfirm();
          },
          child: Text(
            confirmText,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Luxury chip for filters, equalizer presets, and tabs.
class PremiumChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  const PremiumChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? theme.accentContainer : theme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? theme.accent : theme.border,
            width: isSelected ? 1.2 : 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: isSelected ? theme.accent : theme.textSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? theme.accent : theme.textSecondary,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Status badge indicating real hardware audio effects attachment.
class PremiumStatusBadge extends StatelessWidget {
  final bool isActive;
  final String label;

  const PremiumStatusBadge({
    super.key,
    required this.isActive,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isActive ? theme.accent.withAlpha(25) : theme.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isActive ? theme.accent.withAlpha(120) : theme.border,
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isActive ? theme.accent : theme.textDisabled,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isActive ? theme.accent : theme.textDisabled,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Helper for showing consistent modal bottom sheets with rounded top corners.
void showPremiumBottomSheet({
  required BuildContext context,
  required Widget child,
  double? maxHeightFraction,
}) {
  final theme = context.soniqo;
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Container(
        decoration: BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: theme.border, width: 1),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Flexible(child: child),
          ],
        ),
      );
    },
  );
}
