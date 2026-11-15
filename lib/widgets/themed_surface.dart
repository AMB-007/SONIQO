import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Surface styling variants for the SONIQO MONO design system.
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

/// A crisp, lightweight, high-performance container adhering strictly to SONIQO MONO:
/// 0dp sharp rectangles, 1px hairline greyscale borders, zero gradients, zero shadows.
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

    final baseFill = customColor ?? _resolveBaseColor(theme, variant);
    final borderColor = customBorderColor ?? _resolveBorderColor(theme, variant);

    Widget content = Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding ?? EdgeInsets.zero,
      decoration: BoxDecoration(
        color: baseFill,
        borderRadius: BorderRadius.zero,
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: child,
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: theme.inverse.withAlpha(20),
          child: content,
        ),
      );
    }

    return content;
  }

  Color _resolveBaseColor(SoniqoTheme theme, ThemedSurfaceVariant variant) {
    switch (variant) {
      case ThemedSurfaceVariant.card:
        return theme.surface;
      case ThemedSurfaceVariant.cardRaised:
      case ThemedSurfaceVariant.tile:
        return theme.surfaceRaised;
      case ThemedSurfaceVariant.sheet:
      case ThemedSurfaceVariant.dialog:
        return theme.surface;
      case ThemedSurfaceVariant.miniPlayer:
      case ThemedSurfaceVariant.bottomNav:
        return theme.surface;
      case ThemedSurfaceVariant.chip:
        return theme.surface;
    }
  }

  Color _resolveBorderColor(SoniqoTheme theme, ThemedSurfaceVariant variant) {
    return theme.border;
  }
}

/// Unified screen background for SONIQO MONO.
/// Pure black or pure white solid background with zero decorative layers.
class ThemedBackground extends StatelessWidget {
  final Widget child;
  final bool showAmbient;

  const ThemedBackground({
    super.key,
    required this.child,
    this.showAmbient = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    return ColoredBox(
      color: theme.background,
      child: child,
    );
  }
}
