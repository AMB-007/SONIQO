import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'music_player_scope.dart';

/// Bottom navigation bar adapted for Android and narrow screen viewports.
class MobileBottomNavigation extends StatelessWidget {
  const MobileBottomNavigation({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? AppColors.grey12 : AppColors.pureWhite;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;

    final navItems = [
      (0, 'Home', Icons.home_filled),
      (1, 'Songs', Icons.music_note_rounded),
      (2, 'Albums', Icons.album_rounded),
      (4, 'Playlists', Icons.queue_music_rounded),
      (5, 'Favorites', Icons.favorite_rounded),
    ];

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: navItems.map((item) {
              final (idx, label, icon) = item;
              final isSelected = controller.navIndex == idx;
              final color = isSelected ? primaryTextColor : secondaryTextColor;

              return Expanded(
                child: InkWell(
                  onTap: () => controller.setNavIndex(idx),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 20, color: color),
                        const SizedBox(height: 3),
                        Text(
                          label,
                          style: TextStyle(
                            color: color,
                            fontSize: 10,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
