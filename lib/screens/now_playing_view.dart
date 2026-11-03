import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../models/song.dart';
import '../services/audio_player_service.dart';
import '../services/ambient_sound_service.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';
import '../utils/dominant_color.dart';
import '../widgets/ambient_mixer_sheet.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/song_actions_bottom_sheet.dart';
import '../widgets/themed_disc_painter.dart';
import '../widgets/tilt_sheen_layer.dart';
import 'equalizer_view.dart';

/// Full-screen luxury Monochrome Now Playing experience with dynamic ambient color,
/// motion system, morphing play/pause, swipe gestures, queue management, and sleep timer.
class NowPlayingView extends StatefulWidget {
  const NowPlayingView({super.key});

  @override
  State<NowPlayingView> createState() => _NowPlayingViewState();
}

class _NowPlayingViewState extends State<NowPlayingView> with TickerProviderStateMixin {
  late final AnimationController _favAnimController;
  late final Animation<double> _favScaleAnimation;
  late final AnimationController _playPauseAnimController;
  late final AnimationController _vinylAnimController;
  late final AnimationController _glowPulseAnimController;
  late final AnimationController _needleDropController;

  Color _dominantColor = AppColors.accentContainer;
  String? _lastSongId;
  bool _isVinylMode = false;
  double _lastScrubHapticTick = 0.0;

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

