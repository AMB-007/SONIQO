import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'controllers/music_player_controller.dart';
import 'screens/music_main_shell.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
import 'theme/theme_manager.dart';
import 'widgets/music_player_scope.dart';

/// Root application widget configuring themes and central controller scope.
class MusicPlayerApp extends StatefulWidget {
  final MusicPlayerController? controller;
  final bool skipSplashScreen;

  const MusicPlayerApp({
    super.key,
    this.controller,
    this.skipSplashScreen = false,
  });

  @override
  State<MusicPlayerApp> createState() => _MusicPlayerAppState();
}

class _MusicPlayerAppState extends State<MusicPlayerApp> {
  late final MusicPlayerController _controller;
  bool _ownsController = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
    } else {
      _controller = MusicPlayerController();
      _ownsController = true;
    }

    _controller.getSetting('soniqo_active_theme_world').then((themeId) {
      _controller.getSetting('soniqo_skin_level').then((skinLevel) {
        _controller.getSetting('soniqo_dynamic_icon_switch').then((iconSwitch) {
          _controller.getSetting('soniqo_auto_night_switch').then((nightSwitch) {
            ThemeManager.instance.init(
              initialThemeId: themeId,
              skinLevel: skinLevel,
              iconSwitch: iconSwitch == 'true',
              nightSwitch: nightSwitch == 'true',
            );
          });
        });
      });
    }).catchError((_) {});
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([ThemeManager.instance, _controller.performanceOverlayNotifier]),
      builder: (context, _) {
        final themeManager = ThemeManager.instance;
        final activePack = themeManager.activePack;
        final activeThemeData = AppTheme.themeForPack(activePack, themeManager.skinLevel);

        // Apply edge-to-edge transparent system bars with brightness matching active theme
        final isDark = activePack.isDark;
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
            systemNavigationBarContrastEnforced: false,
          ),
        );

        // Update Recents / App Switcher label & primary color live
        SystemChrome.setApplicationSwitcherDescription(
          ApplicationSwitcherDescription(
            label: 'SONIQO • ${activePack.displayName}',
            primaryColor: activePack.accent.toARGB32(),
          ),
        );

        return ThemedWorldScope(
          world: themeManager.activeWorld,
          child: MusicPlayerScope(
            controller: _controller,
            child: MaterialApp(
              title: 'SONIQO',
              debugShowCheckedModeBanner: false,
              showPerformanceOverlay: _controller.showPerformanceOverlay,
              theme: activeThemeData,
              darkTheme: activeThemeData,
              themeMode: activePack.isDark ? ThemeMode.dark : ThemeMode.light,
              home: (widget.controller != null || widget.skipSplashScreen)
                  ? const MusicMainShell()
                  : const SoniqoSplashScreen(),
            ),
          ),
        );
      },
    );
  }
}
