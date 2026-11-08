import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../models/song.dart';
import 'theme_manager.dart';
import '../widgets/themed_icon.dart';
import '../widgets/themed_surface.dart';
import '../widgets/premium_components.dart';

/// Abstract strategy defining structural, layout, and visual distinctions
/// across SONIQO's 10 Themed Worlds.
abstract class WorldKit {
  const WorldKit();

  String get id;
  String get name;

  /// Custom bottom navigation bar reflecting the physical design language of the world.
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  });

  /// Custom mini-player with bespoke chassis, meters, and progress indicators.
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  });

  /// Themed card container frame with authentic corner treatments and borders.
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  });

  /// Bespoke Home header with distinct scene integration and typography.
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  });

  /// Section header with theme-specific motifs and ornaments.
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  });

  /// Factory creating the corresponding WorldKit for any theme pack.
  static WorldKit forPack(ThemePack pack) {
    switch (pack.id) {
      case 'midnight_jazz':
        return const MidnightJazzWorldKit();
      case 'nordic_frost':
        return const NordicFrostWorldKit();
      case 'deep_ocean':
        return const DeepOceanWorldKit();
      case 'synthwave_80s':
        return const SynthwaveWorldKit();
      case 'vintage_lofi':
        return const VintageLofiWorldKit();
      case 'bloodmoon_horror':
        return const BloodmoonHorrorWorldKit();
      case 'matrix_hacker':
        return const MatrixHackerWorldKit();
      case 'sweetheart_romance':
        return const SweetheartRomanceWorldKit();
      case 'platinum_aurora':
        return const PlatinumAuroraWorldKit();
      case 'obsidian_gold':
      default:
        return const ObsidianGoldWorldKit();
    }
  }
}

// ============================================================================
// 1. OBSIDIAN GOLD: Art-Deco Luxury, Diamond Facets, Gold Bevels
// ============================================================================
class ObsidianGoldWorldKit extends WorldKit {
  const ObsidianGoldWorldKit();

  @override
  String get id => 'obsidian_gold';
  @override
  String get name => 'Obsidian Gold';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: theme.surface,
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : theme.accent.withAlpha(50),
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildArtDecoTab(context, 0, SoniqoIcon.home, 'Home', currentIndex == 0, onTap),
              _buildArtDecoTab(context, 1, SoniqoIcon.library, 'Library', currentIndex == 1, onTap),
              _buildArtDecoTab(context, 2, SoniqoIcon.playlist, 'Playlists', currentIndex == 2, onTap),
              _buildArtDecoTab(context, 3, SoniqoIcon.equalizer, 'Equalizer', currentIndex == 3, onTap),
              _buildArtDecoTab(context, 4, SoniqoIcon.artist, 'Profile', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArtDecoTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(20),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isSelected && !theme.skinLevel.isMinimal)
              Container(
                width: 14,
                height: 2,
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: theme.accent,
                  borderRadius: BorderRadius.circular(1),
                  boxShadow: [
                    BoxShadow(color: theme.accent.withAlpha(120), blurRadius: 4),
                  ],
                ),
              ),
            ThemedIcon(
              icon: icon,
              size: 20,
              color: isSelected ? theme.accent : theme.textDisabled,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: theme.bodyFont,
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? theme.accent : theme.textDisabled,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: context.soniqo.accent.withAlpha(60),
      borderRadius: BorderRadius.circular(14),
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    final theme = context.soniqo;
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(16),
      customBorderColor: theme.skinLevel.isMinimal ? theme.border : theme.accent.withAlpha(50),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: greeting,
      onSearch: onSearch,
      onImport: onImport,
      ornament: '◆',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, title, actionText, onAction, '◆');
  }
}

// ============================================================================
// 2. MIDNIGHT JAZZ: Espresso Leather, Brass Rivets & Warm Amber Club
// ============================================================================
class MidnightJazzWorldKit extends WorldKit {
  const MidnightJazzWorldKit();

