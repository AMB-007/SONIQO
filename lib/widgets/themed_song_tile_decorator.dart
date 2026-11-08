import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/theme_manager.dart';

/// Bespoke physical artifact decoration wrapper for Song Tiles across SONIQO's 10 Themed Worlds.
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
    final world = ThemeManager.instance.activeWorld;

    if (theme.skinLevel.isMinimal) {
      return Container(
        decoration: BoxDecoration(
          color: isPlaying ? theme.surfaceRaised.withAlpha(180) : Colors.transparent,
          border: Border(
            bottom: BorderSide(color: theme.border, width: 0.5),
          ),
        ),
        child: child,
      );
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: _SongTileArtifactPainter(
          worldId: world.id,
          accent: theme.accent,
          accentDeep: world.accentDeep,
          secondaryAccent: world.secondaryAccent ?? theme.accent,
          surface: theme.surface,
          surfaceRaised: theme.surfaceRaised,
          border: theme.border,
          isPlaying: isPlaying,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3.5),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6.5),
          child: child,
        ),
      ),
    );
  }
}

class _SongTileArtifactPainter extends CustomPainter {
  final String worldId;
  final Color accent;
  final Color accentDeep;
  final Color secondaryAccent;
  final Color surface;
  final Color surfaceRaised;
  final Color border;
  final bool isPlaying;

