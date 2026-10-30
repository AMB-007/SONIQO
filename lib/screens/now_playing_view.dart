import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../services/audio_player_service.dart';
import '../theme/app_theme.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/song_actions_bottom_sheet.dart';
import 'equalizer_view.dart';

/// Full-screen luxury Monochrome Now Playing experience with high-res artwork, seekbar,
/// playback controls, shuffle, repeat, queue management, equalizer, and context actions.
class NowPlayingView extends StatefulWidget {
  const NowPlayingView({super.key});

  @override
  State<NowPlayingView> createState() => _NowPlayingViewState();
}

class _NowPlayingViewState extends State<NowPlayingView> with SingleTickerProviderStateMixin {
  late final AnimationController _favAnimController;
  late final Animation<double> _favScaleAnimation;

  @override
  void initState() {
    super.initState();
    _favAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _favScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _favAnimController, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _favAnimController.dispose();
    super.dispose();
  }

  void _triggerFavAnimation() {
    _favAnimController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final song = controller.currentSong;

    if (song == null) {
      return Scaffold(
        backgroundColor: AppColors.primaryBackground,
        appBar: PremiumAppBar(
          title: 'Now Playing',
          leading: IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 28),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: const PremiumEmptyState(
          title: 'No Song Playing',
          message: 'Select a track from your library to start playback.',
        ),
      );
    }

    final isFav = controller.isFavorite(song.id);
    final pos = controller.currentPosition;
    final dur = controller.currentDuration;
    final posMs = pos.inMilliseconds.toDouble();
    final durMs = dur.inMilliseconds.toDouble();
    final sliderVal = durMs > 0 ? posMs.clamp(0.0, durMs) : 0.0;
    final sliderMax = durMs > 0 ? durMs : 1.0;

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primaryText, size: 30),
          tooltip: 'Minimize',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          children: [
            const Text(
              'NOW PLAYING',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              controller.playbackSourceDescription,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.equalizer_rounded, color: AppColors.silver),
            tooltip: 'Equalizer',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EqualizerView()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.queue_music_rounded, color: AppColors.primaryText),
            tooltip: 'Queue',
            onPressed: () => _showQueueBottomSheet(context, controller),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.primaryText),
            tooltip: 'Options',
            onPressed: () => SongActionsBottomSheet.show(context, song),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1. Responsive Square Artwork Area
              Expanded(
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final side = math.min(constraints.maxWidth, constraints.maxHeight).clamp(180.0, 360.0);
                      return Container(
                        width: side,
                        height: side,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black54,
                              blurRadius: 28,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: PremiumArtwork(
                          artworkPath: song.artworkPath,
                          artworkBytes: song.artworkBytes,
                          size: side,
                          borderRadius: 18,
                          fallbackIcon: Icons.album_rounded,
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Track Title & Artist & Favorite
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            style: const TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              height: 1.25,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            song.artist,
                            style: const TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w400,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    ScaleTransition(
                      scale: _favScaleAnimation,
                      child: IconButton(
                        icon: Icon(
                          isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: isFav ? AppColors.silver : AppColors.mutedText,
                          size: 28,
                        ),
                        tooltip: isFav ? 'Remove from favorites' : 'Add to favorites',
                        onPressed: () {
                          _triggerFavAnimation();
                          controller.toggleFavorite(song.id);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. Playback Seekbar & Tabular Timestamps
              Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppColors.silver,
                      inactiveTrackColor: AppColors.secondaryElevatedSurface,
                      trackHeight: 3.5,
                      thumbColor: AppColors.porcelain,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                      overlayColor: AppColors.silver.withAlpha(25),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                    ),
                    child: Slider(
                      value: sliderVal,
                      min: 0.0,
                      max: sliderMax,
                      onChanged: (val) {
                        controller.seekTo(Duration(milliseconds: val.toInt()));
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(pos),
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 12,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          _formatDuration(dur),
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 12,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 4. Primary Playback Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Shuffle Mode
                  IconButton(
                    icon: Icon(
                      Icons.shuffle_rounded,
                      color: controller.isShuffleEnabled ? AppColors.silver : AppColors.mutedText,
                      size: 24,
                    ),
                    tooltip: 'Shuffle',
                    onPressed: () => controller.toggleShuffle(),
                  ),
                  // Previous Track
                  IconButton(
                    icon: const Icon(
                      Icons.skip_previous_rounded,
                      color: AppColors.primaryText,
                      size: 34,
                    ),
                    tooltip: 'Previous',
                    onPressed: () => controller.previousSong(),
                  ),
                  // Play / Pause Central Button
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      color: AppColors.porcelain,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.silver.withAlpha(45),
                          blurRadius: 18,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: Icon(
                        controller.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        color: AppColors.primaryBackground,
                        size: 36,
                      ),
                      tooltip: controller.isPlaying ? 'Pause' : 'Play',
                      onPressed: () => controller.togglePlayPause(),
                    ),
                  ),
                  // Next Track
                  IconButton(
                    icon: const Icon(
                      Icons.skip_next_rounded,
                      color: AppColors.primaryText,
                      size: 34,
                    ),
                    tooltip: 'Next',
                    onPressed: () => controller.nextSong(),
                  ),
                  // Repeat Mode (Off, All, One)
                  IconButton(
                    icon: Icon(
                      _repeatIcon(controller.repeatMode),
                      color: controller.repeatMode != PlaybackRepeatMode.off
                          ? AppColors.silver
                          : AppColors.mutedText,
                      size: 24,
                    ),
                    tooltip: 'Repeat: ${controller.repeatMode.name}',
                    onPressed: () => controller.cycleRepeatMode(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _repeatIcon(PlaybackRepeatMode mode) {
    switch (mode) {
      case PlaybackRepeatMode.one:
        return Icons.repeat_one_rounded;
      case PlaybackRepeatMode.all:
        return Icons.repeat_rounded;
      case PlaybackRepeatMode.off:
        return Icons.repeat_rounded;
    }
  }

  static String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _showQueueBottomSheet(BuildContext context, MusicPlayerController controller) {
    showPremiumBottomSheet(
      context: context,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.65,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Playback Queue (${controller.playbackQueue.length})',
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    controller.clearQueue();
                    Navigator.of(context).pop();
                  },
                  child: const Text('Clear', style: TextStyle(color: AppColors.silver)),
                ),
              ],
            ),
            const Divider(color: AppColors.subtleBorder),
            Expanded(
              child: controller.playbackQueue.isEmpty
                  ? const PremiumEmptyState(
                      title: 'Queue is Empty',
                      message: 'Add songs to your queue to keep the music playing.',
                    )
                  : ReorderableListView.builder(
                      itemCount: controller.playbackQueue.length,
                      onReorderItem: (oldIndex, newIndex) {
                        controller.reorderQueueDirect(oldIndex, newIndex);
                      },
                      itemBuilder: (context, idx) {
                        final qSong = controller.playbackQueue[idx];
                        final isCur = controller.currentSong?.id == qSong.id;
                        return Dismissible(
                          key: ValueKey('q_${qSong.id}_$idx'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            color: AppColors.error.withAlpha(50),
                            child: const Icon(Icons.delete_rounded, color: AppColors.error),
                          ),
                          onDismissed: (_) {
                            controller.removeFromQueue(idx);
                          },
                          child: ListTile(
                            leading: PremiumArtwork(
                              artworkPath: qSong.artworkPath,
                              artworkBytes: qSong.artworkBytes,
                              size: 40,
                              borderRadius: 6,
                            ),
                            title: Text(
                              qSong.title,
                              style: TextStyle(
                                color: isCur ? AppColors.silver : AppColors.primaryText,
                                fontWeight: isCur ? FontWeight.w700 : FontWeight.w500,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              qSong.artist,
                              style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                              maxLines: 1,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isCur)
                                  const Icon(Icons.volume_up_rounded, color: AppColors.silver, size: 20),
                                const SizedBox(width: 8),
                                const Icon(Icons.drag_handle_rounded, color: AppColors.mutedText, size: 20),
                              ],
                            ),
                            onTap: () {
                              controller.playQueueItem(idx);
                              Navigator.of(context).pop();
                            },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
