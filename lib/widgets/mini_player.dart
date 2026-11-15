import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'full_player_dialog.dart';
import 'monochrome_artwork.dart';
import 'music_player_scope.dart';
import 'themed_icon.dart';

/// Persistent bottom mini player widget with real playback state and seekable progress.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? AppColors.grey1A : AppColors.pureWhite;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;

    final song = controller.currentSong;
    final isFav = song != null && controller.isFavorite(song.id);

    final currentPos = controller.currentPosition;
    final totalDur = controller.currentDuration;
    final progressFraction = totalDur > Duration.zero
        ? (currentPos.inMilliseconds / totalDur.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 640;

        return Material(
          color: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Real playback progress line
              if (song != null)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (details) {
                    final box = context.findRenderObject() as RenderBox?;
                    if (box != null && totalDur > Duration.zero) {
                      final localX = details.localPosition.dx;
                      final ratio = (localX / box.size.width).clamp(0.0, 1.0);
                      final seekMs = (ratio * totalDur.inMilliseconds).round();
                      controller.seekTo(Duration(milliseconds: seekMs));
                    }
                  },
                  onTapDown: (details) {
                    final box = context.findRenderObject() as RenderBox?;
                    if (box != null && totalDur > Duration.zero) {
                      final localX = details.localPosition.dx;
                      final ratio = (localX / box.size.width).clamp(0.0, 1.0);
                      final seekMs = (ratio * totalDur.inMilliseconds).round();
                      controller.seekTo(Duration(milliseconds: seekMs));
                    }
                  },
                  child: SizedBox(
                    height: 3,
                    child: LinearProgressIndicator(
                      value: progressFraction,
                      backgroundColor: isDark
                          ? AppColors.grey24
                          : AppColors.greyD9,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        primaryTextColor,
                      ),
                      minHeight: 3,
                    ),
                  ),
                ),

              // Status notice or error banner if present
              if (controller.playbackErrorMessage != null ||
                  controller.statusNotice != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.grey24 : AppColors.greyD9,
                    border: Border(
                      bottom: BorderSide(color: borderColor, width: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        controller.playbackErrorMessage != null
                            ? Icons.error_outline_rounded
                            : Icons.info_outline_rounded,
                        size: 14,
                        color: primaryTextColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          controller.playbackErrorMessage ??
                              controller.statusNotice!,
                          style: TextStyle(
                            color: primaryTextColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      InkWell(
                        onTap: () => controller.clearStatusNotice(),
                        child: Icon(
                          Icons.close_rounded,
                          size: 14,
                          color: secondaryTextColor,
                        ),
                      ),
                    ],
                  ),
                ),

              // Main player bar
              InkWell(
                onTap: song != null
                    ? () {
                        showDialog(
                          context: context,
                          builder: (ctx) => FullPlayerDialog(song: song),
                        );
                      }
                    : null,
                child: Container(
                  height: 72,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: bgColor,
                    border: Border(
                      top: BorderSide(color: borderColor, width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      // Left: Artwork and Track Info
                      Expanded(
                        flex: isNarrow ? 3 : 2,
                        child: Row(
                          children: [
                            MonochromeArtwork(
                              size: 44,
                              borderRadius: 6,
                              song: song,
                              artworkBytes: song?.artworkBytes,
                              artworkPath: song?.artworkPath,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    song?.title ?? 'Nothing playing',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: primaryTextColor,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    song != null
                                        ? '${song.artist} • ${song.album}'
                                        : 'Choose a song from your library.',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: secondaryTextColor,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Center: Playback Controls
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.skip_previous_rounded,
                              size: 22,
                            ),
                            color: primaryTextColor,
                            tooltip: 'Previous song',
                            onPressed: () => controller.previousSong(),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.pureWhite
                                  : AppColors.pureBlack,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: ThemedIcon(
                                icon: controller.isPlaying
                                    ? SoniqoIcon.pause
                                    : SoniqoIcon.play,
                                color: isDark
                                    ? AppColors.pureBlack
                                    : AppColors.pureWhite,
                                size: 20,
                              ),
                              tooltip: controller.isPlaying ? 'Pause' : 'Play',
                              onPressed: () => controller.togglePlayPause(),
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            icon: ThemedIcon(
                              icon: SoniqoIcon.next,
                              color: primaryTextColor,
                              size: 20,
                            ),
                            tooltip: 'Next song',
                            onPressed: () => controller.nextSong(),
                          ),
                        ],
                      ),

                      // Right: Favorite, Queue & Volume
                      if (!isNarrow)
                        Expanded(
                          flex: 2,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (song != null)
                                IconButton(
                                  icon: ThemedIcon(
                                    icon: isFav
                                        ? SoniqoIcon.favoriteFilled
                                        : SoniqoIcon.favorite,
                                    color: isFav
                                        ? primaryTextColor
                                        : secondaryTextColor,
                                    size: 18,
                                  ),
                                  color: primaryTextColor,
                                  tooltip: isFav
                                      ? 'Remove favorite'
                                      : 'Add to favorites',
                                  onPressed: () =>
                                      controller.toggleFavorite(song.id),
                                ),
                              IconButton(
                                icon: Icon(
                                  Icons.queue_music_rounded,
                                  size: 18,
                                  color: controller.isQueueVisible
                                      ? primaryTextColor
                                      : secondaryTextColor,
                                ),
                                tooltip:
                                    'Playback Queue (${controller.playbackQueue.length})',
                                onPressed: () => controller.toggleQueue(),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                controller.volume > 0
                                    ? Icons.volume_up_rounded
                                    : Icons.volume_off_rounded,
                                size: 18,
                                color: secondaryTextColor,
                              ),
                              SizedBox(
                                width: 88,
                                child: SliderTheme(
                                  data: SliderThemeData(
                                    trackHeight: 3,
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 5,
                                    ),
                                    activeTrackColor: primaryTextColor,
                                    inactiveTrackColor: borderColor,
                                    thumbColor: primaryTextColor,
                                    overlayColor: Colors.transparent,
                                  ),
                                  child: Slider(
                                    value: controller.volume,
                                    min: 0.0,
                                    max: 1.0,
                                    onChanged: (v) => controller.setVolume(v),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (song != null)
                        IconButton(
                          icon: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 20,
                          ),
                          color: primaryTextColor,
                          tooltip: isFav
                              ? 'Remove favorite'
                              : 'Add to favorites',
                          onPressed: () => controller.toggleFavorite(song.id),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
