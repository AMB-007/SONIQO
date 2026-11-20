import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'themed_surface.dart';
import 'themed_icon.dart';
import 'themed_song_tile_decorator.dart';
import '../models/song.dart';
import '../services/artwork_cache_service.dart';
import '../services/artwork_regeneration_service.dart';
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
    final theme = context.soniqo;
    final items = [
      (icon: SoniqoIcon.home, label: 'HOME'),
      (icon: SoniqoIcon.library, label: 'LIBRARY'),
      (icon: SoniqoIcon.playlist, label: 'PLAYLISTS'),
      (icon: SoniqoIcon.equalizer, label: 'EQ'),
      (icon: SoniqoIcon.settings, label: 'PROFILE'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(
          top: BorderSide(color: theme.border, width: 0.8),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 54,
          child: Row(
            children: List.generate(items.length, (index) {
              final isSelected = index == currentIndex;
              final item = items[index];
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ThemedIcon(
                        icon: item.icon,
                        size: 20,
                        color: isSelected ? theme.textPrimary : theme.textTertiary,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontFamily: AppTypography.monoFont,
                          fontSize: 9.0,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          letterSpacing: 0.8,
                          color: isSelected ? theme.textPrimary : theme.textTertiary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        height: 2,
                        width: 14,
                        color: isSelected ? theme.textPrimary : Colors.transparent,
                      ),
                    ],
                  ),
                ),
              );
            }),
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
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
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
          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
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
/// Listens to live artwork regeneration events and immediately re-renders when art is restored.
class PremiumArtwork extends StatefulWidget {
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
    this.borderRadius = 0,
    this.fallbackIcon = Icons.music_note_rounded,
    this.isCircular = false,
    this.heroTag,
  });

  @override
  State<PremiumArtwork> createState() => _PremiumArtworkState();
}

class _PremiumArtworkState extends State<PremiumArtwork> {
  StreamSubscription<String>? _artworkSub;

  @override
  void initState() {
    super.initState();
    _checkArtworkAvailability();
    _subscribeArtworkUpdates();
  }

