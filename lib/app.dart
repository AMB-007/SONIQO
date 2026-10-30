import 'package:flutter/material.dart';
import 'controllers/music_player_controller.dart';
import 'screens/music_main_shell.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';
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
      listenable: _controller,
      builder: (context, _) {
        return MusicPlayerScope(
          controller: _controller,
          child: MaterialApp(
            title: 'SONIQO',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: (widget.controller != null || widget.skipSplashScreen)
                ? const MusicMainShell()
                : const SoniqoSplashScreen(),
          ),
        );
      },
    );
  }
}
