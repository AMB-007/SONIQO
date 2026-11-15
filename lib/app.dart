import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'controllers/music_player_controller.dart';
import 'screens/music_main_shell.dart';
import 'screens/splash_screen.dart';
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

    _controller.getSetting(ThemeManager.prefAppearanceKey).then((appearance) {
      ThemeManager.instance.init(initialAppearance: appearance);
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
        final systemBrightness = View.of(context).platformDispatcher.platformBrightness;
        final isDark = themeManager.appearance.isDark(systemBrightness);
        final activeTheme = isDark ? SoniqoTheme.black() : SoniqoTheme.white();
        final darkThemeData = AppTheme.themeForAppearance(MonoAppearance.black);
        final lightThemeData = AppTheme.themeForAppearance(MonoAppearance.white);

        final themeMode = themeManager.appearance == MonoAppearance.black
            ? ThemeMode.dark
            : (themeManager.appearance == MonoAppearance.white ? ThemeMode.light : ThemeMode.system);

        // Apply edge-to-edge transparent system bars with brightness matching active appearance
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

        // Update Recents / App Switcher label & primary color live (no white/black flash at launch)
        SystemChrome.setApplicationSwitcherDescription(
          ApplicationSwitcherDescription(
            label: 'SONIQO',
            primaryColor: isDark ? 0xFF000000 : 0xFFFFFFFF,
          ),
        );

        return ThemedWorldScope(
          theme: activeTheme,
          child: MusicPlayerScope(
            controller: _controller,
            child: MaterialApp(
              title: 'SONIQO',
              debugShowCheckedModeBanner: false,
              showPerformanceOverlay: _controller.showPerformanceOverlay,
              theme: lightThemeData,
              darkTheme: darkThemeData,
              themeMode: themeMode,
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
