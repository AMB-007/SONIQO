import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'import_music_dialog.dart';
import 'music_player_scope.dart';
import 'music_search_bar.dart';
import 'settings_dialog.dart';

/// Top application header containing branding, search field, and global actions.
class AppHeader extends StatelessWidget {
  final bool showSearchBar;
  final bool showBranding;

  const AppHeader({
    super.key,
    this.showSearchBar = true,
    this.showBranding = true,
  });

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final surfaceColor = isDark ? AppColors.grey12 : AppColors.greyF5;

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: surfaceColor,
        border: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      child: Row(
        children: [
          if (showBranding) ...[
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    Icons.graphic_eq_rounded,
                    size: 18,
                    color: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'SONIQO',
                  style: TextStyle(
                    color: primaryTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.0,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'MUSIC',
                  style: TextStyle(
                    color: secondaryTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 24),
          ],
          if (showSearchBar)
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: const MusicSearchBar(),
                ),
              ),
            )
          else
            const Spacer(),
          // Action buttons
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.add_rounded, size: 20),
                tooltip: 'Import music',
                color: primaryTextColor,
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => const ImportMusicDialog(),
                  );
                },
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) => RotationTransition(
                    turns: anim,
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    key: ValueKey<bool>(isDark),
                    size: 20,
                  ),
                ),
                tooltip: isDark
                    ? 'Switch to Light theme'
                    : 'Switch to Dark theme',
                color: primaryTextColor,
                onPressed: () => controller.toggleTheme(),
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.tune_rounded, size: 20),
                tooltip: 'Settings',
                color: primaryTextColor,
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => const SettingsDialog(),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
