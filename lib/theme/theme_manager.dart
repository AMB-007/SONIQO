import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/widget_service.dart';
import 'themed_worlds.dart';

/// Central theme controller managing active theme, live previews, persistence,
/// night-mode scheduling, and dynamic launcher icon switching.
class ThemeManager extends ChangeNotifier {
  static final ThemeManager instance = ThemeManager._();
  ThemeManager._();

  static const String _prefThemeKey = 'soniqo_active_theme_world';
  static const String _prefIconSwitchKey = 'soniqo_dynamic_icon_switch';
  static const String _prefNightSwitchKey = 'soniqo_auto_night_switch';

  static const MethodChannel _iconChannel = MethodChannel('com.soniqo.theme/launcher_icon');

  ThemedWorld _currentWorld = ThemedWorlds.obsidianGold;
  ThemedWorld? _previewWorld;
  bool _isIconChangeEnabled = false;
  bool _autoNightSwitchEnabled = false;
  bool _isInitialized = false;

  ThemedWorld get currentWorld => _currentWorld;
  ThemedWorld? get previewWorld => _previewWorld;
  ThemedWorld get activeWorld => _previewWorld ?? _currentWorld;
  bool get isIconChangeEnabled => _isIconChangeEnabled;
  bool get autoNightSwitchEnabled => _autoNightSwitchEnabled;
  bool get isPreviewing => _previewWorld != null;

  /// Loads persisted theme preference before the first frame renders.
  Future<void> init({String? initialThemeId, bool? iconSwitch, bool? nightSwitch}) async {
    if (_isInitialized) return;
    _isInitialized = true;

    if (initialThemeId != null) {
      _currentWorld = ThemedWorlds.byId(initialThemeId);
    }
    if (iconSwitch != null) {
      _isIconChangeEnabled = iconSwitch;
    }
    if (nightSwitch != null) {
      _autoNightSwitchEnabled = nightSwitch;
    }

    _checkNightSwitchSchedule();
    notifyListeners();
  }

  void _checkNightSwitchSchedule() {
    if (!_autoNightSwitchEnabled) return;
    final hour = DateTime.now().hour;
    // Auto switch to Midnight Jazz after 9 PM (21:00) and before 6 AM
    if (hour >= 21 || hour < 6) {
      if (_currentWorld.id == ThemedWorlds.obsidianGold.id) {
        _currentWorld = ThemedWorlds.midnightJazz;
      }
    }
  }

  /// Temporarily previews a theme across the application.
  void preview(ThemedWorld world) {
    _previewWorld = world;
    notifyListeners();
  }

  /// Cancels any active preview and restores the saved theme.
  void cancelPreview() {
    if (_previewWorld != null) {
      _previewWorld = null;
      notifyListeners();
    }
  }

  /// Permanently applies and persists the chosen theme.
  Future<void> applyWorld(ThemedWorld world, {Future<void> Function(String key, String value)? onSavePref}) async {
    _currentWorld = world;
    _previewWorld = null;
    notifyListeners();

    if (onSavePref != null) {
      await onSavePref(_prefThemeKey, world.id);
    }

    if (_isIconChangeEnabled) {
      _updateLauncherIcon(world.id);
    }
    WidgetService.instance.syncWidget(song: null, isPlaying: false, world: world).catchError((_) {});
  }

  /// Toggles dynamic launcher icon switching.
  Future<void> setIconChangeEnabled(bool enabled, {Future<void> Function(String key, String value)? onSavePref}) async {
    _isIconChangeEnabled = enabled;
    notifyListeners();
    if (onSavePref != null) {
      await onSavePref(_prefIconSwitchKey, enabled ? 'true' : 'false');
    }
    if (enabled) {
      _updateLauncherIcon(_currentWorld.id);
    } else {
      // Revert to default
      _updateLauncherIcon('default');
    }
  }

  /// Toggles automatic night theme switching.
  Future<void> setAutoNightSwitch(bool enabled, {Future<void> Function(String key, String value)? onSavePref}) async {
    _autoNightSwitchEnabled = enabled;
    if (enabled) {
      _checkNightSwitchSchedule();
    }
    notifyListeners();
    if (onSavePref != null) {
      await onSavePref(_prefNightSwitchKey, enabled ? 'true' : 'false');
    }
  }

  /// Calls native Android platform channel to switch the `<activity-alias>`.
  Future<void> _updateLauncherIcon(String themeId) async {
    try {
      await _iconChannel.invokeMethod('setLauncherIcon', {'themeId': themeId});
    } on MissingPluginException {
      // Silent fallback on non-Android platforms or tests
    } catch (e) {
      debugPrint('[ThemeManager] Launcher icon update notice: $e');
    }
  }
}

/// InheritedWidget providing the active ThemedWorld down the widget tree.
class ThemedWorldScope extends InheritedWidget {
  final ThemedWorld world;

  const ThemedWorldScope({
    super.key,
    required this.world,
    required super.child,
  });

  static ThemedWorld of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ThemedWorldScope>();
    return scope?.world ?? ThemeManager.instance.activeWorld;
  }

  @override
  bool updateShouldNotify(ThemedWorldScope oldWidget) => oldWidget.world.id != world.id;
}
