import 'package:flutter/material.dart';
import '../models/smart_playlist.dart';
import '../theme/app_theme.dart';
import 'create_playlist_dialog.dart';
import 'import_music_dialog.dart';
import 'music_player_scope.dart';

/// Desktop navigation sidebar with monochrome styling, organized into
/// HOME, YOUR LIBRARY (Languages, Moods, Genres, Artists, Albums), PLAYLISTS, and IMPORT sections,
/// complete with real dynamic song count badges.
class LibrarySidebar extends StatefulWidget {
  final double width;

  const LibrarySidebar({super.key, this.width = 250});

  @override
  State<LibrarySidebar> createState() => _LibrarySidebarState();
}

class _LibrarySidebarState extends State<LibrarySidebar> {
  bool _languagesExpanded = true;
  bool _moodsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isDark ? AppColors.grey12 : AppColors.greyF5;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;

    return Container(
      width: widget.width,
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(right: BorderSide(color: borderColor, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Branding Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Row(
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
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'SONIQO',
                      style: TextStyle(
                        color: primaryTextColor,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.0,
                      ),
                    ),
                    Text(
                      'SMART LIBRARY',
                      style: TextStyle(
                        color: secondaryTextColor,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(color: borderColor, height: 1),

          // Scrollable Navigation List
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              children: [
                // ==================== HOME SECTION ====================
                _buildSectionHeader('HOME', secondaryTextColor),
                _buildNavItem(
                  icon: Icons.dashboard_outlined,
                  title: 'Overview',
                  isSelected: controller.navIndex == 0,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  borderColor: borderColor,
                  isDark: isDark,
                  onTap: () => controller.setNavIndex(0),
                ),
                _buildNavItem(
                  icon: Icons.music_note_rounded,
                  title: 'All Songs',
                  count: controller.totalSongsCount,
                  isSelected: controller.navIndex == 1 &&
                      controller.selectedLanguageFilter == null &&
                      controller.selectedMoodFilter == null &&
                      controller.selectedGenreFilter == null &&
                      controller.selectedArtistFilter == null &&
                      controller.selectedAlbumFilter == null &&
                      controller.activeSmartPlaylist == null,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  borderColor: borderColor,
                  isDark: isDark,
                  onTap: () {
                    controller.clearAllFilters();
                    controller.setNavIndex(1);
                  },
                ),
                _buildNavItem(
                  icon: Icons.history_rounded,
                  title: 'Recently Played',
                  count: controller.recentlyPlayed.length,
                  isSelected: false,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  borderColor: borderColor,
                  isDark: isDark,
                  onTap: () {
                    controller.selectSmartPlaylist(
                      SmartPlaylist(
                        id: 'recent',
                        name: 'Recently Played',
                        description: 'Recently listened tracks',
                        rules: const [],
                      ),
                    );
                  },
                ),
                _buildNavItem(
                  icon: Icons.favorite_outline_rounded,
                  title: 'Favorites',
                  count: controller.favoriteSongs.length,
                  isSelected: controller.navIndex == 5,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  borderColor: borderColor,
                  isDark: isDark,
                  onTap: () => controller.setNavIndex(5),
                ),

                const SizedBox(height: 12),
                Divider(color: borderColor, height: 1),
                const SizedBox(height: 12),

                // ==================== YOUR LIBRARY SECTION ====================
                _buildSectionHeader('YOUR LIBRARY', secondaryTextColor),

                // Expandable Languages Group
                _buildCollapsibleHeader(
                  title: 'Languages',
                  icon: Icons.translate_rounded,
                  isExpanded: _languagesExpanded,
                  textColor: primaryTextColor,
                  secondaryColor: secondaryTextColor,
                  onToggle: () {
                    setState(() {
                      _languagesExpanded = !_languagesExpanded;
                    });
                  },
                ),
                if (_languagesExpanded) ...[
                  ...MusicLanguages.all.map((lang) {
                    final isSelected = controller.navIndex == 1 && controller.selectedLanguageFilter == lang;
                    final count = controller.countForLanguage(lang);
                    return Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: _buildNavItem(
                        icon: Icons.language_rounded,
                        title: lang,
                        count: count,
                        isSelected: isSelected,
                        primaryTextColor: primaryTextColor,
                        secondaryTextColor: secondaryTextColor,
                        borderColor: borderColor,
                        isDark: isDark,
                        onTap: () => controller.selectLanguageFilter(lang),
                      ),
                    );
                  }),
                ],

                const SizedBox(height: 4),

                // Expandable Moods Group
                _buildCollapsibleHeader(
                  title: 'Moods',
                  icon: Icons.bubble_chart_outlined,
                  isExpanded: _moodsExpanded,
                  textColor: primaryTextColor,
                  secondaryColor: secondaryTextColor,
                  onToggle: () {
                    setState(() {
                      _moodsExpanded = !_moodsExpanded;
                    });
                  },
                ),
                if (_moodsExpanded) ...[
                  ...MusicMoods.all.map((mood) {
                    final isSelected = controller.navIndex == 1 && controller.selectedMoodFilter == mood;
                    final count = controller.countForMood(mood);
                    return Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: _buildNavItem(
                        icon: Icons.lens_blur_rounded,
                        title: mood,
                        count: count,
                        isSelected: isSelected,
                        primaryTextColor: primaryTextColor,
                        secondaryTextColor: secondaryTextColor,
                        borderColor: borderColor,
                        isDark: isDark,
                        onTap: () => controller.selectMoodFilter(mood),
                      ),
                    );
                  }),
                ],

                const SizedBox(height: 4),

                _buildNavItem(
                  icon: Icons.album_rounded,
                  title: 'Albums',
                  count: controller.albumMap.length,
                  isSelected: controller.navIndex == 2,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  borderColor: borderColor,
                  isDark: isDark,
                  onTap: () => controller.setNavIndex(2),
                ),
                _buildNavItem(
                  icon: Icons.person_rounded,
                  title: 'Artists',
                  count: controller.artistMap.length,
                  isSelected: controller.navIndex == 3,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  borderColor: borderColor,
                  isDark: isDark,
                  onTap: () => controller.setNavIndex(3),
                ),

                const SizedBox(height: 12),
                Divider(color: borderColor, height: 1),
                const SizedBox(height: 12),

                // ==================== PLAYLISTS SECTION ====================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSectionHeader('PLAYLISTS', secondaryTextColor),
                    IconButton(
                      icon: const Icon(Icons.add_rounded, size: 16),
                      tooltip: 'Create Playlist',
                      color: secondaryTextColor,
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => const CreatePlaylistDialog(),
                        );
                      },
                    ),
                  ],
                ),
                _buildNavItem(
                  icon: Icons.queue_music_rounded,
                  title: 'My Playlists',
                  count: controller.playlists.length,
                  isSelected: controller.navIndex == 4,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  borderColor: borderColor,
                  isDark: isDark,
                  onTap: () => controller.setNavIndex(4),
                ),