  @override
  String get id => 'midnight_jazz';
  @override
  String get name => 'Midnight Jazz';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF140D0A),
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : const Color(0xFF4A3423),
            width: 1.2,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildJazzTab(context, 0, SoniqoIcon.home, 'Lounge', currentIndex == 0, onTap),
              _buildJazzTab(context, 1, SoniqoIcon.library, 'Records', currentIndex == 1, onTap),
              _buildJazzTab(context, 2, SoniqoIcon.playlist, 'Sets', currentIndex == 2, onTap),
              _buildJazzTab(context, 3, SoniqoIcon.equalizer, 'Acoustics', currentIndex == 3, onTap),
              _buildJazzTab(context, 4, SoniqoIcon.artist, 'Musician', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJazzTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(25),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ThemedIcon(
              icon: icon,
              size: 20,
              color: isSelected ? theme.accent : const Color(0xFF8C7362),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                color: isSelected ? theme.accent : const Color(0xFF8C7362),
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: const Color(0xFF5A3E2A),
      borderRadius: BorderRadius.circular(12),
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(14),
      customBorderColor: const Color(0xFF3D2A1C),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: greeting,
      onSearch: onSearch,
      onImport: onImport,
      ornament: '🎷',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, title, actionText, onAction, '♩');
  }
}

// ============================================================================
// 3. NORDIC FROST: Glacial Cyan, Crystalline 60-degree Cuts & Frosted Glass
// ============================================================================
class NordicFrostWorldKit extends WorldKit {
  const NordicFrostWorldKit();

  @override
  String get id => 'nordic_frost';
  @override
  String get name => 'Nordic Frost';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF08121A),
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : const Color(0xFF1B3D54),
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildFrostTab(context, 0, SoniqoIcon.home, 'Fjord', currentIndex == 0, onTap),
              _buildFrostTab(context, 1, SoniqoIcon.library, 'Glacier', currentIndex == 1, onTap),
              _buildFrostTab(context, 2, SoniqoIcon.playlist, 'Aurora', currentIndex == 2, onTap),
              _buildFrostTab(context, 3, SoniqoIcon.equalizer, 'Resonance', currentIndex == 3, onTap),
              _buildFrostTab(context, 4, SoniqoIcon.artist, 'Identity', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFrostTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(30),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ThemedIcon(
              icon: icon,
              size: 20,
              color: isSelected ? theme.accent : const Color(0xFF6B8A9E),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: theme.bodyFont,
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? theme.accent : const Color(0xFF6B8A9E),
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: const Color(0xFF28567A),
      borderRadius: BorderRadius.circular(10),
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(12),
      customBorderColor: const Color(0xFF1E3F57),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: greeting,
      onSearch: onSearch,
      onImport: onImport,
      ornament: '❄',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, title, actionText, onAction, 'ᚱ');
  }
}

// ============================================================================
// 4. DEEP OCEAN: Hydrodynamic Translucent Glass, Bioluminescent Ripples
// ============================================================================
class DeepOceanWorldKit extends WorldKit {
  const DeepOceanWorldKit();

  @override
  String get id => 'deep_ocean';
  @override
  String get name => 'Deep Ocean';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF04121B),
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : const Color(0xFF0D3349),
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildOceanTab(context, 0, SoniqoIcon.home, 'Abyss', currentIndex == 0, onTap),
              _buildOceanTab(context, 1, SoniqoIcon.library, 'Trench', currentIndex == 1, onTap),
              _buildOceanTab(context, 2, SoniqoIcon.playlist, 'Currents', currentIndex == 2, onTap),
              _buildOceanTab(context, 3, SoniqoIcon.equalizer, 'Sonar', currentIndex == 3, onTap),
              _buildOceanTab(context, 4, SoniqoIcon.artist, 'Captain', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOceanTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(25),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ThemedIcon(
              icon: icon,
              size: 20,
              color: isSelected ? theme.accent : const Color(0xFF4A748C),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: theme.bodyFont,
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? theme.accent : const Color(0xFF4A748C),
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: const Color(0xFF0F4766),
      borderRadius: BorderRadius.circular(16),
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(16),
      customBorderColor: const Color(0xFF0A3147),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: greeting,
      onSearch: onSearch,
      onImport: onImport,
      ornament: '≈',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, title, actionText, onAction, '≈');
  }
}