  const _SongTileArtifactPainter({
    required this.worldId,
    required this.accent,
    required this.accentDeep,
    required this.secondaryAccent,
    required this.surface,
    required this.surfaceRaised,
    required this.border,
    required this.isPlaying,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    switch (worldId) {
      case 'vintage_lofi':
        _paintVintageLofiTile(canvas, rect);
        break;
      case 'matrix_hacker':
        _paintMatrixTile(canvas, rect);
        break;
      case 'synthwave_80s':
        _paintSynthwaveTile(canvas, rect);
        break;
      case 'midnight_jazz':
        _paintMidnightJazzTile(canvas, rect);
        break;
      case 'obsidian_gold':
        _paintObsidianGoldTile(canvas, rect);
        break;
      case 'sweetheart_romance':
        _paintSweetheartTile(canvas, rect);
        break;
      case 'bloodmoon_horror':
        _paintBloodmoonTile(canvas, rect);
        break;
      case 'nordic_frost':
        _paintNordicFrostTile(canvas, rect);
        break;
      case 'deep_ocean':
        _paintDeepOceanTile(canvas, rect);
        break;
      case 'platinum_aurora':
      default:
        _paintPlatinumAuroraTile(canvas, rect);
        break;
    }
  }

  // 1. Vintage Lo-Fi: Cassette Tape J-Card Spine
  void _paintVintageLofiTile(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(220)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, bgPaint);

    // Left magnetic tape ribbon stripe
    final ribbonPaint = Paint()
      ..color = isPlaying ? accent : accentDeep.withAlpha(140)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rect.left + 2, rect.top + 4, 3.5, rect.height - 8),
        const Radius.circular(2),
      ),
      ribbonPaint,
    );

    // Cassette edge seams
    final borderPaint = Paint()
      ..color = isPlaying ? accent.withAlpha(160) : border.withAlpha(100)
      ..strokeWidth = isPlaying ? 1.2 : 0.8
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(rrect, borderPaint);

    if (isPlaying) {
      // Right tape spool teeth indicator
      final spoolPaint = Paint()
        ..color = accent.withAlpha(180)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;
      canvas.drawCircle(Offset(rect.right - 14, rect.top + 14), 4.5, spoolPaint);
      canvas.drawCircle(Offset(rect.right - 14, rect.top + 14), 1.5, Paint()..color = accent);
    }
  }

  // 2. Matrix Hacker: CRT Terminal Node Block
  void _paintMatrixTile(Canvas canvas, Rect rect) {
    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(210)
      ..style = PaintingStyle.fill;
    canvas.drawRect(rect, bgPaint);

    final borderPaint = Paint()
      ..color = isPlaying ? accent : border.withAlpha(90)
      ..strokeWidth = isPlaying ? 1.0 : 0.6
      ..style = PaintingStyle.stroke;
    canvas.drawRect(rect, borderPaint);

    // Monospace bracket corner accents [  ]
    final cornerPaint = Paint()
      ..color = accent
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    const bLen = 6.0;
    // Top-Left corner bracket
    canvas.drawLine(Offset(rect.left, rect.top + bLen), Offset(rect.left, rect.top), cornerPaint);
    canvas.drawLine(Offset(rect.left, rect.top), Offset(rect.left + bLen, rect.top), cornerPaint);

    // Bottom-Right corner bracket
    canvas.drawLine(Offset(rect.right - bLen, rect.bottom), Offset(rect.right, rect.bottom), cornerPaint);
    canvas.drawLine(Offset(rect.right, rect.bottom), Offset(rect.right, rect.bottom - bLen), cornerPaint);

    if (isPlaying) {
      // Phosphor green telemetry cursor pip
      final pipPaint = Paint()
        ..color = accent
        ..style = PaintingStyle.fill;
      canvas.drawRect(Rect.fromLTWH(rect.left + 4, rect.top + 4, 3, 3), pipPaint);
    }
  }

  // 3. 80s Synthwave: Outrun Arcade Cartridge
  void _paintSynthwaveTile(Canvas canvas, Rect rect) {
    final path = Path();
    const cut = 8.0;
    path.moveTo(rect.left + cut, rect.top);
    path.lineTo(rect.right, rect.top);
    path.lineTo(rect.right, rect.bottom - cut);
    path.lineTo(rect.right - cut, rect.bottom);
    path.lineTo(rect.left, rect.bottom);
    path.close();

    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(220)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, bgPaint);

    // Dual neon gradient border (Magenta to Cyan)
    final borderPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          accent,
          secondaryAccent,
        ],
      ).createShader(rect)
      ..strokeWidth = isPlaying ? 1.4 : 0.8
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, borderPaint);

    if (isPlaying) {
      // Top-left neon laser mark
      final laserPaint = Paint()
        ..color = accent
        ..strokeWidth = 2.0;
      canvas.drawLine(
        Offset(rect.left + cut, rect.top + 2),
        Offset(rect.left + cut + 16, rect.top + 2),
        laserPaint,
      );
    }
  }

  // 4. Midnight Jazz: Espresso Vinyl Sleeve
  void _paintMidnightJazzTile(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(230)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, bgPaint);

    final borderPaint = Paint()
      ..color = isPlaying ? accent.withAlpha(160) : border.withAlpha(90)
      ..strokeWidth = isPlaying ? 1.0 : 0.6
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(rrect, borderPaint);

    // Brass corner studs
    final brassPaint = Paint()
      ..color = isPlaying ? accent : accentDeep.withAlpha(150)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(rect.left + 8, rect.top + 8), 1.6, brassPaint);
    canvas.drawCircle(Offset(rect.right - 8, rect.top + 8), 1.6, brassPaint);
    canvas.drawCircle(Offset(rect.left + 8, rect.bottom - 8), 1.6, brassPaint);
    canvas.drawCircle(Offset(rect.right - 8, rect.bottom - 8), 1.6, brassPaint);
  }

  // 5. Obsidian Gold: 24k Art-Deco Gold Ingot
  void _paintObsidianGoldTile(Canvas canvas, Rect rect) {
    final path = Path();
    const cut = 6.0;
    path.moveTo(rect.left + cut, rect.top);
    path.lineTo(rect.right - cut, rect.top);
    path.lineTo(rect.right, rect.top + cut);
    path.lineTo(rect.right, rect.bottom - cut);
    path.lineTo(rect.right - cut, rect.bottom);
    path.lineTo(rect.left + cut, rect.bottom);
    path.lineTo(rect.left, rect.bottom - cut);
    path.lineTo(rect.left, rect.top + cut);
    path.close();

    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(230)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, bgPaint);

    // 24k Gold hairline border
    final goldBorderPaint = Paint()
      ..color = isPlaying ? accent : border.withAlpha(100)
      ..strokeWidth = isPlaying ? 1.2 : 0.7
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, goldBorderPaint);

    if (isPlaying) {
      // Art Deco diamond center crest on top edge
      final diamondPath = Path();
      final cx = rect.center.dx;
      diamondPath.moveTo(cx, rect.top);
      diamondPath.lineTo(cx + 4, rect.top + 4);
      diamondPath.lineTo(cx, rect.top + 8);
      diamondPath.lineTo(cx - 4, rect.top + 4);
      diamondPath.close();

      canvas.drawPath(diamondPath, Paint()..color = accent);
    }
  }

  // 6. Sweetheart Romance: Pastel Stationery Letter Card
  void _paintSweetheartTile(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(12));
    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(220)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, bgPaint);

    final borderPaint = Paint()
      ..color = isPlaying ? accent : border.withAlpha(90)
      ..strokeWidth = isPlaying ? 1.2 : 0.8
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(rrect, borderPaint);

    if (isPlaying) {
      // Tiny rose gold heart stamp on top right
      final heartPath = Path();
      final hx = rect.right - 14;
      final hy = rect.top + 12;
      const hr = 3.5;
      heartPath.moveTo(hx, hy + hr * 0.82);
      heartPath.cubicTo(hx - hr * 1.1, hy + hr * 0.1, hx - hr * 1.1, hy - hr * 0.8, hx, hy - hr * 0.3);
      heartPath.cubicTo(hx + hr * 1.1, hy - hr * 0.8, hx + hr * 1.1, hy + hr * 0.1, hx, hy + hr * 0.82);
      heartPath.close();
      canvas.drawPath(heartPath, Paint()..color = accent);
    }
  }

  // 7. Bloodmoon Horror: Gothic Grimoire Scroll
  void _paintBloodmoonTile(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(230)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, bgPaint);

    // Crimson lacquer border
    final borderPaint = Paint()
      ..color = isPlaying ? accent : border.withAlpha(90)
      ..strokeWidth = isPlaying ? 1.2 : 0.7
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(rrect, borderPaint);

    // Left gothic thorn spire accent
    final spirePaint = Paint()
      ..color = isPlaying ? accent : accentDeep.withAlpha(140)
      ..strokeWidth = 2.0;
    canvas.drawLine(Offset(rect.left + 3, rect.top + 8), Offset(rect.left + 3, rect.bottom - 8), spirePaint);

    if (isPlaying) {
      // Occult lunar crescent dot
      canvas.drawCircle(Offset(rect.right - 12, rect.top + 12), 3.0, Paint()..color = accent);
    }
  }

  // 8. Nordic Frost: Glacial Ice Slab
  void _paintNordicFrostTile(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(200)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, bgPaint);

    // Crystalline frost edges
    final frostBorderPaint = Paint()
      ..color = isPlaying ? accent : border.withAlpha(100)
      ..strokeWidth = isPlaying ? 1.2 : 0.8
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(rrect, frostBorderPaint);

    // Corner crystal fracture vectors
    final crystalPaint = Paint()
      ..color = accent.withAlpha(isPlaying ? 160 : 70)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(rect.left + 4, rect.top + 10), Offset(rect.left + 10, rect.top + 4), crystalPaint);
    canvas.drawLine(Offset(rect.right - 10, rect.bottom - 4), Offset(rect.right - 4, rect.bottom - 10), crystalPaint);
  }

  // 9. Deep Ocean: Submarine Sonar Contact Card
  void _paintDeepOceanTile(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(210)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, bgPaint);

    // Hydrodynamic border
    final borderPaint = Paint()
      ..color = isPlaying ? accent : border.withAlpha(80)
      ..strokeWidth = isPlaying ? 1.2 : 0.7
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(rrect, borderPaint);

    // Left sonar depth indicator
    final pingPaint = Paint()
      ..color = isPlaying ? accent : accentDeep.withAlpha(130)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(rect.left + 6, rect.center.dy), 2.5, pingPaint);

    if (isPlaying) {
      // Bioluminescent expanding ping wave
      canvas.drawCircle(
        Offset(rect.left + 6, rect.center.dy),
        5.5,
        Paint()
          ..color = accent.withAlpha(80)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
  }

  // 10. Platinum Aurora: Liquid Titanium Ingot
  void _paintPlatinumAuroraTile(Canvas canvas, Rect rect) {
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(10));
    final bgPaint = Paint()
      ..color = isPlaying ? surfaceRaised : surface.withAlpha(220)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, bgPaint);

    // Iridescent celestial gradient border (Platinum Emerald to Cosmic Violet)
    final iridescentPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          accent,
          secondaryAccent,
        ],
      ).createShader(rect)
      ..strokeWidth = isPlaying ? 1.2 : 0.7
      ..style = PaintingStyle.stroke;
    canvas.drawRRect(rrect, iridescentPaint);

    if (isPlaying) {
      // 4-point liquid platinum starlight in top right corner
      final starPaint = Paint()..color = accent;
      final cx = rect.right - 14;
      final cy = rect.top + 14;
      const r = 3.0;
      final starPath = Path()
        ..moveTo(cx, cy - r)
        ..lineTo(cx + r * 0.3, cy - r * 0.3)
        ..lineTo(cx + r, cy)
        ..lineTo(cx + r * 0.3, cy + r * 0.3)
        ..lineTo(cx, cy + r)
        ..lineTo(cx - r * 0.3, cy + r * 0.3)
        ..lineTo(cx - r, cy)
        ..lineTo(cx - r * 0.3, cy - r * 0.3)
        ..close();
      canvas.drawPath(starPath, starPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SongTileArtifactPainter oldDelegate) {
    return oldDelegate.worldId != worldId ||
        oldDelegate.accent != accent ||
        oldDelegate.isPlaying != isPlaying ||
        oldDelegate.surface != surface ||
        oldDelegate.surfaceRaised != surfaceRaised;
  }
}
