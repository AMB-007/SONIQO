import 'dart:async';
import 'package:flutter/material.dart';
import 'app_theme.dart';
export 'app_theme.dart';

/// Lightweight representation for backwards compatibility.
class MonoWorld {
  final String id;
  final String displayName;
  const MonoWorld({required this.id, required this.displayName});
}

/// Central theme controller managing the single SONIQO MONO design system.
/// Supports two strictly greyscale appearances: Black, White, or Follow system.
class ThemeManager extends ChangeNotifier {
  static final ThemeManager instance = ThemeManager._();
  ThemeManager._();

  static const String prefAppearanceKey = 'soniqo_mono_appearance';

  MonoAppearance _appearance = MonoAppearance.black;
  bool _isInitialized = false;

  MonoAppearance get appearance => _appearance;

  /// Backwards compatibility getters
  SkinLevel get skinLevel => SkinLevel.minimal;
  MonoWorld get activeWorld => MonoWorld(
        id: _appearance == MonoAppearance.white ? 'white' : 'black',
        displayName: _appearance.displayName,
      );

  /// Returns the active SoniqoTheme tokens based on the selected appearance.
  SoniqoTheme get activeTheme {
    switch (_appearance) {
      case MonoAppearance.white:
        return SoniqoTheme.white();
      case MonoAppearance.black:
      case MonoAppearance.system:
        // System brightness is handled reactively by MaterialApp theme/darkTheme
        return SoniqoTheme.black();
    }
  }

  /// Evaluates active tokens with explicit system brightness.
  SoniqoTheme themeForBrightness(Brightness systemBrightness) {
    return SoniqoTheme.forAppearance(_appearance, systemBrightness: systemBrightness);
  }

  /// Initialises appearance from persisted storage before the first frame renders.
  Future<void> init({String? initialAppearance}) async {
    if (_isInitialized) return;
    _isInitialized = true;

    if (initialAppearance != null) {
      if (initialAppearance == 'white') {
        _appearance = MonoAppearance.white;
      } else if (initialAppearance == 'system') {
        _appearance = MonoAppearance.system;
      } else {
        _appearance = MonoAppearance.black;
      }
    }
    notifyListeners();
  }

  /// Sets and persists the appearance (Black, White, Follow system).
  Future<void> setAppearance(
    MonoAppearance appearance, {
    Future<void> Function(String key, String value)? onSavePref,
  }) async {
    if (_appearance == appearance) return;
    _appearance = appearance;
    notifyListeners();

    if (onSavePref != null) {
      await onSavePref(prefAppearanceKey, appearance.name);
    }
  }

  /// Compatibility methods for tests and legacy callers
  Future<void> applyPack([dynamic pack]) async {
    notifyListeners();
  }

  Future<void> setSkinLevel([dynamic level]) async {
    notifyListeners();
  }
}

/// InheritedWidget providing the active SoniqoTheme down the widget tree.
class ThemedWorldScope extends InheritedWidget {
  final SoniqoTheme theme;

  const ThemedWorldScope({
    super.key,
    required this.theme,
    required super.child,
  });

  static SoniqoTheme of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemedWorldScope>();
    return scope?.theme ?? ThemeManager.instance.activeTheme;
  }

  @override
  bool updateShouldNotify(ThemedWorldScope oldWidget) =>
      oldWidget.theme.isDark != theme.isDark;
}
