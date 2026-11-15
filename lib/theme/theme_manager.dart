import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/widget_service.dart';
import 'theme_pack.dart';
import 'themed_worlds.dart';

export 'theme_pack.dart';

/// Central theme controller managing active theme, live previews, persistence,
/// skin rendering level, night-mode scheduling, and dynamic launcher icon switching.
class ThemeManager extends ChangeNotifier {
  static final ThemeManager instance = ThemeManager._();
  ThemeManager._();

  static const String _prefThemeKey = 'soniqo_active_theme_world';
  static const String _prefSkinLevelKey = 'soniqo_skin_level';
  static const String _prefIconSwitchKey = 'soniqo_dynamic_icon_switch';
  static const String _prefNightSwitchKey = 'soniqo_auto_night_switch';

  static const MethodChannel _iconChannel = MethodChannel('com.soniqo.theme/launcher_icon');

  ThemePack _currentPack = ThemePacks.obsidianGold;
  ThemePack? _previewPack;
  SkinLevel _skinLevel = SkinLevel.fullWorld;
  bool _isIconChangeEnabled = false;
  bool _autoNightSwitchEnabled = false;
  bool _isInitialized = false;

  ThemePack get currentPack => _currentPack;
  ThemePack? get activePreviewPack => _previewPack;
  ThemePack get activePack => _previewPack ?? _currentPack;
  SkinLevel get skinLevel => _skinLevel;

  // Compatibility getters for existing ThemedWorld references
  ThemedWorld get currentWorld => ThemedWorlds.byId(_currentPack.id);
  ThemedWorld? get previewWorld => _previewPack != null ? ThemedWorlds.byId(_previewPack!.id) : null;
  ThemedWorld get activeWorld => ThemedWorlds.byId(activePack.id);

  bool get isIconChangeEnabled => _isIconChangeEnabled;
  bool get autoNightSwitchEnabled => _autoNightSwitchEnabled;
  bool get isPreviewing => _previewPack != null;

  /// Loads persisted theme preference before the first frame renders.
  Future<void> init({
    String? initialThemeId,
    String? skinLevel,
    bool? iconSwitch,
    bool? nightSwitch,
  }) async {
    if (_isInitialized) return;
    _isInitialized = true;

    if (initialThemeId != null) {
      _currentPack = ThemePacks.byId(initialThemeId);
    }
    if (skinLevel != null) {
      _skinLevel = (skinLevel == 'minimal') ? SkinLevel.minimal : SkinLevel.fullWorld;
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
      if (_currentPack.id == ThemePacks.obsidianGold.id) {
        _currentPack = ThemePacks.midnightJazz;
      }
    }
  }

  /// Temporarily previews a theme across the application.
  void preview(ThemedWorld world) {
    _previewPack = ThemePacks.byId(world.id);
    notifyListeners();
  }

  /// Temporarily previews a theme pack across the application.
  void previewPack(ThemePack pack) {
    _previewPack = pack;
    notifyListeners();
  }

  /// Cancels any active preview and restores the saved theme.
  void cancelPreview() {
    if (_previewPack != null) {
      _previewPack = null;
      notifyListeners();
    }
  }

  /// Permanently applies and persists the chosen theme.
  Future<void> applyWorld(ThemedWorld world, {Future<void> Function(String key, String value)? onSavePref}) async {
    await applyPack(ThemePacks.byId(world.id), onSavePref: onSavePref);
  }

  /// Permanently applies and persists the chosen theme pack.
  Future<void> applyPack(ThemePack pack, {Future<void> Function(String key, String value)? onSavePref}) async {
    _currentPack = pack;
    _previewPack = null;
    notifyListeners();

    if (onSavePref != null) {
      await onSavePref(_prefThemeKey, pack.id);
    }

    if (_isIconChangeEnabled) {
      unawaited(_updateLauncherIcon(pack.id));
    }
    unawaited(WidgetService.instance.syncWidget(song: null, isPlaying: false, world: ThemedWorlds.byId(pack.id)).catchError((_) {}));
  }

  /// Sets skin rendering level (Minimal vs Full World) and persists it.
  Future<void> setSkinLevel(SkinLevel level, {Future<void> Function(String key, String value)? onSavePref}) async {
    _skinLevel = level;
    notifyListeners();
    if (onSavePref != null) {
      await onSavePref(_prefSkinLevelKey, level.name);
    }
  }

  /// Toggles dynamic launcher icon switching.
  Future<void> setIconChangeEnabled(bool enabled, {Future<void> Function(String key, String value)? onSavePref}) async {
    _isIconChangeEnabled = enabled;
    notifyListeners();
    if (onSavePref != null) {
      await onSavePref(_prefIconSwitchKey, enabled ? 'true' : 'false');
    }
    if (enabled) {
      unawaited(_updateLauncherIcon(_currentPack.id));
    } else {
      // Revert to default
      unawaited(_updateLauncherIcon('default'));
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
