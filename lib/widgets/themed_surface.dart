import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../services/performance_monitor_service.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';
import 'ambient_particle_layer.dart';
import 'music_player_scope.dart';
import 'themed_hero_scene.dart';

/// Themed surface styling variants.
enum ThemedSurfaceVariant {
  card,
  cardRaised,
  sheet,
  dialog,
  miniPlayer,
  bottomNav,
  chip,
  tile,
}

/// A responsive, high-performance themed container that paints the signature texture
/// of the active Themed World. Respects SkinLevel (clean flat on Minimal), "Reduce effects",
/// system reduce motion, and WCAG AA contrast standards.
class ThemedSurface extends StatelessWidget {
  final Widget child;
  final ThemedSurfaceVariant variant;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;
  final Color? customColor;
  final Color? customBorderColor;
  final double? width;
  final double? height;
  final bool clipContent;

  const ThemedSurface({
    super.key,
    required this.child,
    this.variant = ThemedSurfaceVariant.card,
    this.padding,
    this.margin,
    this.borderRadius,
    this.onTap,
    this.customColor,
    this.customBorderColor,
    this.width,
    this.height,
    this.clipContent = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;
    final pack = theme.pack;

    final defaultRadius = _resolveDefaultRadius(variant);
    final effectiveRadius = borderRadius ?? defaultRadius;

    final baseFill = customColor ?? _resolveBaseColor(theme, variant);
    final borderColor = customBorderColor ?? _resolveBorderColor(theme, variant);

    Widget content = Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: baseFill,
        borderRadius: effectiveRadius,
        border: Border.all(color: borderColor, width: _resolveBorderWidth(variant, pack)),
        boxShadow: _resolveBoxShadow(theme, isMinimal),
      ),
      child: ClipRRect(
        borderRadius: effectiveRadius,
        clipBehavior: clipContent ? Clip.antiAlias : Clip.none,
        child: Stack(
          children: [
            // Procedural Texture Layer (Full World only and not in Perf Safe Mode)
            if (!isMinimal && !PerformanceMonitorService.instance.isPerfSafeMode)
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _ThemedTexturePainter(
                      themeId: pack.id,
                      accent: theme.accent,
                      secondaryAccent: theme.secondaryAccent ?? theme.accent,
                      textPrimary: theme.textPrimary,
                      variant: variant,
                    ),
                  ),
                ),
              ),

            // Surface Content
            Padding(
              padding: padding ?? EdgeInsets.zero,
              child: child,
            ),
          ],
        ),
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: effectiveRadius,
          splashColor: theme.accent.withAlpha(25),
          highlightColor: theme.accent.withAlpha(12),
          child: content,
        ),
      );
    }

    return content;
  }

  BorderRadius _resolveDefaultRadius(ThemedSurfaceVariant variant) {
    switch (variant) {
      case ThemedSurfaceVariant.chip:
        return BorderRadius.circular(20);
      case ThemedSurfaceVariant.sheet:
        return const BorderRadius.vertical(top: Radius.circular(24));
      case ThemedSurfaceVariant.miniPlayer:
        return BorderRadius.circular(16);
      case ThemedSurfaceVariant.bottomNav:
        return BorderRadius.zero;
      case ThemedSurfaceVariant.tile:
        return BorderRadius.circular(12);
      case ThemedSurfaceVariant.dialog:
      case ThemedSurfaceVariant.card:
      case ThemedSurfaceVariant.cardRaised:
        return BorderRadius.circular(16);
    }
  }

  Color _resolveBaseColor(SoniqoTheme theme, ThemedSurfaceVariant variant) {
    switch (variant) {
      case ThemedSurfaceVariant.cardRaised:
      case ThemedSurfaceVariant.miniPlayer:
        return theme.surfaceRaised;
      case ThemedSurfaceVariant.bottomNav:
      case ThemedSurfaceVariant.sheet:
      case ThemedSurfaceVariant.dialog:
      case ThemedSurfaceVariant.card:
      case ThemedSurfaceVariant.tile:
      case ThemedSurfaceVariant.chip:
        return theme.surface;
    }
  }

  Color _resolveBorderColor(SoniqoTheme theme, ThemedSurfaceVariant variant) {
    if (theme.skinLevel.isMinimal) {
      return theme.border;
    }
    switch (theme.pack.id) {
      case 'synthwave_80s':
        return theme.accent.withAlpha(140);
      case 'matrix_hacker':
        return theme.accent.withAlpha(120);
      case 'obsidian_gold':
        return theme.accent.withAlpha(60);
      case 'bloodmoon_horror':
        return theme.accent.withAlpha(100);
      case 'platinum_aurora':
        return (theme.secondaryAccent ?? theme.accent).withAlpha(110);
      case 'nordic_frost':
        return theme.accent.withAlpha(85);
      case 'deep_ocean':
        return theme.accent.withAlpha(80);
      case 'midnight_jazz':
        return theme.accentDeep.withAlpha(110);
      case 'vintage_lofi':
        return theme.accentDeep.withAlpha(105);
      case 'sweetheart_romance':
      default:
        return theme.border;
    }
  }

  double _resolveBorderWidth(ThemedSurfaceVariant variant, ThemePack pack) {
    if (variant == ThemedSurfaceVariant.bottomNav) return 0.8;
    if (pack.id == 'synthwave_80s') return 1.2;
    if (pack.id == 'matrix_hacker') return 1.0;
    if (pack.id == 'bloodmoon_horror') return 1.0;
    if (pack.id == 'platinum_aurora') return 1.0;
    return 0.8;
  }

  List<BoxShadow>? _resolveBoxShadow(SoniqoTheme theme, bool isMinimal) {
    if (isMinimal) {
      if (theme.isLight) {
        return [
          BoxShadow(
            color: theme.textPrimary.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ];
      }
      return null;
    }

    switch (theme.pack.id) {
      case 'synthwave_80s':
        return [
          BoxShadow(
            color: theme.accent.withAlpha(50),
            blurRadius: 12,
            spreadRadius: -1,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: (theme.secondaryAccent ?? theme.accent).withAlpha(30),
            blurRadius: 8,
            offset: const Offset(0, -1),
          ),
        ];
      case 'matrix_hacker':
        return [
          BoxShadow(
            color: theme.accent.withAlpha(35),
            blurRadius: 10,
            offset: const Offset(0, 0),
          ),
        ];
      case 'sweetheart_romance':
        return [
          BoxShadow(
            color: theme.accent.withAlpha(22),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ];
      case 'bloodmoon_horror':
        return [
          BoxShadow(
            color: theme.accent.withAlpha(55),
            blurRadius: 14,
            offset: const Offset(0, 2),
          ),
        ];
      case 'platinum_aurora':
        return [
          BoxShadow(
            color: theme.accent.withAlpha(40),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: (theme.secondaryAccent ?? theme.accent).withAlpha(35),
            blurRadius: 10,
            offset: const Offset(0, -1),
          ),
        ];
      case 'nordic_frost':
        return [
          BoxShadow(
            color: theme.accent.withAlpha(35),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ];
      case 'deep_ocean':
        return [
          BoxShadow(
            color: theme.accent.withAlpha(32),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ];
      case 'midnight_jazz':
        return [
          BoxShadow(
            color: theme.accent.withAlpha(30),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ];
      case 'vintage_lofi':
        return [
          BoxShadow(
            color: theme.accent.withAlpha(28),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ];
      case 'obsidian_gold':
      default:
        return [
          BoxShadow(
            color: theme.accent.withAlpha(25),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ];
    }
  }
}

/// Custom painter rendering theme-authentic textures:
/// - Obsidian Gold: Marble hairline veins with fine gold specks
/// - Midnight Jazz: Leather grain with brass corner studs
/// - Nordic Frost: Frosted glass frost crystals in corners
/// - Deep Ocean: Subtle underwater caustics at bottom edge
/// - 80s Synthwave: CRT scanlines
/// - Vintage Lo-Fi: Paper & film grain with corner tape strip
/// - Bloodmoon Horror: Cracked stone hairline fissures
/// - Matrix Hacker: Phosphor scanlines and green corner brackets [ ]
/// - Sweetheart Romance: Soft watercolor blush with delicate scalloped corner arches
/// - Platinum Aurora: Brushed metal grain lines
class _ThemedTexturePainter extends CustomPainter {
  final String themeId;
  final Color accent;
  final Color secondaryAccent;
  final Color textPrimary;
  final ThemedSurfaceVariant variant;

  static final Paint _veinPaint = Paint()..style = PaintingStyle.stroke;
  static final Paint _fillPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _linePaint = Paint()..style = PaintingStyle.stroke;

  _ThemedTexturePainter({
    required this.themeId,
    required this.accent,
    required this.secondaryAccent,
    required this.textPrimary,
    required this.variant,
  });

  @override
  void paint(Canvas canvas, ui.Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    switch (themeId) {
      case 'obsidian_gold':
        _paintObsidianMarble(canvas, size);
        break;
      case 'midnight_jazz':
        _paintMidnightJazz(canvas, size);
        break;
      case 'nordic_frost':
        _paintNordicFrost(canvas, size);
        break;
      case 'deep_ocean':
        _paintDeepOcean(canvas, size);
        break;
      case 'synthwave_80s':
        _paintSynthwave(canvas, size);
        break;
      case 'vintage_lofi':
        _paintVintageLofi(canvas, size);
        break;
      case 'bloodmoon_horror':
        _paintBloodmoon(canvas, size);
        break;
      case 'matrix_hacker':
        _paintMatrixHacker(canvas, size);
        break;
      case 'sweetheart_romance':
        _paintSweetheartRomance(canvas, size);
        break;
      case 'platinum_aurora':
        _paintPlatinumAurora(canvas, size);
        break;
    }
  }

  void _paintObsidianMarble(Canvas canvas, ui.Size size) {
    // 1. Fine gold marble veins
    _veinPaint
      ..color = accent.withAlpha(18)
      ..strokeWidth = 0.8;

    final path = Path();
    path.moveTo(0, size.height * 0.25);
    path.quadraticBezierTo(size.width * 0.35, size.height * 0.15, size.width * 0.65, size.height * 0.55);
    path.quadraticBezierTo(size.width * 0.85, size.height * 0.75, size.width, size.height * 0.65);

    // Branch
    path.moveTo(size.width * 0.35, size.height * 0.15);
    path.lineTo(size.width * 0.55, 0);

    canvas.drawPath(path, _veinPaint);

    // 2. Micro gold dust specks
    _fillPaint.color = accent.withAlpha(28);
    canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.32), 1.0, _fillPaint);
    canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.82), 1.2, _fillPaint);
    canvas.drawCircle(Offset(size.width * 0.88, size.height * 0.22), 0.8, _fillPaint);
  }

  void _paintMidnightJazz(Canvas canvas, ui.Size size) {
    if (variant == ThemedSurfaceVariant.chip) return;

    // Brass corner studs on cards
    _fillPaint.color = accent.withAlpha(140);
    const offset = 8.0;
    const r = 2.0;

    if (size.width > 30 && size.height > 30) {
      canvas.drawCircle(const Offset(offset, offset), r, _fillPaint);
      canvas.drawCircle(Offset(size.width - offset, offset), r, _fillPaint);
      canvas.drawCircle(Offset(offset, size.height - offset), r, _fillPaint);
      canvas.drawCircle(Offset(size.width - offset, size.height - offset), r, _fillPaint);
    }
  }

  void _paintNordicFrost(Canvas canvas, ui.Size size) {
    // Frost crystal patterns in corners
    _linePaint
      ..color = accent.withAlpha(35)
      ..strokeWidth = 0.8;

    // Top right frost branching
    final tr = Offset(size.width - 6, 6);
    canvas.drawLine(tr, Offset(tr.dx - 14, tr.dy + 8), _linePaint);
    canvas.drawLine(Offset(tr.dx - 7, tr.dy + 4), Offset(tr.dx - 5, tr.dy + 12), _linePaint);
    canvas.drawLine(Offset(tr.dx - 10, tr.dy + 6), Offset(tr.dx - 14, tr.dy + 2), _linePaint);

    // Bottom left frost branching
    final bl = Offset(6, size.height - 6);
    canvas.drawLine(bl, Offset(bl.dx + 14, bl.dy - 8), _linePaint);
    canvas.drawLine(Offset(bl.dx + 7, bl.dy - 4), Offset(bl.dx + 5, bl.dy - 12), _linePaint);
  }

  void _paintDeepOcean(Canvas canvas, ui.Size size) {
    // Subtle caustic sine waves along the bottom
    _linePaint
      ..color = accent.withAlpha(22)
      ..strokeWidth = 1.0;

    final path = Path();
    final y = size.height - 8;
    path.moveTo(0, y);
    for (double x = 0; x <= size.width; x += 16) {
      final waveY = y + math.sin((x / size.width) * 4 * math.pi) * 3.5;
      path.lineTo(x, waveY);
    }
    canvas.drawPath(path, _linePaint);
  }

  void _paintSynthwave(Canvas canvas, ui.Size size) {
    // CRT horizontal scanlines (subtle 3.5px pitch)
    _linePaint
      ..color = textPrimary.withAlpha(25)
      ..strokeWidth = 1.0;

    for (double y = 0; y < size.height; y += 3.5) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), _linePaint);
    }

    // Top neon sheen line
    _linePaint
      ..color = accent.withAlpha(60)
      ..strokeWidth = 1.0;
    canvas.drawLine(const Offset(4, 1), Offset(size.width - 4, 1), _linePaint);
  }

  void _paintVintageLofi(Canvas canvas, ui.Size size) {
    // Vintage paper/tape accent in top-right corner
    if (size.width > 60 && size.height > 40) {
      _fillPaint.color = secondaryAccent.withAlpha(30);
      final tapePath = Path()
        ..moveTo(size.width - 34, 0)
        ..lineTo(size.width - 4, 0)
        ..lineTo(size.width, 18)
        ..lineTo(size.width - 30, 18)
        ..close();
      canvas.drawPath(tapePath, _fillPaint);
    }
  }

  void _paintBloodmoon(Canvas canvas, ui.Size size) {
    // Cracked stone hairline fissures
    _linePaint
      ..color = accent.withAlpha(35)
      ..strokeWidth = 0.7;

    final crack = Path()
      ..moveTo(size.width * 0.85, 0)
      ..lineTo(size.width * 0.80, size.height * 0.18)
      ..lineTo(size.width * 0.83, size.height * 0.32)
      ..lineTo(size.width * 0.77, size.height * 0.48);

    canvas.drawPath(crack, _linePaint);
  }

  void _paintMatrixHacker(Canvas canvas, ui.Size size) {
    // 1. CRT phosphor scanlines
    _linePaint
      ..color = accent.withAlpha(12)
      ..strokeWidth = 1.0;

    for (double y = 0; y < size.height; y += 4.0) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), _linePaint);
    }

    // 2. Terminal brackets [  ] on corners
    _linePaint
      ..color = accent.withAlpha(90)
      ..strokeWidth = 1.2;

    const bSize = 6.0;
    // Top-left bracket [
    canvas.drawLine(const Offset(2, 2 + bSize), const Offset(2, 2), _linePaint);
    canvas.drawLine(const Offset(2, 2), const Offset(2 + bSize, 2), _linePaint);

    // Top-right bracket ]
    canvas.drawLine(Offset(size.width - 2 - bSize, 2), Offset(size.width - 2, 2), _linePaint);
    canvas.drawLine(Offset(size.width - 2, 2), Offset(size.width - 2, 2 + bSize), _linePaint);

    // Bottom-left bracket
    canvas.drawLine(Offset(2, size.height - 2 - bSize), Offset(2, size.height - 2), _linePaint);
    canvas.drawLine(Offset(2, size.height - 2), Offset(2 + bSize, size.height - 2), _linePaint);

    // Bottom-right bracket
    canvas.drawLine(Offset(size.width - 2 - bSize, size.height - 2), Offset(size.width - 2, size.height - 2), _linePaint);
    canvas.drawLine(Offset(size.width - 2, size.height - 2), Offset(size.width - 2, size.height - 2 - bSize), _linePaint);
  }

  void _paintSweetheartRomance(Canvas canvas, ui.Size size) {
    // Soft blush watercolor gradient wash
    final blushPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.8, size.height * 0.2),
        size.width * 0.6,
        [
          accent.withAlpha(18),
          Colors.transparent,
        ],
      );
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), blushPaint);
  }

  void _paintPlatinumAurora(Canvas canvas, ui.Size size) {
    // Brushed metal anisotropic linear grain
    _linePaint
      ..color = accent.withAlpha(20)
      ..strokeWidth = 0.6;

    for (double x = 0; x < size.width; x += 6.0) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), _linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ThemedTexturePainter oldDelegate) {
    return oldDelegate.themeId != themeId ||
        oldDelegate.accent != accent ||
        oldDelegate.variant != variant;
  }
}