                const SizedBox(height: 12),
                Divider(color: borderColor, height: 1),
                const SizedBox(height: 12),

                // ==================== IMPORT SECTION ====================
                _buildSectionHeader('IMPORT & SCAN', secondaryTextColor),
                _buildNavItem(
                  icon: Icons.drive_folder_upload_rounded,
                  title: 'Import Music',
                  isSelected: false,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  borderColor: borderColor,
                  isDark: isDark,
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => const ImportMusicDialog(),
                    );
                  },
                ),
                _buildNavItem(
                  icon: Icons.sync_rounded,
                  title: 'Rescan Library',
                  isSelected: false,
                  primaryTextColor: primaryTextColor,
                  secondaryTextColor: secondaryTextColor,
                  borderColor: borderColor,
                  isDark: isDark,
                  onTap: () => controller.rescanLibrary(),
                ),
              ],
            ),
          ),

          // Bottom Library and DB Status Card
          Divider(color: borderColor, height: 1),
          Padding(
            padding: const EdgeInsets.all(14.0),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.grey1A : AppColors.pureWhite,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: borderColor, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: controller.isBackendConnected ? primaryTextColor : secondaryTextColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          controller.isSyncing
                              ? 'SYNCING...'
                              : controller.isBackendConnected
                                  ? 'MYSQL CONNECTED'
                                  : 'OFFLINE MODE',
                          style: TextStyle(
                            color: primaryTextColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: controller.isSyncing ? null : () => controller.syncWithBackend(),
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.all(2.0),
                          child: Icon(Icons.refresh_rounded, size: 14, color: secondaryTextColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${controller.totalSongsCount} songs • ${controller.favoriteSongs.length} favorites\n${controller.countForLanguage('Malayalam')} Mal • ${controller.countForLanguage('Tamil')} Tam • ${controller.countForLanguage('Hindi')} Hin',
                    style: TextStyle(
                      color: secondaryTextColor,
                      fontSize: 10,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: Text(
        title,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildCollapsibleHeader({
    required String title,
    required IconData icon,
    required bool isExpanded,
    required Color textColor,
    required Color secondaryColor,
    required VoidCallback onToggle,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 16, color: secondaryColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              isExpanded ? Icons.keyboard_arrow_down_rounded : Icons.keyboard_arrow_right_rounded,
              size: 16,
              color: secondaryColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String title,
    int? count,
    required bool isSelected,
    required Color primaryTextColor,
    required Color secondaryTextColor,
    required Color borderColor,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    final itemBg = isSelected
        ? (isDark ? AppColors.grey24 : AppColors.pureWhite)
        : Colors.transparent;
    final itemFg = isSelected ? primaryTextColor : secondaryTextColor;
    final itemBorder = isSelected
        ? (isDark ? AppColors.grey33 : AppColors.greyD9)
        : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: itemBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: itemBorder, width: 1),
            ),
            child: Row(
              children: [
                Icon(icon, size: 16, color: itemFg),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: itemFg,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (count != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark ? AppColors.pureWhite : AppColors.pureBlack)
                          : (isDark ? AppColors.grey24 : AppColors.greyD9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        color: isSelected
                            ? (isDark ? AppColors.pureBlack : AppColors.pureWhite)
                            : secondaryTextColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
