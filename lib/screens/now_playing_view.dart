import '../theme/app_theme.dart';
import '../widgets/themed_icon.dart';
import '../widgets/themed_hero_scene.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../models/song.dart';
import '../services/audio_player_service.dart';
import '../services/performance_monitor_service.dart';
import '../theme/theme_manager.dart';
import '../utils/dominant_color.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/sleep_timer_sheet.dart';
import '../widgets/song_actions_bottom_sheet.dart';
import '../widgets/themed_player_decks.dart';
import '../widgets/themed_progress_slider.dart';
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

  Color? _dominantColor;
  String? _lastSongId;
  bool _isVinylMode = false;
  bool _isSeeking = false;
  double? _seekPositionMs;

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
    PerformanceMonitorService.instance.setCurrentScreen('Now Playing');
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
      switch (world.id) {
        case 'bloodmoon_horror':
          // Bloodmoon Horror biological heartbeat double-pulse
          HapticFeedback.lightImpact();
          Future.delayed(const Duration(milliseconds: 140), () {
            HapticFeedback.lightImpact();
          });
          break;
        case 'vintage_lofi':
          // Vintage Lo-Fi mechanical cassette key click-clack
          HapticFeedback.selectionClick();
          Future.delayed(const Duration(milliseconds: 90), () {
            HapticFeedback.lightImpact();
          });
          break;
        case 'matrix_hacker':
          // Matrix Hacker crisp terminal keystroke tick
          HapticFeedback.selectionClick();
          break;
        case 'synthwave_80s':
          // Synthwave double burst
          HapticFeedback.lightImpact();
          Future.delayed(const Duration(milliseconds: 80), () {
            HapticFeedback.lightImpact();
          });
          break;
        case 'deep_ocean':
          // Deep Ocean heavy sonar thud
          HapticFeedback.mediumImpact();
          break;
        case 'midnight_jazz':
          // Midnight Jazz warm brass valve tap
          HapticFeedback.mediumImpact();
          break;
        case 'platinum_aurora':
          // Platinum Aurora shimmer tick
          HapticFeedback.selectionClick();
          break;
        case 'nordic_frost':
          // Nordic Frost ice needle tap
          HapticFeedback.lightImpact();
          break;
        case 'sweetheart_romance':
          // Sweetheart Romance gentle soft pulse
          HapticFeedback.lightImpact();
          break;
        case 'obsidian_gold':
        default:
          // Obsidian Gold silky luxury click
          HapticFeedback.selectionClick();
          break;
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
          _dominantColor = null;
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
    final theme = context.soniqo;
    final controller = MusicPlayerScope.of(context);
    final song = controller.currentSong;
    final isReducedMotion = MediaQuery.disableAnimationsOf(context);

    if (song == null) {
      return Scaffold(
        backgroundColor: theme.background,
        appBar: PremiumAppBar(
          title: 'Now Playing',
          leading: IconButton(
            icon: Icon(Icons.keyboard_arrow_down_rounded, size: 28, color: theme.textPrimary),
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
    final dur = controller.currentDuration;
    final durMs = dur.inMilliseconds.toDouble();

    return Scaffold(
      backgroundColor: theme.background,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onVerticalDragEnd: (details) {
          // Swipe down to dismiss
          if (details.primaryVelocity != null && details.primaryVelocity! > 320) {
            Navigator.of(context).pop();
          }
        },
        child: Stack(
          children: [
            // Procedural Hero Scene behind Now Playing (Full World only)
            if (theme.skinLevel.isFullWorld)
              Positioned.fill(
                child: RepaintBoundary(
                  child: ThemedHeroScene(
                    height: double.infinity,
                    opacity: 0.45,
                  ),
                ),
              ),
            Positioned.fill(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      (_dominantColor ?? theme.accentContainer).withAlpha(theme.skinLevel.isFullWorld ? 45 : 85),
                      theme.surface.withAlpha(theme.skinLevel.isFullWorld ? 140 : 200),
                      theme.background.withAlpha(theme.skinLevel.isFullWorld ? 220 : 255),
                    ],
                    stops: const [0.0, 0.42, 1.0],
                  ),
                ),
              ),
            ),
            SafeArea(
            child: Column(
              children: [
                // 1. Custom Top Navigation Bar (Clean single line without icon crowding)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.keyboard_arrow_down_rounded, color: theme.textPrimary, size: 28),
                        tooltip: 'Minimize',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'PLAYING FROM',
                              style: TextStyle(
                                color: theme.accent,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 1),
                            Text(
                              controller.playbackSourceDescription.replaceFirst(RegExp(r'^Playing from\s+', caseSensitive: false), ''),
                              style: TextStyle(
                                color: theme.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.1,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                      // Vinyl / Classic mode toggle
                      IconButton(
                        icon: Icon(
                          _isVinylMode ? Icons.album_rounded : Icons.radio_rounded,
                          color: _isVinylMode ? theme.accent : theme.textPrimary,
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
                        icon: Icon(Icons.queue_music_rounded, color: theme.textPrimary, size: 22),
                        tooltip: 'Queue',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                        onPressed: () => _showQueueBottomSheet(context, controller),
                      ),
                      // Track options menu
                      IconButton(
                        icon: Icon(Icons.more_vert_rounded, color: theme.textPrimary, size: 22),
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
                                            color: (_dominantColor ?? theme.accentContainer).withAlpha(60),
                                            blurRadius: 36,
                                            offset: const Offset(0, 16),
                                            spreadRadius: 2,
                                          ),
                                          BoxShadow(
                                            color: theme.background.withValues(alpha: 0.55),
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
                                              key: ValueKey('now_playing_art_${song.id}'),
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
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: theme.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontFamilyFallback: AppTypography.fontFallbacks,
                              ) ?? TextStyle(
                                fontFamily: theme.headingFont,
                                color: theme.textPrimary,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                                height: 1.25,
                                fontFamilyFallback: AppTypography.fontFallbacks,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              song.artist,
                              style: TextStyle(
                                color: theme.textSecondary,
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
                                    color: theme.accentContainer.withAlpha(90),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: theme.accent.withAlpha(140), width: 0.8),
                                  ),
                                  child: Text(
                                    _resolveQualityBadge(song),
                                    style: TextStyle(
                                      color: theme.accent,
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
                                      style: TextStyle(
                                        color: theme.textDisabled,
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
                          icon: ThemedIcon(
                            icon: isFav ? SoniqoIcon.favoriteFilled : SoniqoIcon.favorite,
                            color: isFav ? theme.accent : theme.textDisabled,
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

                // 4. Seekbar and Tabular Timestamps (Isolated RepaintBoundary to eliminate 60fps full-tree rebuilds)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: RepaintBoundary(
                    child: ValueListenableBuilder<Duration>(
                      valueListenable: controller.positionNotifier,
                      builder: (context, livePos, _) {
                        final effectivePos = _isSeeking && _seekPositionMs != null
                            ? Duration(milliseconds: _seekPositionMs!.round())
                            : livePos;
                        final currentPosMs = effectivePos.inMilliseconds.toDouble();
                        final currentSliderVal = durMs > 0 ? currentPosMs.clamp(0.0, durMs) : 0.0;
                        final currentSliderMax = durMs > 0 ? durMs : 1.0;

                        final activeWorld = ThemeManager.instance.activeWorld;

                        return Column(
                          children: [
                            SliderTheme(
                              data: ThemedProgressSlider.resolveTheme(context, world: activeWorld),
                              child: Slider(
                                value: currentSliderVal,
                                min: 0.0,
                                max: currentSliderMax,
                                onChangeStart: (val) {
                                  setState(() {
                                    _isSeeking = true;
                                    _seekPositionMs = val;
                                  });
                                },
                                onChanged: (val) {
                                  setState(() {
                                    _seekPositionMs = val;
                                  });
                                },
                                onChangeEnd: (val) {
                                  setState(() {
                                    _isSeeking = false;
                                    _seekPositionMs = null;
                                  });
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
                                    _formatPosition(effectivePos),
                                    style: TextStyle(
                                      color: theme.textSecondary,
                                      fontSize: 12,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                  Text(
                                    _formatDuration(dur),
                                    style: TextStyle(
                                      color: theme.textSecondary,
                                      fontSize: 12,
                                      fontFeatures: const [FontFeature.tabularFigures()],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 5. Playback Transport Controls (Shuffle, Prev, Play/Pause Morph, Next, 3-state Repeat)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Shuffle button with active indicator and toast
                      IconButton(
                        icon: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          decoration: BoxDecoration(
                            color: controller.isShuffleEnabled ? theme.accentContainer : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: controller.isShuffleEnabled
                                ? Border.all(color: theme.accent.withAlpha(80), width: 1.0)
                                : null,
                          ),
                          child: ThemedIcon(
                            icon: SoniqoIcon.shuffle,
                            color: controller.isShuffleEnabled ? theme.accent : theme.textDisabled,
                            size: 22,
                          ),
                        ),
                        tooltip: controller.isShuffleEnabled ? 'Shuffle: On' : 'Shuffle: Off',
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () {
                          _safeHaptic();
                          controller.toggleShuffle();
                          final isOn = controller.isShuffleEnabled;
                          ScaffoldMessenger.of(context).hideCurrentSnackBar();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 1),
                              backgroundColor: theme.surfaceRaised,
                              content: Text(
                                isOn ? 'Shuffle on' : 'Shuffle off',
                                style: TextStyle(color: theme.textPrimary, fontWeight: FontWeight.w600, fontSize: 13),
                              ),
                            ),
                          );
                        },
                      ),

                      // Previous Track
                      IconButton(
                        icon: ThemedIcon(
                          icon: SoniqoIcon.previous,
                          color: theme.textPrimary,
                          size: 34,
                        ),
                        tooltip: 'Previous',
                        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                        onPressed: () {
                          _safeHaptic();
                          controller.previousSong();
                        },
                      ),

                      // Morphing Play / Pause Central Button with breathing pulse & bespoke world chassis
                      AnimatedBuilder(
                        animation: _glowPulseAnimController,
                        builder: (context, child) {
                          final glowVal = controller.reduceEffects || isReducedMotion
                              ? 0.0
                              : _glowPulseAnimController.value;
                          final blur = 14.0 + (glowVal * 12.0);
                          final spread = glowVal * 3.5;
                          final worldId = theme.pack.id;

                          BoxDecoration btnDeco;
                          if (worldId == 'matrix_hacker') {
                            btnDeco = BoxDecoration(
                              color: theme.surfaceRaised,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: theme.accent, width: 2.0),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.accent.withAlpha(controller.isPlaying ? (100 + (glowVal * 70).toInt()) : 60),
                                  blurRadius: blur,
                                  spreadRadius: spread,
                                ),
                              ],
                            );
                          } else if (worldId == 'vintage_lofi') {
                            btnDeco = BoxDecoration(
                              color: theme.accent,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: theme.accentDeep, width: 2.2),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.accentDeep.withAlpha(controller.isPlaying ? 120 : 60),
                                  blurRadius: blur,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            );
                          } else if (worldId == 'sweetheart_romance') {
                            btnDeco = BoxDecoration(
                              color: theme.accent,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: theme.border, width: 1.8),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.accent.withAlpha(controller.isPlaying ? 100 : 50),
                                  blurRadius: blur,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            );
                          } else if (worldId == 'synthwave_80s') {
                            btnDeco = BoxDecoration(
                              color: theme.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: theme.secondaryAccent ?? theme.accent, width: 2.0),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.accent.withAlpha(controller.isPlaying ? 140 : 70),
                                  blurRadius: blur,
                                  spreadRadius: spread,
                                ),
                                BoxShadow(
                                  color: (theme.secondaryAccent ?? theme.accent).withAlpha(controller.isPlaying ? 90 : 40),
                                  blurRadius: blur * 1.4,
                                  spreadRadius: spread * 1.2,
                                ),
                              ],
                            );
                          } else if (worldId == 'nordic_frost') {
                            btnDeco = BoxDecoration(
                              color: theme.accent,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: theme.surfaceRaised, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.accent.withAlpha(controller.isPlaying ? 110 : 55),
                                  blurRadius: blur,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            );
                          } else if (worldId == 'platinum_aurora') {
                            btnDeco = BoxDecoration(
                              color: theme.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: theme.secondaryAccent ?? theme.accent, width: 2.2),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.accent.withAlpha(controller.isPlaying ? 100 : 50),
                                  blurRadius: blur,
                                  spreadRadius: spread,
                                ),
                              ],
                            );
                          } else {
                            btnDeco = BoxDecoration(
                              color: theme.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: theme.accentDeep.withAlpha(120), width: 1.8),
                              boxShadow: [
                                BoxShadow(
                                  color: theme.accent.withAlpha(controller.isPlaying ? (100 + (glowVal * 70).toInt()) : 60),
                                  blurRadius: blur,
                                  spreadRadius: spread,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            );
                          }

                          return Container(
                            width: 68,
                            height: 68,
                            decoration: btnDeco,
                            child: child,
                          );
                        },
                        child: IconButton(
                          icon: AnimatedIcon(
                            icon: AnimatedIcons.play_pause,
                            progress: _playPauseAnimController,
                            color: theme.onAccent,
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
                        icon: ThemedIcon(
                          icon: SoniqoIcon.next,
                          color: theme.textPrimary,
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
                            ThemedIcon(
                              icon: controller.repeatMode == PlaybackRepeatMode.one
                                  ? SoniqoIcon.repeatOne
                                  : SoniqoIcon.repeat,
                              color: controller.repeatMode != PlaybackRepeatMode.off
                                  ? theme.accent
                                  : theme.textDisabled,
                              size: 24,
                            ),
                            if (controller.repeatMode != PlaybackRepeatMode.off)
                              Positioned(
                                bottom: 0,
                                child: Container(
                                  width: 4,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: theme.accent,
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
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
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
                            color: controller.isSleepTimerActive ? theme.accentContainer : theme.surfaceRaised,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: controller.isSleepTimerActive ? theme.accent : theme.border,
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                size: 15,
                                color: controller.isSleepTimerActive ? theme.accent : theme.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                controller.isSleepTimerActive ? 'Timer Active' : 'Sleep Timer',
                                style: TextStyle(
                                  color: controller.isSleepTimerActive ? theme.accent : theme.textSecondary,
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
                            color: theme.surfaceRaised,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: theme.border, width: 0.8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.equalizer_rounded, size: 15, color: theme.textSecondary),
                              const SizedBox(width: 6),
                              Text(
                                'Equalizer',
                                style: TextStyle(
                                  color: theme.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  }

  static String _formatDuration(Duration d) {
    if (d <= Duration.zero) return '--:--';
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  static String _formatPosition(Duration d) {
    if (d < Duration.zero) return '0:00';
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void _showQueueBottomSheet(BuildContext context, MusicPlayerController controller) {
    showPremiumBottomSheet(
      context: context,
      child: _ThemedQueueSheet(controller: controller),
    );
  }

  Widget _buildVinylTurntable(Song song, double side, bool isReducedMotion, MusicPlayerController controller) {
    final shouldSpin = controller.isPlaying && !controller.reduceEffects && !isReducedMotion;
    if (shouldSpin) {
      if (!_vinylAnimController.isAnimating) {
        _vinylAnimController.repeat();
      }
    } else {
      if (_vinylAnimController.isAnimating) {
        _vinylAnimController.stop();
      }
    }

    final songDuration = song.duration;
    final progress = (songDuration.inMilliseconds > 0)
        ? (controller.currentPosition.inMilliseconds / songDuration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    final activeWorld = ThemeManager.instance.activeWorld;

    return ThemedPlayerDeck(
      world: activeWorld,
      song: song,
      size: side,
      isPlaying: controller.isPlaying,
      progress: progress,
      rotationAnimation: _vinylAnimController,
      reduceEffects: isReducedMotion || controller.reduceEffects,
    );
  }
}

class _PlayingBarsIndicator extends StatefulWidget {
  final Color color;
  final bool isPlaying;
  final bool reduceEffects;

  const _PlayingBarsIndicator({
    required this.color,
    required this.isPlaying,
    required this.reduceEffects,
  });

  @override
  State<_PlayingBarsIndicator> createState() => _PlayingBarsIndicatorState();
}

class _PlayingBarsIndicatorState extends State<_PlayingBarsIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    if (widget.isPlaying && !widget.reduceEffects) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _PlayingBarsIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !widget.reduceEffects) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      if (_controller.isAnimating) _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isPlaying) {
      return Icon(Icons.volume_up_rounded, color: widget.color, size: 18);
    }
    if (widget.reduceEffects) {
      return Icon(Icons.graphic_eq_rounded, color: widget.color, size: 18);
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final h1 = 6.0 + 8.0 * (0.5 + 0.5 * math.sin(t * math.pi * 2));
        final h2 = 6.0 + 10.0 * (0.5 + 0.5 * math.sin((t + 0.33) * math.pi * 2));
        final h3 = 6.0 + 7.0 * (0.5 + 0.5 * math.sin((t + 0.66) * math.pi * 2));
        return SizedBox(
          width: 18,
          height: 18,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildBar(h1),
              _buildBar(h2),
              _buildBar(h3),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBar(double height) {
    return Container(
      width: 3,
      height: height.clamp(4.0, 18.0),
      decoration: BoxDecoration(
        color: widget.color,
        borderRadius: BorderRadius.circular(1.5),
      ),
    );
  }
}

class _ThemedQueueSheet extends StatefulWidget {
  final MusicPlayerController controller;

  const _ThemedQueueSheet({required this.controller});

  @override
  State<_ThemedQueueSheet> createState() => _ThemedQueueSheetState();
}

class _ThemedQueueSheetState extends State<_ThemedQueueSheet> {
  bool _showHistory = false;

  void _safeHaptic() {
    try {
      HapticFeedback.lightImpact();
    } catch (_) {}
  }

  String _formatRemaining(Duration d) {
    if (d <= Duration.zero) return '0m';
    final hours = d.inHours;
    final minutes = d.inMinutes % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final controller = widget.controller;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final queue = controller.playbackQueue;
        final curIdx = controller.currentIndex.clamp(0, queue.isEmpty ? 0 : queue.length - 1).toInt();
        final totalCount = queue.length;

        var remainingDuration = Duration.zero;
        if (queue.isNotEmpty && curIdx >= 0 && curIdx < queue.length) {
          for (int i = curIdx; i < queue.length; i++) {
            remainingDuration += queue[i].duration;
          }
        }

        final playedCount = curIdx;
        final upcomingCount = (queue.length - curIdx).clamp(0, queue.length).toInt();

        return Container(
          height: MediaQuery.of(context).size.height * 0.72,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: theme.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Queue ($totalCount)',
                          style: TextStyle(
                            color: theme.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${controller.playbackSourceDescription} • ${_formatRemaining(remainingDuration)} remaining',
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
                  IconButton(
                    icon: Icon(
                      Icons.shuffle_rounded,
                      size: 20,
                      color: controller.isShuffleEnabled ? theme.accent : theme.textSecondary,
                    ),
                    tooltip: 'Reshuffle upcoming',
                    onPressed: () {
                      _safeHaptic();
                      controller.reshuffleUpcoming();
                      ScaffoldMessenger.of(context).removeCurrentSnackBar();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Queue reshuffled'),
                          behavior: SnackBarBehavior.floating,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  TextButton(
                    onPressed: queue.isEmpty
                        ? null
                        : () {
                            _safeHaptic();
                            final savedQueue = List<Song>.from(controller.playbackQueue);
                            final savedIndex = controller.currentIndex;
                            controller.clearQueue();
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).removeCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Queue cleared'),
                                behavior: SnackBarBehavior.floating,
                                duration: const Duration(seconds: 4),
                                action: SnackBarAction(
                                  label: 'Undo',
                                  textColor: theme.accent,
                                  onPressed: () {
                                    controller.restoreSavedQueue(savedQueue, savedIndex);
                                  },
                                ),
                              ),
                            );
                          },
                    child: Text('Clear', style: TextStyle(color: theme.accentDeep, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              Divider(color: theme.border, height: 16),
              Expanded(
                child: queue.isEmpty
                    ? const PremiumEmptyState(
                        title: 'Queue is Empty',
                        message: 'Add songs to your queue to keep the music playing.',
                      )
                    : Column(
                        children: [
                          if (playedCount > 0) ...[
                            InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                setState(() {
                                  _showHistory = !_showHistory;
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                                child: Row(
                                  children: [
                                    Icon(
                                      _showHistory ? Icons.expand_more_rounded : Icons.chevron_right_rounded,
                                      color: theme.textSecondary,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Played ($playedCount)',
                                      style: TextStyle(
                                        color: theme.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_showHistory)
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxHeight: 140),
                                child: ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: playedCount,
                                  itemBuilder: (context, hIdx) {
                                    final hSong = queue[hIdx];
                                    return Opacity(
                                      opacity: 0.55,
                                      child: ListTile(
                                        dense: true,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                                        leading: PremiumArtwork(
                                          artworkPath: hSong.artworkPath,
                                          artworkBytes: hSong.artworkBytes,
                                          size: 32,
                                          borderRadius: 4,
                                        ),
                                        title: Text(
                                          hSong.title,
                                          style: TextStyle(color: theme.textPrimary, fontSize: 13),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        subtitle: Text(
                                          hSong.artist,
                                          style: TextStyle(color: theme.textSecondary, fontSize: 11),
                                          maxLines: 1,
                                        ),
                                        onTap: () {
                                          _safeHaptic();
                                          controller.playQueueItem(hIdx);
                                        },
                                      ),
                                    );
                                  },
                                ),
                              ),
                            Divider(color: theme.border.withAlpha(80), height: 8),
                          ],
                          Expanded(
                            child: ReorderableListView.builder(
                              itemCount: upcomingCount,
                              onReorderItem: (oldRelIdx, newRelIdx) {
                                _safeHaptic();
                                final oldAbs = curIdx + oldRelIdx;
                                final newAbs = curIdx + newRelIdx;
                                controller.reorderQueueDirect(oldAbs, newAbs);
                              },
                              itemBuilder: (context, relIdx) {
                                final absIdx = curIdx + relIdx;
                                final qSong = queue[absIdx];
                                final isCur = relIdx == 0;

                                return Dismissible(
                                  key: ValueKey('q_${qSong.id}_$absIdx'),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 16),
                                    color: theme.accentDeep.withAlpha(50),
                                    child: Icon(Icons.delete_rounded, color: theme.accentDeep),
                                  ),
                                  onDismissed: (_) {
                                    _safeHaptic();
                                    final removedSong = qSong;
                                    final removedIdx = absIdx;
                                    controller.removeFromQueue(removedIdx);
                                    ScaffoldMessenger.of(context).removeCurrentSnackBar();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Removed "${removedSong.title}" from queue'),
                                        behavior: SnackBarBehavior.floating,
                                        duration: const Duration(seconds: 4),
                                        action: SnackBarAction(
                                          label: 'Undo',
                                          textColor: theme.accent,
                                          onPressed: () {
                                            controller.insertIntoQueue(removedIdx, removedSong);
                                          },
                                        ),
                                      ),
                                    );
                                  },
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                                    leading: PremiumArtwork(
                                      artworkPath: qSong.artworkPath,
                                      artworkBytes: qSong.artworkBytes,
                                      size: 40,
                                      borderRadius: 6,
                                    ),
                                    title: Text(
                                      qSong.title,
                                      style: TextStyle(
                                        color: isCur ? theme.accent : theme.textPrimary,
                                        fontWeight: isCur ? FontWeight.w700 : FontWeight.w500,
                                        fontSize: 14,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: Text(
                                      qSong.artist,
                                      style: TextStyle(color: theme.textSecondary, fontSize: 12),
                                      maxLines: 1,
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (isCur) ...[
                                          _PlayingBarsIndicator(
                                            color: theme.accent,
                                            isPlaying: controller.isPlaying,
                                            reduceEffects: controller.reduceEffects,
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        ReorderableDragStartListener(
                                          index: relIdx,
                                          child: Icon(Icons.drag_handle_rounded, color: theme.textDisabled, size: 20),
                                        ),
                                      ],
                                    ),
                                    onTap: () {
                                      _safeHaptic();
                                      controller.playQueueItem(absIdx);
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
