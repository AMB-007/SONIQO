import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import 'monochrome_artwork.dart';
import 'music_player_scope.dart';
import 'themed_icon.dart';

/// Full-screen or modal dialog player inspection view with real seekable progress.
class FullPlayerDialog extends StatelessWidget {
  final Song song;

  const FullPlayerDialog({super.key, required this.song});

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? AppColors.grey12 : AppColors.pureWhite;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;
    final isFav = controller.isFavorite(song.id);

    final currentSong = controller.currentSong ?? song;
    final currentPos = controller.currentPosition;
    final totalDur = controller.currentDuration;

    final maxMs = totalDur.inMilliseconds > 0
        ? totalDur.inMilliseconds.toDouble()
        : 1.0;
    final currentMs = currentPos.inMilliseconds.toDouble().clamp(0.0, maxMs);

    return Dialog(
      backgroundColor: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: borderColor, width: 1),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(28.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header with format indicator and close button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        'NOW PLAYING',
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.grey24 : AppColors.greyF5,
                          borderRadius: BorderRadius.zero,
                          border: Border.all(color: borderColor, width: 0.8),
                        ),
                        child: Text(
                          currentSong.fileFormat,
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    tooltip: 'Close full player',
                    color: secondaryTextColor,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Large Monochrome artwork
              MonochromeArtwork(
                size: 200,
                borderRadius: 10,
                song: currentSong,
                artworkBytes: currentSong.artworkBytes,
                artworkPath: currentSong.artworkPath,
                icon: Icons.graphic_eq_rounded,
              ),
              const SizedBox(height: 24),

              // Title and artist
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentSong.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: primaryTextColor,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${currentSong.artist} • ${currentSong.album}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: secondaryTextColor,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: ThemedIcon(
                      icon: isFav
                          ? SoniqoIcon.favoriteFilled
                          : SoniqoIcon.favorite,
                      color: primaryTextColor,
                      size: 22,
                    ),
                    tooltip: isFav
                        ? 'Remove from favorites'
                        : 'Add to favorites',
                    onPressed: () => controller.toggleFavorite(currentSong.id),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Error or Notice Banner if present
              if (controller.playbackErrorMessage != null ||
                  controller.statusNotice != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.grey24 : AppColors.greyF5,
                    borderRadius: BorderRadius.zero,
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Text(
                    controller.playbackErrorMessage ?? controller.statusNotice!,
                    style: TextStyle(
                      color: primaryTextColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Real Seekable Progress Bar
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 4,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  activeTrackColor: primaryTextColor,
                  inactiveTrackColor: isDark
                      ? AppColors.grey24
                      : AppColors.greyD9,
                  thumbColor: primaryTextColor,
                  overlayColor: Colors.transparent,
                ),
                child: Slider(
                  value: currentMs,
                  min: 0.0,
                  max: maxMs,
                  onChanged: totalDur > Duration.zero
                      ? (val) {
                          controller.seekTo(
                            Duration(milliseconds: val.round()),
                          );
                        }
                      : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(currentPos),
                      style: TextStyle(color: secondaryTextColor, fontSize: 12),
                    ),
                    Text(
                      _formatDuration(totalDur),
                      style: TextStyle(color: secondaryTextColor, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Playback controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: ThemedIcon(
                      icon: SoniqoIcon.previous,
                      color: primaryTextColor,
                      size: 28,
                    ),
                    tooltip: 'Previous track',
                    onPressed: () => controller.previousSong(),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? AppColors.grey33 : AppColors.greyD9,
                        width: 1.0,
                      ),
                    ),
                    child: IconButton(
                      icon: ThemedIcon(
                        icon: controller.isPlaying
                            ? SoniqoIcon.pause
                            : SoniqoIcon.play,
                        color: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                        size: 26,
                      ),
                      tooltip: controller.isPlaying ? 'Pause' : 'Play',
                      onPressed: () => controller.togglePlayPause(),
                    ),
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    icon: ThemedIcon(
                      icon: SoniqoIcon.next,
                      color: primaryTextColor,
                      size: 28,
                    ),
                    tooltip: 'Next track',
                    onPressed: () => controller.nextSong(),
                  ),
                ],
              ),
              if (currentSong.filePath != null) ...[
                const SizedBox(height: 16),
                Text(
                  currentSong.filePath!,
                  style: TextStyle(color: secondaryTextColor, fontSize: 10),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
