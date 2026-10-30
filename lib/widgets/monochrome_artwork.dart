import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/song.dart';
import 'premium_components.dart';

/// Legacy compatibility wrapper delegating to the unified [PremiumArtwork]
/// component with genuine luxury vinyl fallback and zero tinting over real artwork.
class MonochromeArtwork extends StatelessWidget {
  final double size;
  final double borderRadius;
  final IconData icon;
  final Uint8List? artworkBytes;
  final String? artworkPath;
  final Song? song;

  const MonochromeArtwork({
    super.key,
    this.size = 48,
    this.borderRadius = 8,
    this.icon = Icons.album_rounded,
    this.artworkBytes,
    this.artworkPath,
    this.song,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumArtwork(
      size: size,
      borderRadius: borderRadius,
      fallbackIcon: icon,
      artworkBytes: artworkBytes,
      artworkPath: artworkPath,
      song: song,
    );
  }
}