// ============================================================================
// 5. 80s SYNTHWAVE: Angled Neon Tabs, Wireframe Perspective, Skewed Frames
// ============================================================================
class SynthwaveWorldKit extends WorldKit {
  const SynthwaveWorldKit();

  @override
  String get id => 'synthwave_80s';
  @override
  String get name => '80s Synthwave';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF13091F),
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : theme.accent,
            width: 1.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildNeonTab(context, 0, SoniqoIcon.home, 'GRID', currentIndex == 0, onTap),
              _buildNeonTab(context, 1, SoniqoIcon.library, 'TRACKS', currentIndex == 1, onTap),
              _buildNeonTab(context, 2, SoniqoIcon.playlist, 'TAPES', currentIndex == 2, onTap),
              _buildNeonTab(context, 3, SoniqoIcon.equalizer, 'FX-SYNTH', currentIndex == 3, onTap),
              _buildNeonTab(context, 4, SoniqoIcon.artist, 'PILOT', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNeonTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    final color = isSelected ? theme.accent : const Color(0xFF7A4A9E);
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(40),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ThemedIcon(
              icon: icon,
              size: 20,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                color: color,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: context.soniqo.accent,
      borderRadius: BorderRadius.circular(4),
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(6),
      customBorderColor: context.soniqo.accent.withAlpha(120),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: greeting,
      onSearch: onSearch,
      onImport: onImport,
      ornament: '▲',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, title.toUpperCase(), actionText, onAction, '///');
  }
}

// ============================================================================
// 6. VINTAGE LO-FI: Polaroid Washi Tape, Cassette Reel Stickers & Film Grain
// ============================================================================
class VintageLofiWorldKit extends WorldKit {
  const VintageLofiWorldKit();

  @override
  String get id => 'vintage_lofi';
  @override
  String get name => 'Vintage Lo-Fi';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1916),
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : const Color(0xFF42372E),
            width: 1.2,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildLofiTab(context, 0, SoniqoIcon.home, 'Deck', currentIndex == 0, onTap),
              _buildLofiTab(context, 1, SoniqoIcon.library, 'Crate', currentIndex == 1, onTap),
              _buildLofiTab(context, 2, SoniqoIcon.playlist, 'Mixtapes', currentIndex == 2, onTap),
              _buildLofiTab(context, 3, SoniqoIcon.equalizer, 'Filters', currentIndex == 3, onTap),
              _buildLofiTab(context, 4, SoniqoIcon.artist, 'Journal', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLofiTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(25),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ThemedIcon(
              icon: icon,
              size: 20,
              color: isSelected ? theme.accent : const Color(0xFF8F7B6B),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? theme.accent : const Color(0xFF8F7B6B),
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: const Color(0xFF4A3C32),
      borderRadius: BorderRadius.circular(8),
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(10),
      customBorderColor: const Color(0xFF382E26),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: greeting,
      onSearch: onSearch,
      onImport: onImport,
      ornament: '☕',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, title, actionText, onAction, '📼');
  }
}

// ============================================================================
// 7. BLOODMOON HORROR: Gothic Arches, Cracked Stone & Crimson Monoliths
// ============================================================================
class BloodmoonHorrorWorldKit extends WorldKit {
  const BloodmoonHorrorWorldKit();