    _playPauseAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );

    _vinylAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );

    _needleDropController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _glowPulseAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _favAnimController.dispose();
    _playPauseAnimController.dispose();
    _vinylAnimController.dispose();
    _needleDropController.dispose();
    _glowPulseAnimController.dispose();
    super.dispose();
  }

  void _triggerFavAnimation() {
    _favAnimController.forward(from: 0.0);
  }

  String _resolveQualityBadge(Song song) {
    final format = song.fileFormat.toUpperCase();
    final path = song.filePath?.toUpperCase() ?? '';
    if (format.contains('FLAC') || path.endsWith('.FLAC')) {
      return 'FLAC 24-bit Hi-Res';
    }
    if (format.contains('WAV') || path.endsWith('.WAV')) {
      return 'WAV Lossless';
    }
    if (format.contains('AAC') || path.endsWith('.AAC') || path.endsWith('.M4A')) {
      return 'AAC 256 kbps';
    }
    if (format.contains('OGG') || path.endsWith('.OGG')) {
      return 'OGG Vorbis';
    }
    return 'MP3 320 kbps';
  }

  static void _safeHaptic() {
    try {
      final world = ThemeManager.instance.activeWorld;
      if (world.id == ThemedWorlds.bloodmoonHorror.id) {
        // Bloodmoon Horror heartbeat double-pulse haptic
        HapticFeedback.lightImpact();
        Future.delayed(const Duration(milliseconds: 140), () {
          HapticFeedback.lightImpact();
        });
      } else {
        HapticFeedback.lightImpact();
      }
    } catch (_) {}
  }

  void _updateDominantColor(Song song) {
    if (_lastSongId == song.id) return;
    _lastSongId = song.id;

    DominantColorExtractor.extractColor(
      key: song.id,
      bytes: song.artworkBytes,
      path: song.artworkPath,
    ).then((color) {
      if (mounted) {
        setState(() {
          _dominantColor = color;
        });
      }
    }).catchError((_) {
      if (mounted) {
        setState(() {
          _dominantColor = AppColors.accentContainer;
        });
      }
    });
  }

  void _syncPlayPauseAnimation(bool isPlaying, bool isReducedMotion) {
    if (isReducedMotion) {
      _playPauseAnimController.value = isPlaying ? 1.0 : 0.0;
    } else {
      if (isPlaying) {
        if (!_playPauseAnimController.isCompleted) {
          _playPauseAnimController.forward();
        }
      } else {
        if (!_playPauseAnimController.isDismissed) {
          _playPauseAnimController.reverse();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final song = controller.currentSong;
    final isReducedMotion = MediaQuery.disableAnimationsOf(context);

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

    _updateDominantColor(song);
    _syncPlayPauseAnimation(controller.isPlaying, isReducedMotion);

    final isFav = controller.isFavorite(song.id);
    final pos = controller.currentPosition;
    final dur = controller.currentDuration;
    final posMs = pos.inMilliseconds.toDouble();
    final durMs = dur.inMilliseconds.toDouble();
    final sliderVal = durMs > 0 ? posMs.clamp(0.0, durMs) : 0.0;
    final sliderMax = durMs > 0 ? durMs : 1.0;

    return Scaffold(
      backgroundColor: AppColors.primaryBackground,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragEnd: (details) {
          // Swipe down to dismiss
          if (details.primaryVelocity != null && details.primaryVelocity! > 320) {
            Navigator.of(context).pop();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _dominantColor.withAlpha(85),
                AppColors.surface.withAlpha(200),
                AppColors.primaryBackground,
              ],
              stops: const [0.0, 0.42, 1.0],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // 1. Custom Top Navigation Bar (Clean single line without icon crowding)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.primaryText, size: 28),
                        tooltip: 'Minimize',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Text(
                          controller.playbackSourceDescription,
                          style: const TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.1,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      // Vinyl / Classic mode toggle
                      IconButton(
                        icon: Icon(
                          _isVinylMode ? Icons.album_rounded : Icons.radio_rounded,
                          color: _isVinylMode ? AppColors.accent : AppColors.primaryText,
                          size: 22,
                        ),
                        tooltip: _isVinylMode ? 'Artwork View' : 'Vinyl Turntable View',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        onPressed: () {
                          _safeHaptic();
                          setState(() => _isVinylMode = !_isVinylMode);
                        },
                      ),
                      // Queue button
                      IconButton(
                        icon: const Icon(Icons.queue_music_rounded, color: AppColors.primaryText, size: 22),
                        tooltip: 'Queue',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        onPressed: () => _showQueueBottomSheet(context, controller),
                      ),
                      // Track options menu
                      IconButton(
                        icon: const Icon(Icons.more_vert_rounded, color: AppColors.primaryText, size: 22),
                        tooltip: 'Options',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        onPressed: () => SongActionsBottomSheet.show(context, song),
                      ),
                    ],
                  ),
                ),

                // 2. Middle Area: Large Artwork with ambient shadow and swipe navigation
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    child: Center(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final artWidth = (constraints.maxWidth * 0.80).clamp(200.0, 360.0);
                          final artHeight = math.min(artWidth, constraints.maxHeight * 0.90);
                          final side = math.min(artWidth, artHeight);

                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onHorizontalDragEnd: (details) {
                              if (details.primaryVelocity != null) {
                                if (details.primaryVelocity! < -300) {
                                  // Swiped left -> next song
                                  _safeHaptic();
                                  controller.nextSong();
                                } else if (details.primaryVelocity! > 300) {
                                  // Swiped right -> previous song
                                  _safeHaptic();
                                  controller.previousSong();
                                }
                              }
                            },
                            child: AnimatedScale(
                              scale: isReducedMotion ? 1.0 : (controller.isPlaying ? 1.0 : 0.96),
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutCubic,
                              child: _isVinylMode
                                  ? _buildVinylTurntable(song, side, isReducedMotion, controller)
                                  : Container(
                                      width: side,
                                      height: side,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(20),
                                        boxShadow: [
                                          BoxShadow(
                                            color: _dominantColor.withAlpha(60),
                                            blurRadius: 36,
                                            offset: const Offset(0, 16),
                                            spreadRadius: 2,
                                          ),
                                          BoxShadow(
                                            color: AppColors.background.withValues(alpha: 0.55),
                                            blurRadius: 22,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: Hero(
                                        tag: 'now_playing_art_${song.id}',
                                        child: TiltSheenLayer(
                                          reduceEffects: isReducedMotion || controller.reduceEffects,
                                          borderRadius: BorderRadius.circular(20),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(20),
                                            child: PremiumArtwork(
                                              artworkPath: song.artworkPath,
                                              artworkBytes: song.artworkBytes,
                                              size: side,
                                              borderRadius: 20,
                                              fallbackIcon: Icons.album_rounded,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // 3. Track Info (Title, Artist, and Favorite heart)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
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
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: AppColors.accentContainer.withAlpha(90),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: AppColors.accent.withAlpha(140), width: 0.8),
                                  ),
                                  child: Text(
                                    _resolveQualityBadge(song),
                                    style: const TextStyle(
                                      color: AppColors.accent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                                if (song.album.isNotEmpty && song.album != song.title) ...[
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      song.album,
                                      style: const TextStyle(
                                        color: AppColors.textDisabled,
                                        fontSize: 12,
                                        fontFamily: 'Inter',
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ],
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
                          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                          onPressed: () {
                            _safeHaptic();
                            _triggerFavAnimation();
                            controller.toggleFavorite(song.id);
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // 4. Seekbar and Tabular Timestamps
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: AppColors.accent,
                          inactiveTrackColor: AppColors.surfaceRaised,
                          trackHeight: 3.5,
                          thumbColor: AppColors.accent,
                          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
                          overlayColor: AppColors.accent.withAlpha(30),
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
                        padding: const EdgeInsets.symmetric(horizontal: 8),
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
                ),
                const SizedBox(height: 12),

                // 5. Playback Transport Controls (Shuffle, Prev, Play/Pause Morph, Next, 3-state Repeat)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Shuffle button with active indicator
                      IconButton(
                        icon: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              Icons.shuffle_rounded,
                              color: controller.isShuffleEnabled ? AppColors.accent : AppColors.mutedText,
                              size: 24,
                            ),
                            if (controller.isShuffleEnabled)
                              Positioned(
                                bottom: 0,
                                child: Container(
                                  width: 4,
                                  height: 4,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        tooltip: 'Shuffle',
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () {
                          _safeHaptic();
                          controller.toggleShuffle();
                        },
                      ),

                      // Previous Track
                      IconButton(
                        icon: const Icon(
                          Icons.skip_previous_rounded,
                          color: AppColors.primaryText,
                          size: 34,
                        ),
                        tooltip: 'Previous',
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () {
                          _safeHaptic();
                          controller.previousSong();
                        },
                      ),

                      // Morphing Play / Pause Central Button with breathing gold pulse
                      AnimatedBuilder(
                        animation: _glowPulseAnimController,
                        builder: (context, child) {
                          final glowVal = controller.reduceEffects || isReducedMotion
                              ? 0.0
                              : _glowPulseAnimController.value;
                          final blur = 14.0 + (glowVal * 12.0);
                          final spread = glowVal * 3.5;
                          return Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.accent.withAlpha(controller.isPlaying ? (100 + (glowVal * 70).toInt()) : 60),
                                  blurRadius: blur,
                                  spreadRadius: spread,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: child,
                          );
                        },
                        child: IconButton(
                          icon: AnimatedIcon(
                            icon: AnimatedIcons.play_pause,
                            progress: _playPauseAnimController,
                            color: AppColors.onAccent,
                            size: 36,
                          ),
                          tooltip: controller.isPlaying ? 'Pause' : 'Play',
                          constraints: const BoxConstraints(minWidth: 68, minHeight: 68),
                          onPressed: () {
                            _safeHaptic();
                            controller.togglePlayPause();
                          },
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
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () {
                          _safeHaptic();
                          controller.nextSong();
                        },
                      ),

                      // 3-State Repeat Button (Off, All, One) with badge indicator
                      IconButton(
                        icon: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              controller.repeatMode == PlaybackRepeatMode.one
                                  ? Icons.repeat_one_rounded
                                  : Icons.repeat_rounded,
                              color: controller.repeatMode != PlaybackRepeatMode.off
                                  ? AppColors.accent
                                  : AppColors.mutedText,
                              size: 24,
                            ),
                            if (controller.repeatMode != PlaybackRepeatMode.off)
                              Positioned(
                                bottom: 0,
                                child: Container(
                                  width: 4,
                                  height: 4,
                                  decoration: const BoxDecoration(
                                    color: AppColors.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        tooltip: 'Repeat: ${controller.repeatMode.name}',
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () {
                          _safeHaptic();
                          controller.cycleRepeatMode();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 6. Secondary Quick Actions Row (Sleep Timer & Equalizer)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Sleep Timer Quick Button
                      InkWell(
                        onTap: () {
                          _safeHaptic();
                          SleepTimerSheet.show(context, controller);
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: controller.isSleepTimerActive ? AppColors.accentContainer : AppColors.surfaceRaised,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: controller.isSleepTimerActive ? AppColors.accent : AppColors.divider,
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                size: 15,
                                color: controller.isSleepTimerActive ? AppColors.accent : AppColors.secondaryText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                controller.isSleepTimerActive ? 'Timer Active' : 'Sleep Timer',
                                style: TextStyle(
                                  color: controller.isSleepTimerActive ? AppColors.accent : AppColors.secondaryText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Equalizer Quick Button
                      InkWell(
                        onTap: () {
                          _safeHaptic();
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const EqualizerView()),
                          );
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceRaised,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.divider, width: 0.8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.equalizer_rounded, size: 15, color: AppColors.secondaryText),
                              SizedBox(width: 6),
                              Text(
                                'Equalizer',
                                style: TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Ambience & Focus Soundscape Button
                      AnimatedBuilder(
                        animation: AmbientSoundService.instance,
                        builder: (ctx, _) {
                          final isAmbActive = AmbientSoundService.instance.isAnyAmbientActive;
                          return InkWell(
                            onTap: () {
                              _safeHaptic();
                              AmbientMixerSheet.show(context);
                            },
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: isAmbActive ? AppColors.accentContainer : AppColors.surfaceRaised,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isAmbActive ? AppColors.accent : AppColors.divider,
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.waves_rounded,
                                    size: 15,
                                    color: isAmbActive ? AppColors.accent : AppColors.secondaryText,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isAmbActive ? 'Ambience Active' : 'Ambience',
                                    style: TextStyle(
                                      color: isAmbActive ? AppColors.accent : AppColors.secondaryText,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),
      ),
    );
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
                    _safeHaptic();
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
                        _safeHaptic();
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
                            _safeHaptic();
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
                              _safeHaptic();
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

  Widget _buildVinylTurntable(Song song, double side, bool isReducedMotion, MusicPlayerController controller) {
    final shouldSpin = controller.isPlaying && !controller.reduceEffects && !isReducedMotion;
    if (shouldSpin) {
      if (!_vinylAnimController.isAnimating) {
        _vinylAnimController.repeat();
      }
      if (!_needleDropController.isCompleted && !_needleDropController.isAnimating) {
        _needleDropController.forward().then((_) {
          if (mounted && controller.isPlaying) {
            HapticFeedback.lightImpact();
          }
        });
      }
    } else {
      if (_vinylAnimController.isAnimating) {
        _vinylAnimController.stop();
      }
      if (_needleDropController.value > 0.0 && !_needleDropController.isAnimating) {
        _needleDropController.reverse();
      }
    }

    final songDuration = song.duration;
    final progress = (songDuration.inMilliseconds > 0)
        ? (controller.currentPosition.inMilliseconds / songDuration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return SizedBox(
      width: side,
      height: side,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Parameterized Themed Vinyl Record with Tilt Sheen
          TiltSheenLayer(
            reduceEffects: isReducedMotion || controller.reduceEffects,
            borderRadius: BorderRadius.circular(side / 2),
            child: AnimatedBuilder(
              animation: _vinylAnimController,
              builder: (context, _) {
                final activeWorld = ThemeManager.instance.activeWorld;
                return RepaintBoundary(
                  child: CustomPaint(
                    size: Size(side, side),
                    painter: ThemedDiscPainter(
                      world: activeWorld,
                      rotation: _vinylAnimController.value * 2 * math.pi,
                    ),
                  ),
                );
              },
            ),
          ),

          // Center Label Artwork
          RotationTransition(
            turns: _vinylAnimController,
            child: Container(
              width: side * 0.35,
              height: side * 0.35,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: ThemeManager.instance.activeWorld.accent, width: 1.8),
                boxShadow: [
                  BoxShadow(
                    color: ThemeManager.instance.activeWorld.background.withValues(alpha: 0.3),
                    blurRadius: 8,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PremiumArtwork(
                    artworkPath: song.artworkPath,
                    artworkBytes: song.artworkBytes,
                    size: side * 0.35,
                    borderRadius: side * 0.175,
                  ),
                  // Center Spindle Hole
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ThemeManager.instance.activeWorld.background,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Turntable Tonearm with Needle Drop Animation & Groove Seek Drag
          AnimatedBuilder(
            animation: _needleDropController,
            builder: (context, _) {
              final activeAngle = 0.012 + (progress * 0.053);
              final armTurns = -0.055 + (_needleDropController.value * (activeAngle - (-0.055)));

              return Positioned(
                top: 4,
                right: 8,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (details) {
                    final delta = details.primaryDelta ?? 0.0;
                    if (song.duration.inMilliseconds > 0) {
                      final scrubDeltaMs = (delta / side * song.duration.inMilliseconds).round();
                      final newPosMs = (controller.currentPosition.inMilliseconds + scrubDeltaMs)
                          .clamp(0, song.duration.inMilliseconds);
                      controller.seekTo(Duration(milliseconds: newPosMs));

                      final curProgress = newPosMs / song.duration.inMilliseconds;
                      if ((curProgress - _lastScrubHapticTick).abs() > 0.05) {
                        _lastScrubHapticTick = curProgress;
                        HapticFeedback.selectionClick();
                      }
                    }
                  },
                  child: Transform.rotate(
                    angle: armTurns * 2 * math.pi,
                    alignment: Alignment.topRight,
                    child: SizedBox(
                      width: side * 0.35,
                      height: side * 0.60,
                      child: CustomPaint(
                        painter: _TonearmPainter(
                          color: ThemeManager.instance.activeWorld.accent,
                          accentDeep: ThemeManager.instance.activeWorld.accentDeep,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TonearmPainter extends CustomPainter {
  final Color color;
  final Color accentDeep;

  const _TonearmPainter({required this.color, required this.accentDeep});

  @override
  void paint(Canvas canvas, Size size) {
    final pivotPaint = Paint()
      ..color = accentDeep
      ..style = PaintingStyle.fill;

    final armPaint = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final headPaint = Paint()
      ..color = accentDeep
      ..style = PaintingStyle.fill;

    // Draw base pivot
    final pivotCenter = Offset(size.width - 12, 12);
    canvas.drawCircle(pivotCenter, 9, pivotPaint);
    canvas.drawCircle(pivotCenter, 4, Paint()..color = color);

    // Draw arm path with subtle curve
    final path = Path();
    path.moveTo(pivotCenter.dx, pivotCenter.dy);
    path.lineTo(size.width * 0.45, size.height * 0.65);
    path.lineTo(size.width * 0.35, size.height * 0.90);
    canvas.drawPath(path, armPaint);

    // Draw cartridge headshell
    final headRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(size.width * 0.35, size.height * 0.90),
        width: 14,
        height: 22,
      ),
      const Radius.circular(3),
    );
    canvas.drawRRect(headRect, headPaint);
    canvas.drawRRect(headRect, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1.0);
  }

  @override
  bool shouldRepaint(covariant _TonearmPainter oldDelegate) => false;
}