  @override
  void didUpdateWidget(covariant PremiumArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song?.id != widget.song?.id ||
        oldWidget.artworkPath != widget.artworkPath ||
        oldWidget.artworkBytes != widget.artworkBytes) {
      _checkArtworkAvailability();
    }
  }

  void _subscribeArtworkUpdates() {
    _artworkSub = ArtworkCacheService.artworkUpdateStream.listen((updatedSongId) {
      if (!mounted) return;
      if (widget.song?.id == updatedSongId ||
          (widget.song != null && widget.song!.hasFile && widget.artworkPath == null)) {
        setState(() {});
      }
    });
  }

  void _checkArtworkAvailability() {
    if (widget.song != null && (widget.artworkBytes == null || widget.artworkBytes!.isEmpty)) {
      final path = widget.artworkPath ?? widget.song?.artworkPath;
      if (path == null || path.isEmpty || !File(path).existsSync()) {
        ArtworkRegenerationService.instance.requestVisibleArtwork(widget.song!);
      }
    }
  }

  @override
  void dispose() {
    _artworkSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.size == double.infinity) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final effective = constraints.biggest.isFinite && constraints.biggest.shortestSide > 0
              ? constraints.biggest.shortestSide
              : 240.0;
          return _buildContent(context, effective);
        },
      );
    }
    return _buildContent(context, widget.size);
  }

  Widget _buildContent(BuildContext context, double effectiveSize) {
    final clipRadius = widget.isCircular
        ? BorderRadius.circular(effectiveSize / 2)
        : (widget.borderRadius <= 0 ? BorderRadius.zero : BorderRadius.circular(widget.borderRadius));

    Widget content;

    // 1. In-memory bytes
    final effectiveBytes = widget.artworkBytes ?? widget.song?.artworkBytes;
    if (effectiveBytes != null && effectiveBytes.isNotEmpty) {
      final pixelRatio = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 2.0;
      final cacheDim = (effectiveSize * pixelRatio).round().clamp(64, 1200);

      content = ClipRRect(
        borderRadius: clipRadius,
        child: Image.memory(
          effectiveBytes,
          key: ValueKey('art_mem_${widget.song?.id ?? effectiveBytes.hashCode}'),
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
      // 2. Local disk file with resilient fallback resolution
      String? effectivePath = widget.artworkPath ?? widget.song?.artworkPath;
      File? file;
      if (effectivePath != null && effectivePath.isNotEmpty) {
        file = ArtworkCacheService.recoverArtworkFile(effectivePath);
      }
      if (file == null && widget.song != null) {
        final resolved = ArtworkCacheService.resolveArtworkPath(
          artworkPath: effectivePath,
          contentHash: widget.song!.contentHash,
          artist: widget.song!.artist,
          album: widget.song!.album,
        );
        if (resolved != null) {
          file = ArtworkCacheService.recoverArtworkFile(resolved);
        }
      }
      if (file != null && file.existsSync() && file.lengthSync() > 0) {
        final pixelRatio = MediaQuery.maybeOf(context)?.devicePixelRatio ?? 2.0;
        final cacheDim = (effectiveSize * pixelRatio).round().clamp(64, 1200);

        content = ClipRRect(
          borderRadius: clipRadius,
          child: Image.file(
            file,
            key: ValueKey('art_file_${widget.song?.id ?? file.path}'),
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

    if (widget.heroTag != null && widget.heroTag!.isNotEmpty) {
      return Hero(
        tag: widget.heroTag!,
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
            widget.fallbackIcon,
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
          borderRadius: BorderRadius.zero,
          border: Border.all(color: theme.border, width: 1.0),
        ),
        child: PremiumArtwork(
          size: size,
          isCircular: false,
          borderRadius: 0,
          artworkPath: artworkPath,
          artworkBytes: artworkBytes,
        ),
      );
    }

    final initials = AppColors.initials(name);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: theme.surfaceRaised,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: theme.border, width: 1.0),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            fontFamily: AppTypography.monoFont,
            color: theme.textPrimary,
            fontSize: size * 0.36,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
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
      child: ThemedSongTileDecorator(
        song: song,
        isPlaying: isPlaying,
        isFavorite: isFavorite,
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
                  borderRadius: 0,
                ),
                if (isPlaying)
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: theme.background.withAlpha(170),
                      borderRadius: BorderRadius.zero,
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
      borderRadius: BorderRadius.zero,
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
              borderRadius: 0,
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

/// Square Artist Card with mono border accent.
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
      borderRadius: BorderRadius.zero,
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.zero,
                border: Border.all(color: theme.border, width: 1.0),
              ),
              child: PremiumArtwork(
                artworkPath: artworkPath,
                artworkBytes: artworkBytes,
                size: 78,
                borderRadius: 0,
                isCircular: false,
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

/// Playlist Card with sharp square mono accent.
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
      borderRadius: BorderRadius.zero,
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
                borderRadius: 0,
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
    final durMs = duration.inMilliseconds;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 62,
        decoration: BoxDecoration(
          color: theme.surfaceRaised,
          border: Border(
            top: BorderSide(color: theme.border, width: 0.8),
            bottom: BorderSide(color: theme.border, width: 0.8),
          ),
        ),
        child: Column(
          children: [
            // Top hairline progress bar
            if (positionListenable != null)
              ValueListenableBuilder<Duration>(
                valueListenable: positionListenable!,
                builder: (context, pos, _) {
                  final fraction = durMs > 0 ? (pos.inMilliseconds / durMs).clamp(0.0, 1.0) : 0.0;
                  return _buildProgressBar(fraction, theme);
                },
              )
            else
              _buildProgressBar(
                durMs > 0 ? (position.inMilliseconds / durMs).clamp(0.0, 1.0) : 0.0,
                theme,
              ),

            // Content row
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: PremiumArtwork(
                        key: ValueKey('mini_art_${song!.id}'),
                        song: song!,
                        artworkPath: song!.artworkPath,
                        artworkBytes: song!.artworkBytes,
                        size: 42,
                        borderRadius: 0,
                      ),
                    ),
                    const SizedBox(width: 12),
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
                              fontFamily: AppTypography.monoFont,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    if (onShuffleToggle != null)
                      IconButton(
                        icon: ThemedIcon(
                          icon: SoniqoIcon.shuffle,
                          size: 18,
                          color: isShuffle ? theme.textPrimary : theme.textTertiary,
                        ),
                        onPressed: onShuffleToggle,
                      ),
                    // Single circular element: Play/Pause button
                    IconButton(
                      icon: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.inverse,
                        ),
                        child: Center(
                          child: ThemedIcon(
                            icon: isPlaying ? SoniqoIcon.pause : SoniqoIcon.play,
                            color: theme.onInverse,
                            size: 18,
                          ),
                        ),
                      ),
                      onPressed: onPlayPause,
                    ),
                    IconButton(
                      icon: ThemedIcon(
                        icon: SoniqoIcon.next,
                        size: 20,
                        color: theme.textPrimary,
                      ),
                      onPressed: onNext,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(double fraction, SoniqoTheme theme) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Container(height: 1.5, width: constraints.maxWidth, color: theme.border),
            Container(height: 1.5, width: constraints.maxWidth * fraction, color: theme.textPrimary),
          ],
        );
      },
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
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '⸸',
                style: TextStyle(
                  color: theme.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                title.toUpperCase(),
                style: AppTypography.sectionHeader.copyWith(
                  color: theme.textPrimary,
                  letterSpacing: 2.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (actionText != null && onAction != null)
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Text(
                '⟨ ${actionText!.toUpperCase()} ⟩',
                style: AppTypography.monoSmall.copyWith(
                  color: theme.textSecondary,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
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
        borderRadius: BorderRadius.zero,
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
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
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
      borderRadius: BorderRadius.zero,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? theme.accentContainer : theme.surface,
          borderRadius: BorderRadius.zero,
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
        borderRadius: BorderRadius.zero,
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
              borderRadius: BorderRadius.zero,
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

/// Helper for showing consistent modal bottom sheets with sharp 0dp mono corners.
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
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
    builder: (ctx) {
      return Container(
        decoration: BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: BorderRadius.zero,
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
                borderRadius: BorderRadius.zero,
              ),
            ),
            Flexible(child: child),
          ],
        ),
      );
    },
  );
}