  @override
  String get id => 'bloodmoon_horror';
  @override
  String get name => 'Bloodmoon Horror';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F0406),
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : const Color(0xFF4A0A14),
            width: 1.2,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildGothicTab(context, 0, SoniqoIcon.home, 'Altar', currentIndex == 0, onTap),
              _buildGothicTab(context, 1, SoniqoIcon.library, 'Crypt', currentIndex == 1, onTap),
              _buildGothicTab(context, 2, SoniqoIcon.playlist, 'Chants', currentIndex == 2, onTap),
              _buildGothicTab(context, 3, SoniqoIcon.equalizer, 'Ritual', currentIndex == 3, onTap),
              _buildGothicTab(context, 4, SoniqoIcon.artist, 'Coven', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGothicTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    final color = isSelected ? theme.accent : const Color(0xFF7A3642);
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(35),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ThemedIcon(
              icon: icon,
              size: 20,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: color,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: const Color(0xFF6B1120),
      borderRadius: BorderRadius.circular(10),
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(10),
      customBorderColor: const Color(0xFF4A0A14),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: greeting,
      onSearch: onSearch,
      onImport: onImport,
      ornament: '☾',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, title, actionText, onAction, '†');
  }
}

// ============================================================================
// 8. MATRIX HACKER: Green Phosphor Scanlines, Monospace Brackets & CLI Tabs
// ============================================================================
class MatrixHackerWorldKit extends WorldKit {
  const MatrixHackerWorldKit();

  @override
  String get id => 'matrix_hacker';
  @override
  String get name => 'Matrix Hacker';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF030A04),
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : theme.accent.withAlpha(120),
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildCliTab(context, 0, SoniqoIcon.home, '01:SYS', currentIndex == 0, onTap),
              _buildCliTab(context, 1, SoniqoIcon.library, '02:BIN', currentIndex == 1, onTap),
              _buildCliTab(context, 2, SoniqoIcon.playlist, '03:QUEUE', currentIndex == 2, onTap),
              _buildCliTab(context, 3, SoniqoIcon.equalizer, '04:DSP', currentIndex == 3, onTap),
              _buildCliTab(context, 4, SoniqoIcon.artist, '05:ROOT', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCliTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    final color = isSelected ? theme.accent : const Color(0xFF1E5E26);
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(30),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ThemedIcon(
              icon: icon,
              size: 20,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              isSelected ? '[$label]' : label,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 9.5,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                color: color,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: context.soniqo.accent.withAlpha(140),
      borderRadius: BorderRadius.zero,
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.zero,
      customBorderColor: context.soniqo.accent.withAlpha(90),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: 'SYS://KERNEL [READY]',
      onSearch: onSearch,
      onImport: onImport,
      ornament: '>_',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, '[$title]', actionText, onAction, '>>');
  }
}

// ============================================================================
// 9. SWEETHEART ROMANCE: True Light Mode, Blush Rose Lace & Heart Stamps
// ============================================================================
class SweetheartRomanceWorldKit extends WorldKit {
  const SweetheartRomanceWorldKit();

  @override
  String get id => 'sweetheart_romance';
  @override
  String get name => 'Sweetheart Romance';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6F8),
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : const Color(0xFFF0BDCA),
            width: 1.2,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildHeartTab(context, 0, SoniqoIcon.home, 'Home', currentIndex == 0, onTap),
              _buildHeartTab(context, 1, SoniqoIcon.library, 'Library', currentIndex == 1, onTap),
              _buildHeartTab(context, 2, SoniqoIcon.playlist, 'Playlists', currentIndex == 2, onTap),
              _buildHeartTab(context, 3, SoniqoIcon.equalizer, 'Equalizer', currentIndex == 3, onTap),
              _buildHeartTab(context, 4, SoniqoIcon.artist, 'Profile', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeartTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    final color = isSelected ? theme.accent : const Color(0xFFB57E8C);
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(20),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ThemedIcon(
              icon: icon,
              size: 20,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
                letterSpacing: 0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: const Color(0xFFF3C6D1),
      borderRadius: BorderRadius.circular(20),
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(18),
      customBorderColor: const Color(0xFFF3C6D1),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: greeting,
      onSearch: onSearch,
      onImport: onImport,
      ornament: '♥',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, title, actionText, onAction, '♥');
  }
}

