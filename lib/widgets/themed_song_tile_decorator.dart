import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';

/// Clean, high-performance song tile wrapper adhering strictly to SONIQO MONO.
/// Sharp 0dp geometry with hairline divider and subtle surface highlight for the active song.
class ThemedSongTileDecorator extends StatelessWidget {
  final Song song;
  final bool isPlaying;
  final bool isFavorite;
  final Widget child;

  const ThemedSongTileDecorator({
    super.key,
    required this.song,
    required this.isPlaying,
    required this.isFavorite,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;

    return Container(
      decoration: BoxDecoration(
        color: isPlaying ? theme.surfaceRaised : Colors.transparent,
        border: Border(
          bottom: BorderSide(color: theme.border, width: 0.5),
        ),
      ),
      child: child,
    );
  }
}
