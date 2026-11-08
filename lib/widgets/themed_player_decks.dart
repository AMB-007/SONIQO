import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/themed_worlds.dart';
import 'premium_components.dart';

/// Bespoke Themed Player Decks for each of the 10 Themed Worlds in SONIQO.
/// Replaces generic vinyl turntables with 10 physically authentic, thematic playback canvases.
class ThemedPlayerDeck extends StatelessWidget {
  final ThemedWorld world;
  final Song song;
  final double size;
  final bool isPlaying;
  final double progress; // 0.0 to 1.0
  final Animation<double> rotationAnimation;
  final bool reduceEffects;

  const ThemedPlayerDeck({
    super.key,
    required this.world,
    required this.song,
    required this.size,
    required this.isPlaying,
    required this.progress,
    required this.rotationAnimation,
    this.reduceEffects = false,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: AnimatedBuilder(
          animation: rotationAnimation,
          builder: (context, _) {
            final rot = rotationAnimation.value * 2 * math.pi;

            switch (world.id) {
              case 'vintage_lofi':
                return _buildCassetteTapeDeck(rot);
              case 'matrix_hacker':
                return _buildMatrixTerminalDeck(rot);
              case 'synthwave_80s':
                return _buildSynthwaveHorizonDeck(rot);
              case 'midnight_jazz':
                return _buildTubeAmpDeck(rot);
              case 'bloodmoon_horror':
                return _buildBloodmoonAltarDeck(rot);
              case 'sweetheart_romance':
                return _buildSweetheartMusicBoxDeck(rot);
              case 'nordic_frost':
                return _buildNordicIcePrismDeck(rot);
              case 'platinum_aurora':
                return _buildPlatinumOrreryDeck(rot);
              case 'deep_ocean':
                return _buildDeepOceanSonarDeck(rot);
              case 'obsidian_gold':
              default:
                return _buildObsidianTourbillonDeck(rot);
            }
          },
        ),
      ),
    );
  }

  // 1. OBSIDIAN GOLD: 24k Art-Deco Tourbillon Chronograph
  Widget _buildObsidianTourbillonDeck(double rot) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: Size(size, size),
          painter: _ObsidianTourbillonPainter(
            world: world,
            rotation: rot,
            progress: progress,
          ),
        ),
        _buildCenterArtwork(size * 0.38, hasHole: true),
      ],
    );
  }

  // 2. VINTAGE LO-FI: Authentic Cassette Tape Deck with dual spinning spools
  Widget _buildCassetteTapeDeck(double rot) {
    return CustomPaint(
      size: Size(size, size),
      painter: _CassetteDeckPainter(
        world: world,
        song: song,
        rotation: rot,
        progress: progress,
        isPlaying: isPlaying,
      ),
    );
  }

  // 3. MATRIX HACKER: CRT Green Phosphor Terminal Console
  Widget _buildMatrixTerminalDeck(double rot) {
    return CustomPaint(
      size: Size(size, size),
      painter: _MatrixTerminalPainter(
        world: world,
        song: song,
        rotation: rot,
        progress: progress,
        isPlaying: isPlaying,
      ),
    );
  }

  // 4. 80s SYNTHWAVE: Outrun Cyber Horizon & Pulsing Sun Deck
  Widget _buildSynthwaveHorizonDeck(double rot) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: Size(size, size),
          painter: _SynthwaveHorizonPainter(
            world: world,
            rotation: rot,
            progress: progress,
            isPlaying: isPlaying,
          ),
        ),
        _buildCenterArtwork(size * 0.36, isCircle: true),
      ],
    );
  }

  // 5. MIDNIGHT JAZZ: Mahogany Tube Amplifier with glowing vacuum tubes
  Widget _buildTubeAmpDeck(double rot) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: Size(size, size),
          painter: _TubeAmpPainter(
            world: world,
            rotation: rot,
            isPlaying: isPlaying,
          ),
        ),
        _buildCenterArtwork(size * 0.36, isCircle: true, hasHole: true),
      ],
    );
  }

  // 6. BLOODMOON HORROR: Occult Blood Altar with rotating gothic rune ring
  Widget _buildBloodmoonAltarDeck(double rot) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: Size(size, size),
          painter: _BloodmoonAltarPainter(
            world: world,
            rotation: rot,
            isPlaying: isPlaying,
          ),
        ),
        _buildCenterArtwork(size * 0.38, isCircle: true, hasHole: true),
      ],
    );
  }

  // 7. SWEETHEART ROMANCE: Vintage Rose-Gold Clockwork Music Box
  Widget _buildSweetheartMusicBoxDeck(double rot) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: Size(size, size),
          painter: _SweetheartMusicBoxPainter(
            world: world,
            rotation: rot,
            isPlaying: isPlaying,
          ),
        ),
        _buildCenterArtwork(size * 0.35, isCircle: true),
      ],
    );
  }

  // 8. NORDIC FROST: Glacial Ice Crystal Prism
  Widget _buildNordicIcePrismDeck(double rot) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: Size(size, size),
          painter: _NordicIcePrismPainter(
            world: world,
            rotation: rot,
            isPlaying: isPlaying,
          ),
        ),
        _buildCenterArtwork(size * 0.36, isCircle: true, hasHole: true),
      ],
    );
  }

  // 9. PLATINUM AURORA: Celestial Astral Orrery with 3D orbiting rings
  Widget _buildPlatinumOrreryDeck(double rot) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: Size(size, size),
          painter: _PlatinumOrreryPainter(
            world: world,
            rotation: rot,
            isPlaying: isPlaying,
          ),
        ),
        _buildCenterArtwork(size * 0.36, isCircle: true),
      ],
    );
  }

  // 10. DEEP OCEAN: Submarine Bathysphere Sonar Scope
  Widget _buildDeepOceanSonarDeck(double rot) {
    return Stack(
      alignment: Alignment.center,
      children: [
        CustomPaint(
          size: Size(size, size),
          painter: _DeepOceanSonarPainter(
            world: world,
            rotation: rot,
            progress: progress,
            isPlaying: isPlaying,
          ),
        ),
        _buildCenterArtwork(size * 0.34, isCircle: true, hasHole: true),
      ],
    );
  }

  Widget _buildCenterArtwork(double artSize, {bool isCircle = false, bool hasHole = false}) {
    return Container(
      width: artSize,
      height: artSize,
      decoration: BoxDecoration(
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(16),
        border: Border.all(color: world.accent, width: 2.0),
        boxShadow: [
          BoxShadow(
            color: world.background.withValues(alpha: 0.5),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PremiumArtwork(
            key: ValueKey('deck_art_${song.id}'),
            artworkPath: song.artworkPath,
            artworkBytes: song.artworkBytes,
            size: artSize,
            borderRadius: isCircle ? artSize / 2 : 16,
          ),
          if (hasHole)
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: world.background,
                border: Border.all(color: world.accent.withValues(alpha: 0.6), width: 1.0),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// 1. OBSIDIAN GOLD: Tourbillon Chronograph Painter
// ============================================================================
class _ObsidianTourbillonPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;
  final double progress;

  _ObsidianTourbillonPainter({
    required this.world,
    required this.rotation,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final accent = world.accent;

    // Dark obsidian chassis
    final bgPaint = Paint()..color = world.surface;
    canvas.drawCircle(c, r, bgPaint);

    // Beveled outer gold ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = accent.withValues(alpha: 0.65);
    canvas.drawCircle(c, r - 2, ringPaint);

    // Art Deco diamond tick marks
    final tickPaint = Paint()..color = accent.withValues(alpha: 0.45);
    for (int i = 0; i < 12; i++) {
      final angle = i * (math.pi / 6) + rotation * 0.2;
      final p1 = c + Offset(math.cos(angle) * (r - 14), math.sin(angle) * (r - 14));
      canvas.drawCircle(p1, 2.0, tickPaint);
    }

    // Concentric luxury time-tracks
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = accent.withValues(alpha: 0.18);
    canvas.drawCircle(c, r * 0.78, trackPaint);
    canvas.drawCircle(c, r * 0.58, trackPaint);

    // Gold specular ray sweep
    final rayPaint = Paint()
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: GradientRotation(rotation),
        colors: [
          accent.withValues(alpha: 0.0),
          accent.withValues(alpha: 0.18),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r - 4, rayPaint);
  }

  @override
  bool shouldRepaint(covariant _ObsidianTourbillonPainter old) =>
      old.rotation != rotation || old.progress != progress;
}

// ============================================================================
// 2. VINTAGE LO-FI: Authentic Cassette Tape Deck Painter
// ============================================================================
class _CassetteDeckPainter extends CustomPainter {
  final ThemedWorld world;
  final Song song;
  final double rotation;
  final double progress;
  final bool isPlaying;

  _CassetteDeckPainter({
    required this.world,
    required this.song,
    required this.rotation,
    required this.progress,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final accent = world.accent;

    // 1. Cassette Shell Body (rounded rect)
    final shellRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, h * 0.12, w - 16, h * 0.76),
      const Radius.circular(16),
    );
    canvas.drawRRect(shellRect, Paint()..color = world.surfaceRaised);
    canvas.drawRRect(
      shellRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = world.border,
    );

    // Corner screw insets
    final screwPaint = Paint()..color = world.textSecondary.withValues(alpha: 0.4);
    final screws = [
      Offset(24, h * 0.12 + 16),
      Offset(w - 24, h * 0.12 + 16),
      Offset(24, h * 0.88 - 16),
      Offset(w - 24, h * 0.88 - 16),
    ];
    for (final s in screws) {
      canvas.drawCircle(s, 3.0, screwPaint);
    }

    // 2. Paper Cassette Label Area
    final labelRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(20, h * 0.20, w - 40, h * 0.60),
      const Radius.circular(8),
    );
    canvas.drawRRect(labelRect, Paint()..color = world.surface);
    canvas.drawRRect(
      labelRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = accent.withValues(alpha: 0.3),
    );

    // Label Header & Track Text
    final tp = TextPainter(
      text: TextSpan(
        text: 'SONIQO HI-FI • TYPE I [NORMAL BIAS]',
        style: TextStyle(
          color: accent,
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w - 60);
    tp.paint(canvas, Offset(30, h * 0.22));

    // 3. Central Transparent Tape Window
    final windowRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(w / 2, h / 2), width: w * 0.74, height: h * 0.32),
      const Radius.circular(10),
    );
    canvas.drawRRect(windowRect, Paint()..color = world.background);
    canvas.drawRRect(
      windowRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = world.border,
    );

    // 4. Dual Rotating Tape Spools
    final s1Center = Offset(w * 0.32, h / 2);
    final s2Center = Offset(w * 0.68, h / 2);
    final spoolRadius = h * 0.11;

    // Left Tape Pack (decreases with progress)
    final leftPackR = spoolRadius + (1.0 - progress) * (spoolRadius * 0.6);
    canvas.drawCircle(s1Center, leftPackR, Paint()..color = accent.withValues(alpha: 0.25));

    // Right Tape Pack (increases with progress)
    final rightPackR = spoolRadius + progress * (spoolRadius * 0.6);
    canvas.drawCircle(s2Center, rightPackR, Paint()..color = accent.withValues(alpha: 0.25));

    // Connecting Magnetic Tape Bridge
    final tapeLinePaint = Paint()
      ..color = accent.withValues(alpha: 0.35)
      ..strokeWidth = 2.0;
    canvas.drawLine(s1Center + Offset(0, spoolRadius * 0.8), s2Center + Offset(0, spoolRadius * 0.8), tapeLinePaint);

    // Draw Spool Hubs with 3 spokes
    void drawSpool(Offset center, double rotAngle) {
      final hubPaint = Paint()..color = world.textPrimary.withValues(alpha: 0.85);
      canvas.drawCircle(center, spoolRadius, Paint()..color = world.surfaceRaised);
      canvas.drawCircle(center, 7.0, Paint()..color = world.background);

      for (int i = 0; i < 3; i++) {
        final a = rotAngle + i * (2 * math.pi / 3);
        final p1 = center + Offset(math.cos(a) * 7.0, math.sin(a) * 7.0);
        final p2 = center + Offset(math.cos(a) * spoolRadius, math.sin(a) * spoolRadius);
        canvas.drawLine(p1, p2, hubPaint..strokeWidth = 2.2);
      }
    }

    drawSpool(s1Center, rotation);
    drawSpool(s2Center, rotation);

    // 5. Tape Counter Digits Display (Center)
    final countVal = (progress * 999).toInt().toString().padLeft(3, '0');
    final counterTp = TextPainter(
      text: TextSpan(
        text: 'TAPE: $countVal',
        style: TextStyle(
          color: accent,
          fontSize: 9.0,
          fontWeight: FontWeight.w800,
          fontFamily: 'monospace',
          letterSpacing: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    counterTp.paint(canvas, Offset(w / 2 - counterTp.width / 2, h * 0.60));
  }

  @override
  bool shouldRepaint(covariant _CassetteDeckPainter old) =>
      old.rotation != rotation || old.progress != progress;
}

// ============================================================================
// 3. MATRIX HACKER: CRT Green Phosphor Terminal Console Painter
// ============================================================================
class _MatrixTerminalPainter extends CustomPainter {
  final ThemedWorld world;
  final Song song;
  final double rotation;
  final double progress;
  final bool isPlaying;

  _MatrixTerminalPainter({
    required this.world,
    required this.song,
    required this.rotation,
    required this.progress,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final accent = world.accent;

    // Curved CRT Screen Frame
    final crtRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(10, 10, w - 20, h - 20),
      const Radius.circular(20),
    );
    canvas.drawRRect(crtRect, Paint()..color = world.surface);
    canvas.drawRRect(
      crtRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = accent.withValues(alpha: 0.6),
    );

    // Corner Terminal Bracket Accents [  ]
    final bPaint = Paint()
      ..color = accent
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    // Top-left
    canvas.drawLine(const Offset(16, 26), const Offset(16, 16), bPaint);
    canvas.drawLine(const Offset(16, 16), const Offset(26, 16), bPaint);
    // Top-right
    canvas.drawLine(Offset(w - 26, 16), Offset(w - 16, 16), bPaint);
    canvas.drawLine(Offset(w - 16, 16), Offset(w - 16, 26), bPaint);
    // Bottom-left
    canvas.drawLine(Offset(16, h - 26), Offset(16, h - 16), bPaint);
    canvas.drawLine(Offset(16, h - 16), Offset(26, h - 16), bPaint);
    // Bottom-right
    canvas.drawLine(Offset(w - 26, h - 16), Offset(w - 16, h - 16), bPaint);
    canvas.drawLine(Offset(w - 16, h - 26), Offset(w - 16, h - 16), bPaint);

    // Phosphor Horizontal Scanlines
    final scanPaint = Paint()
      ..color = accent.withValues(alpha: 0.05)
      ..strokeWidth = 1.0;
    for (double y = 14; y < h - 14; y += 4.0) {
      canvas.drawLine(Offset(14, y), Offset(w - 14, y), scanPaint);
    }

    // Live Oscilloscope Audio Waveform (Center)
    final wavePath = Path();
    final centerY = h * 0.50;
    wavePath.moveTo(24, centerY);
    for (double x = 24; x <= w - 24; x += 6.0) {
      final freq = (x / (w - 48)) * 4 * math.pi;
      final amp = isPlaying ? (math.sin(freq + rotation * 3) * 18.0) : 0.0;
      wavePath.lineTo(x, centerY + amp);
    }
    canvas.drawPath(
      wavePath,
      Paint()
        ..color = accent.withValues(alpha: 0.80)
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke,
    );

    // Telemetry CLI Text Overlay
    final lines = [
      'SONIQO DSP KERNEL v2.0 // BUFFER: 100%',
      'STREAM: 0x${song.id.hashCode.toRadixString(16).toUpperCase()} // AUDIO: PCM',
      'STATUS: ${isPlaying ? "PLAYING [320 KBPS]" : "PAUSED"}',
      'POS: ${(progress * 100).toStringAsFixed(1)}% [${"#" * (progress * 16).toInt()}${"." * (16 - (progress * 16).toInt())}]',
    ];

    double textY = 32;
    for (final line in lines) {
      final tp = TextPainter(
        text: TextSpan(
          text: line,
          style: TextStyle(
            color: accent.withValues(alpha: 0.90),
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            fontFamily: 'monospace',
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: w - 48);
      tp.paint(canvas, Offset(26, textY));
      textY += 15.0;
    }
  }

  @override
  bool shouldRepaint(covariant _MatrixTerminalPainter old) =>
      old.rotation != rotation || old.progress != progress || old.isPlaying != isPlaying;
}

// ============================================================================
// 4. 80s SYNTHWAVE: Outrun Cyber Horizon & Pulsing Sun Deck Painter
// ============================================================================
class _SynthwaveHorizonPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;
  final double progress;
  final bool isPlaying;

  _SynthwaveHorizonPainter({
    required this.world,
    required this.rotation,
    required this.progress,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final accent = world.accent;
    final secAccent = world.secondaryAccent ?? world.accentDeep;

    // Dark neon void
    canvas.drawCircle(c, r, Paint()..color = world.surface);

    // Glowing Neon Dual Rim (Magenta + Laser Cyan)
    final rimPaint = Paint()
      ..shader = SweepGradient(
        colors: [accent, secAccent, accent],
        transform: GradientRotation(rotation),
      ).createShader(Rect.fromCircle(center: c, radius: r))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawCircle(c, r - 2, rimPaint);

    // Horizon retro sun arc with horizontal blind cuts
    final sunCenter = Offset(c.dx, c.dy * 0.72);
    const sunR = 48.0;
    final sunPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [accent, secAccent],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: sunR));
    canvas.drawCircle(sunCenter, sunR, sunPaint);

    // Horizon line
    final horizonY = c.dy * 0.92;
    canvas.drawLine(
      Offset(12, horizonY),
      Offset(size.width - 12, horizonY),
      Paint()
        ..color = secAccent
        ..strokeWidth = 1.4,
    );

    // 3D Perspective Grid converging to horizon
    final gridPaint = Paint()
      ..color = secAccent.withValues(alpha: 0.35)
      ..strokeWidth = 0.9;
    for (double x = 16; x <= size.width - 16; x += (size.width - 32) / 6) {
      canvas.drawLine(Offset(c.dx, horizonY), Offset(x, size.height - 12), gridPaint);
    }
    // Horizontal cross rungs
    for (int i = 1; i <= 4; i++) {
      final y = horizonY + (i * i * 4.0);
      if (y < size.height - 8) {
        canvas.drawLine(Offset(18, y), Offset(size.width - 18, y), gridPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SynthwaveHorizonPainter old) =>
      old.rotation != rotation || old.progress != progress;
}

// ============================================================================
// 5. MIDNIGHT JAZZ: Mahogany Vacuum Tube Deck Painter
// ============================================================================
class _TubeAmpPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;
  final bool isPlaying;

  _TubeAmpPainter({
    required this.world,
    required this.rotation,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final accent = world.accent;

    // Espresso leather chassis
    canvas.drawCircle(c, r, Paint()..color = world.surface);

    // Brass outer bezel
    final brassPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = accent.withValues(alpha: 0.65);
    canvas.drawCircle(c, r - 2, brassPaint);

    // Brass corner studs
    final studPaint = Paint()..color = accent.withValues(alpha: 0.70);
    for (int i = 0; i < 8; i++) {
      final a = i * (math.pi / 4);
      final p = c + Offset(math.cos(a) * (r - 10), math.sin(a) * (r - 10));
      canvas.drawCircle(p, 2.4, studPaint);
    }

    // Glowing Vacuum Tube Heater Coil Simulation (left and right glowing bulbs)
    void drawTubeGlow(Offset tubePos) {
      final glowPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: isPlaying ? 0.45 : 0.20),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: tubePos, radius: 28));
      canvas.drawCircle(tubePos, 28, glowPaint);

      // Glass bulb outline
      final bulbPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = accent.withValues(alpha: 0.35);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: tubePos, width: 22, height: 38), const Radius.circular(11)),
        bulbPaint,
      );

      // Glowing filament wire
      final filPaint = Paint()
        ..color = accent.withValues(alpha: isPlaying ? 0.90 : 0.45)
        ..strokeWidth = 1.6;
      canvas.drawLine(tubePos - const Offset(3, 8), tubePos + const Offset(3, 8), filPaint);
    }

    drawTubeGlow(Offset(size.width * 0.18, size.height * 0.50));
    drawTubeGlow(Offset(size.width * 0.82, size.height * 0.50));
  }

  @override
  bool shouldRepaint(covariant _TubeAmpPainter old) =>
      old.rotation != rotation || old.isPlaying != isPlaying;
}

// ============================================================================
// 6. BLOODMOON HORROR: Occult Blood Altar Deck Painter
// ============================================================================
class _BloodmoonAltarPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;
  final bool isPlaying;

  _BloodmoonAltarPainter({
    required this.world,
    required this.rotation,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final accent = world.accent;

    // Dark sacrificial stone
    canvas.drawCircle(c, r, Paint()..color = world.surface);

    // Eerie crimson eclipse corona
    final coronaPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: 0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, coronaPaint);

    // Rotating gothic runic circle
    final runePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = accent.withValues(alpha: 0.50);
    canvas.drawCircle(c, r - 6, runePaint);

    // Runic ticks
    for (int i = 0; i < 16; i++) {
      final a = rotation * 0.5 + i * (math.pi / 8);
      final p1 = c + Offset(math.cos(a) * (r - 18), math.sin(a) * (r - 18));
      final p2 = c + Offset(math.cos(a) * (r - 6), math.sin(a) * (r - 6));
      canvas.drawLine(p1, p2, runePaint..strokeWidth = 1.0);
    }
  }

  @override
  bool shouldRepaint(covariant _BloodmoonAltarPainter old) => old.rotation != rotation;
}

// ============================================================================
// 7. SWEETHEART ROMANCE: Clockwork Music Box Deck Painter
// ============================================================================
class _SweetheartMusicBoxPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;
  final bool isPlaying;

  _SweetheartMusicBoxPainter({
    required this.world,
    required this.rotation,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final accent = world.accent;
    final secAccent = world.secondaryAccent ?? world.accentDeep;

    // Soft blush porcelain plate
    canvas.drawCircle(c, r, Paint()..color = world.surfaceRaised);

    // Scalloped rose gold rim
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = world.border;
    canvas.drawCircle(c, r - 2, rimPaint);

    // Delicate heart clockwork teeth around rim
    final heartPaint = Paint()..color = accent.withValues(alpha: 0.45);
    for (int i = 0; i < 12; i++) {
      final a = rotation * 0.4 + i * (math.pi / 6);
      final p = c + Offset(math.cos(a) * (r - 12), math.sin(a) * (r - 12));
      canvas.drawCircle(p, 2.2, heartPaint);
    }

    // Interlocking heart gear accents
    final gearPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = secAccent.withValues(alpha: 0.35);
    canvas.drawCircle(c, r * 0.75, gearPaint);
    canvas.drawCircle(c, r * 0.55, gearPaint);
  }

  @override
  bool shouldRepaint(covariant _SweetheartMusicBoxPainter old) => old.rotation != rotation;
}

// ============================================================================
// 8. NORDIC FROST: Glacial Ice Crystal Prism Painter
// ============================================================================
class _NordicIcePrismPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;
  final bool isPlaying;

  _NordicIcePrismPainter({
    required this.world,
    required this.rotation,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final accent = world.accent;

    // Glacial dark ice chassis
    canvas.drawCircle(c, r, Paint()..color = world.surface);

    // Hexagonal faceted ice crystal rim
    final hexPath = Path();
    for (int i = 0; i < 6; i++) {
      final a = i * (math.pi / 3) + (rotation * 0.2);
      final pt = c + Offset(math.cos(a) * (r - 3), math.sin(a) * (r - 3));
      if (i == 0) {
        hexPath.moveTo(pt.dx, pt.dy);
      } else {
        hexPath.lineTo(pt.dx, pt.dy);
      }
    }
    hexPath.close();

    final icePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = accent.withValues(alpha: 0.70);
    canvas.drawPath(hexPath, icePaint);

    // Crystalline facet vectors
    final facetPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = accent.withValues(alpha: 0.25);
    for (int i = 0; i < 6; i++) {
      final a = i * (math.pi / 3) + (rotation * 0.2);
      final pt = c + Offset(math.cos(a) * (r - 3), math.sin(a) * (r - 3));
      canvas.drawLine(c, pt, facetPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _NordicIcePrismPainter old) => old.rotation != rotation;
}

// ============================================================================
// 9. PLATINUM AURORA: Celestial Astral Orrery Painter
// ============================================================================
class _PlatinumOrreryPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;
  final bool isPlaying;

  _PlatinumOrreryPainter({
    required this.world,
    required this.rotation,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final accent = world.accent; // Polar Emerald
    final secAccent = world.secondaryAccent ?? world.accentDeep; // Celestial Cosmic Violet

    // Dark cosmic space
    canvas.drawCircle(c, r, Paint()..color = world.surface);

    // Brushed titanium rim
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = (world.secondaryAccent ?? accent).withValues(alpha: 0.7);
    canvas.drawCircle(c, r - 2, rimPaint);

    // 3D Orbital Ring 1: Celestial Violet (Tilted Oval)
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rotation);
    final ring1 = Path()..addOval(Rect.fromCenter(center: Offset.zero, width: r * 1.7, height: r * 0.85));
    canvas.drawPath(
      ring1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = secAccent.withValues(alpha: 0.65),
    );
    canvas.restore();

    // 3D Orbital Ring 2: Polar Emerald (Counter-rotated Tilted Oval)
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-rotation * 0.8);
    final ring2 = Path()..addOval(Rect.fromCenter(center: Offset.zero, width: r * 1.5, height: r * 0.75));
    canvas.drawPath(
      ring2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = accent.withValues(alpha: 0.65),
    );
    canvas.restore();

    // 4-Point Starlight cross sparkles
    final starPaint = Paint()..color = world.textPrimary.withValues(alpha: 0.85);
    final stars = [
      c + Offset(math.cos(rotation * 0.5) * (r * 0.85), math.sin(rotation * 0.5) * (r * 0.85)),
      c + Offset(math.cos(rotation * 0.5 + math.pi) * (r * 0.75), math.sin(rotation * 0.5 + math.pi) * (r * 0.75)),
    ];
    for (final s in stars) {
      canvas.drawCircle(s, 1.8, starPaint);
      canvas.drawLine(s - const Offset(5, 0), s + const Offset(5, 0), starPaint..strokeWidth = 0.8);
      canvas.drawLine(s - const Offset(0, 5), s + const Offset(0, 5), starPaint..strokeWidth = 0.8);
    }
  }

  @override
  bool shouldRepaint(covariant _PlatinumOrreryPainter old) => old.rotation != rotation;
}

// ============================================================================
// 10. DEEP OCEAN: Bathysphere Sonar Scope Painter
// ============================================================================
class _DeepOceanSonarPainter extends CustomPainter {
  final ThemedWorld world;
  final double rotation;
  final double progress;
  final bool isPlaying;

  _DeepOceanSonarPainter({
    required this.world,
    required this.rotation,
    required this.progress,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final accent = world.accent;

    // Abyssal deep navy water
    canvas.drawCircle(c, r, Paint()..color = world.surface);

    // Submarine pressure hull ring
    final hullPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = accent.withValues(alpha: 0.65);
    canvas.drawCircle(c, r - 2, hullPaint);

    // Concentric Sonar Range Rings
    final rangePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = accent.withValues(alpha: 0.22);
    for (int i = 1; i <= 3; i++) {
      canvas.drawCircle(c, r * (i / 3.5), rangePaint);
    }

    // Crosshairs
    final chPaint = Paint()
      ..color = accent.withValues(alpha: 0.25)
      ..strokeWidth = 0.8;
    canvas.drawLine(Offset(c.dx - r + 4, c.dy), Offset(c.dx + r - 4, c.dy), chPaint);
    canvas.drawLine(Offset(c.dx, c.dy - r + 4), Offset(c.dx, c.dy + r - 4), chPaint);

    // 360-degree Rotating Sonar Radar Sweep Beam
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        center: Alignment.center,
        transform: GradientRotation(rotation),
        colors: [
          accent.withValues(alpha: 0.0),
          accent.withValues(alpha: 0.35),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r - 4, sweepPaint);
  }

  @override
  bool shouldRepaint(covariant _DeepOceanSonarPainter old) =>
      old.rotation != rotation || old.progress != progress;
}