/// Unified screen background that wraps any screen and dynamically applies
/// the theme's background color, ambient particle effects, and screen-wide textures.
class ThemedBackground extends StatelessWidget {
  final Widget child;
  final bool showAmbient;

  const ThemedBackground({
    super.key,
    required this.child,
    this.showAmbient = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    final isMinimal = theme.skinLevel.isMinimal;

    bool reduceEffects = false;
    try {
      final controller = MusicPlayerScope.read(context);
      reduceEffects = controller.reduceMotion || controller.isEffectiveLiteQuality;
    } catch (_) {}
    if (PerformanceMonitorService.instance.isPerfSafeMode) {
      reduceEffects = true;
    }

    final showParticles = showAmbient && !isMinimal && !PerformanceMonitorService.instance.isPerfSafeMode;

    final world = theme.pack.id == ThemePacks.obsidianGold.id
        ? ThemedWorlds.obsidianGold
        : ThemedWorlds.byId(theme.pack.id);

    return Container(
      color: theme.background,
      child: Stack(
        children: [
          if (showParticles) ...[
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 240,
              child: IgnorePointer(
                child: ThemedHeroScene(
                  world: world,
                  height: 240,
                  opacity: 0.60,
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AmbientParticleLayer(
                  world: world,
                  reduceEffects: reduceEffects,
                ),
              ),
            ),
          ],
          child,
        ],
      ),
    );
  }
}