// ============================================================================
// 10. PLATINUM AURORA: Brushed Titanium Sheen & Polar Aurora Ribbons
// ============================================================================
class PlatinumAuroraWorldKit extends WorldKit {
  const PlatinumAuroraWorldKit();

  @override
  String get id => 'platinum_aurora';
  @override
  String get name => 'Platinum Aurora';

  @override
  Widget buildBottomNavigation(
    BuildContext context, {
    required int currentIndex,
    required ValueChanged<int> onTap,
  }) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF070B10),
        border: Border(
          top: BorderSide(
            color: isMinimal ? theme.border : const Color(0xFF2B3A4A),
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _buildAuroraTab(context, 0, SoniqoIcon.home, 'Orbit', currentIndex == 0, onTap),
              _buildAuroraTab(context, 1, SoniqoIcon.library, 'Archive', currentIndex == 1, onTap),
              _buildAuroraTab(context, 2, SoniqoIcon.playlist, 'Constellation', currentIndex == 2, onTap),
              _buildAuroraTab(context, 3, SoniqoIcon.equalizer, 'Spectrum', currentIndex == 3, onTap),
              _buildAuroraTab(context, 4, SoniqoIcon.artist, 'Identity', currentIndex == 4, onTap),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuroraTab(
    BuildContext context,
    int index,
    SoniqoIcon icon,
    String label,
    bool isSelected,
    ValueChanged<int> onTap,
  ) {
    final theme = context.soniqo;
    final color = isSelected ? theme.accent : const Color(0xFF6B7F96);
    return Expanded(
      child: InkWell(
        onTap: () => onTap(index),
        splashColor: theme.accent.withAlpha(25),
        highlightColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ThemedIcon(
              icon: icon,
              size: 20,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: theme.bodyFont,
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildMiniPlayer(
    BuildContext context, {
    required Song song,
    required bool isPlaying,
    required Duration position,
    required Duration duration,
    ValueNotifier<Duration>? positionListenable,
    required bool isShuffle,
    required VoidCallback onPlayPause,
    required VoidCallback onNext,
    required VoidCallback onTap,
    VoidCallback? onShuffleToggle,
  }) {
    return _buildStandardThemedMiniPlayer(
      context: context,
      song: song,
      isPlaying: isPlaying,
      position: position,
      duration: duration,
      positionListenable: positionListenable,
      isShuffle: isShuffle,
      onPlayPause: onPlayPause,
      onNext: onNext,
      onTap: onTap,
      onShuffleToggle: onShuffleToggle,
      borderColor: const Color(0xFF35485E),
      borderRadius: BorderRadius.circular(16),
    );
  }

  @override
  Widget buildCardFrame(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? margin,
    EdgeInsetsGeometry? padding,
    VoidCallback? onTap,
    double? width,
    double? height,
  }) {
    return ThemedSurface(
      variant: ThemedSurfaceVariant.card,
      margin: margin,
      padding: padding,
      width: width,
      height: height,
      borderRadius: BorderRadius.circular(16),
      customBorderColor: const Color(0xFF283647),
      onTap: onTap,
      child: child,
    );
  }

  @override
  Widget buildHomeHeader(
    BuildContext context, {
    required MusicPlayerController controller,
    required String greeting,
    required VoidCallback onSearch,
    required VoidCallback onImport,
  }) {
    return _buildStandardThemedHeader(
      context: context,
      greeting: greeting,
      onSearch: onSearch,
      onImport: onImport,
      ornament: '✧',
    );
  }

  @override
  Widget buildSectionHeader(
    BuildContext context, {
    required String title,
    String? actionText,
    VoidCallback? onAction,
    IconData? icon,
  }) {
    return _buildHeaderRow(context, title, actionText, onAction, '✧');
  }
}

// ============================================================================
// REUSABLE WORLD BUILDER HELPERS
// ============================================================================

Widget _buildStandardThemedMiniPlayer({
  required BuildContext context,
  required Song song,
  required bool isPlaying,
  required Duration position,
  required Duration duration,
  ValueNotifier<Duration>? positionListenable,
  required bool isShuffle,
  required VoidCallback onPlayPause,
  required VoidCallback onNext,
  required VoidCallback onTap,
  VoidCallback? onShuffleToggle,
  required Color borderColor,
  required BorderRadius borderRadius,
}) {
  final theme = context.soniqo;
  final progress = duration.inMilliseconds > 0
      ? (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0)
      : 0.0;

  return Semantics(
    label: 'Now Playing: ${song.title} by ${song.artist}. Tap to open player.',
    button: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ThemedSurface(
        variant: ThemedSurfaceVariant.miniPlayer,
        height: 64,
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        borderRadius: borderRadius,
        customBorderColor: borderColor,
        child: Column(
          children: [
            RepaintBoundary(
              child: positionListenable != null
                  ? ValueListenableBuilder<Duration>(
                      valueListenable: positionListenable,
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
                    Hero(
                      tag: 'now_playing_art_${song.id}',
                      child: PremiumArtwork(
                        artworkPath: song.artworkPath,
                        artworkBytes: song.artworkBytes,
                        size: 42,
                        borderRadius: 8,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (isPlaying && !theme.skinLevel.isMinimal) ...[
                                Text(
                                  _getMiniPlayerThemedOrnament(ThemeManager.instance.activeWorld.id),
                                  style: TextStyle(
                                    color: theme.accent,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Expanded(
                                child: Text(
                                  song.title,
                                  style: TextStyle(
                                    color: theme.textPrimary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            song.artist,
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

Widget _buildStandardThemedHeader({
  required BuildContext context,
  required String greeting,
  required VoidCallback onSearch,
  required VoidCallback onImport,
  required String ornament,
}) {
  final theme = context.soniqo;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        Text(
          ornament,
          style: TextStyle(
            color: theme.accent,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SONIQO',
                style: TextStyle(
                  color: theme.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3.5,
                ),
              ),
              Text(
                greeting,
                style: TextStyle(
                  color: theme.textSecondary,
                  fontSize: 11,
                  letterSpacing: 0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        ThemedIconButton(
          icon: SoniqoIcon.search,
          color: theme.textPrimary,
          size: 22,
          tooltip: 'Search Library',
          onPressed: onSearch,
        ),
        ThemedIconButton(
          icon: SoniqoIcon.importMusic,
          color: theme.accent,
          size: 22,
          tooltip: 'Import Music',
          onPressed: onImport,
        ),
      ],
    ),
  );
}

Widget _buildHeaderRow(
  BuildContext context,
  String title,
  String? actionText,
  VoidCallback? onAction,
  String motif,
) {
  final theme = context.soniqo;
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(
      children: [
        if (!theme.skinLevel.isMinimal) ...[
          Text(
            motif,
            style: TextStyle(
              color: theme.accent,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: theme.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
        if (actionText != null && onAction != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              actionText,
              style: TextStyle(
                color: theme.accent,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    ),
  );
}

String _getMiniPlayerThemedOrnament(String worldId) {
  switch (worldId) {
    case 'matrix_hacker':
      return '>';
    case 'vintage_lofi':
      return '●';
    case 'synthwave_80s':
      return '▲';
    case 'midnight_jazz':
      return '♪';
    case 'bloodmoon_horror':
      return '†';
    case 'sweetheart_romance':
      return '♥';
    case 'nordic_frost':
      return '❄';
    case 'deep_ocean':
      return '◉';
    case 'platinum_aurora':
      return '✦';
    case 'obsidian_gold':
    default:
      return '◆';
  }
}


