import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/bulk_edit_language_dialog.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/import_music_dialog.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/song_tile.dart';

/// Songs view displaying the current virtual collection, language playlist,
/// or library catalog with sorting, bulk language selection, and responsive layout.
class SongsView extends StatefulWidget {
  const SongsView({super.key});

  @override
  State<SongsView> createState() => _SongsViewState();
}

class _SongsViewState extends State<SongsView> {
  bool _selectionMode = false;
  final Set<String> _selectedSongIds = <String>{};

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;

    final songs = controller.filteredSongs;
    final hasActiveFilter = controller.selectedLanguageFilter != null ||
        controller.selectedMoodFilter != null ||
        controller.selectedGenreFilter != null ||
        controller.selectedAlbumFilter != null ||
        controller.selectedArtistFilter != null ||
        controller.activeSmartPlaylist != null ||
        controller.searchQuery.isNotEmpty;

    // Prune selections that may no longer be visible after filtering
    final visibleSongIds = songs.map((s) => s.id).toSet();
    final validSelectedIds = _selectedSongIds.intersection(visibleSongIds);
    final allVisibleSelected = songs.isNotEmpty && validSelectedIds.length == songs.length;
    final someVisibleSelected = validSelectedIds.isNotEmpty && validSelectedIds.length < songs.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 720;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Screen Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    controller.activeFilterTitle,
                                    style: TextStyle(
                                      color: primaryTextColor,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${songs.length} track(s) in collection',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: secondaryTextColor,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (hasActiveFilter) ...[
                                  OutlinedButton.icon(
                                    icon: const Icon(Icons.clear_all_rounded, size: 14),
                                    label: const Text('Reset filter'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: primaryTextColor,
                                      side: BorderSide(color: borderColor, width: 1),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                    onPressed: () {
                                      controller.clearAllFilters();
                                    },
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                FilledButton.icon(
                                  icon: const Icon(Icons.drive_folder_upload_rounded, size: 16),
                                  label: const Text('Import'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: isDark
                                        ? AppColors.pureWhite
                                        : AppColors.pureBlack,
                                    foregroundColor: isDark
                                        ? AppColors.pureBlack
                                        : AppColors.pureWhite,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  onPressed: () {
                                    showDialog(
                                      context: context,
                                      builder: (ctx) => const ImportMusicDialog(),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Action & Sort Toolbar
                        if (songs.isNotEmpty) ...[
                          Wrap(
                            spacing: 12,
                            runSpacing: 10,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (!_selectionMode) ...[
                                // Play All, Shuffle, Queue & Select Buttons
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                                        foregroundColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                      ),
                                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                                      label: const Text('Play All'),
                                      onPressed: () => controller.playAll(songs),
                                    ),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: primaryTextColor,
                                        side: BorderSide(color: borderColor),
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                      ),
                                      icon: const Icon(Icons.shuffle_rounded, size: 16),
                                      label: const Text('Shuffle'),
                                      onPressed: () => controller.shufflePlay(songs),
                                    ),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: secondaryTextColor,
                                        side: BorderSide(color: borderColor),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                      ),
                                      icon: const Icon(Icons.playlist_add_rounded, size: 16),
                                      label: const Text('Add to Queue'),
                                      onPressed: () {
                                        controller.addSongsToQueue(songs);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Added ${songs.length} track(s) to queue.'),
                                            duration: const Duration(seconds: 2),
                                          ),
                                        );
                                      },
                                    ),
                                    Tooltip(
                                      message: 'Enable multi-select mode for bulk language assignment',
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: secondaryTextColor,
                                          side: BorderSide(color: borderColor),
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                        ),
                                        icon: const Icon(Icons.checklist_rounded, size: 16),
                                        label: const Text('Select'),
                                        onPressed: () {
                                          setState(() {
                                            _selectionMode = true;
                                            _selectedSongIds.clear();
                                          });
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                // Active Bulk Selection Bar
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      '${validSelectedIds.length} of ${songs.length} selected',
                                      style: TextStyle(
                                        color: primaryTextColor,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        setState(() {
                                          if (allVisibleSelected) {
                                            _selectedSongIds.clear();
                                          } else {
                                            _selectedSongIds.addAll(visibleSongIds);
                                          }
                                        });
                                      },
                                      child: Text(
                                        allVisibleSelected ? 'Deselect All' : 'Select All',
                                        style: TextStyle(color: primaryTextColor, fontSize: 13),
                                      ),
                                    ),
                                    FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                                        foregroundColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                      ),
                                      icon: const Icon(Icons.translate_rounded, size: 16),
                                      label: Text(
                                        validSelectedIds.isEmpty
                                            ? 'Set Language'
                                            : 'Set Language (${validSelectedIds.length})',
                                      ),
                                      onPressed: validSelectedIds.isEmpty
                                          ? null
                                          : () async {
                                              final selectedSongs = songs
                                                  .where((s) => validSelectedIds.contains(s.id))
                                                  .toList();
                                              final res = await showDialog<bool>(
                                                context: context,
                                                builder: (ctx) => BulkEditLanguageDialog(songs: selectedSongs),
                                              );
                                              if (res == true && mounted) {
                                                setState(() {
                                                  _selectedSongIds.clear();
                                                  _selectionMode = false;
                                                });
                                              }
                                            },
                                    ),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: secondaryTextColor,
                                        side: BorderSide(color: borderColor),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                                      ),
                                      child: const Text('Done'),
                                      onPressed: () {
                                        setState(() {
                                          _selectionMode = false;
                                          _selectedSongIds.clear();
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ],

                              // Sort Dropdown
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'SORT BY:',
                                    style: TextStyle(
                                      color: secondaryTextColor,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  DropdownButtonHideUnderline(
                                    child: DropdownButton<SongSortOption>(
                                      value: controller.sortOption,
                                      dropdownColor: isDark ? AppColors.grey1A : AppColors.pureWhite,
                                      style: TextStyle(
                                        color: primaryTextColor,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      icon: Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: secondaryTextColor),
                                      items: const [
                                        DropdownMenuItem(
                                          value: SongSortOption.dateAdded,
                                          child: Text('Recently Added'),
                                        ),
                                        DropdownMenuItem(
                                          value: SongSortOption.title,
                                          child: Text('Title'),
                                        ),
                                        DropdownMenuItem(
                                          value: SongSortOption.artist,
                                          child: Text('Artist'),
                                        ),
                                        DropdownMenuItem(
                                          value: SongSortOption.album,
                                          child: Text('Album'),
                                        ),
                                        DropdownMenuItem(
                                          value: SongSortOption.duration,
                                          child: Text('Duration'),
                                        ),
                                        DropdownMenuItem(
                                          value: SongSortOption.mostPlayed,
                                          child: Text('Most Played'),
                                        ),
                                      ],
                                      onChanged: (opt) {
                                        if (opt != null) {
                                          controller.setSortOption(opt);
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Table Header for Desktop
                        if (isDesktop && songs.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 28,
                                  child: _selectionMode
                                      ? SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: Checkbox(
                                            value: allVisibleSelected
                                                ? true
                                                : (someVisibleSelected ? null : false),
                                            tristate: true,
                                            activeColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                                            checkColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                            onChanged: (val) {
                                              setState(() {
                                                if (val == true || someVisibleSelected) {
                                                  _selectedSongIds.addAll(visibleSongIds);
                                                } else {
                                                  _selectedSongIds.clear();
                                                }
                                              });
                                            },
                                          ),
                                        )
                                      : Text(
                                          '#',
                                          style: TextStyle(
                                            color: secondaryTextColor,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: Text(
                                    'TITLE',
                                    style: TextStyle(
                                      color: secondaryTextColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'ARTIST',
                                    style: TextStyle(
                                      color: secondaryTextColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'ALBUM',
                                    style: TextStyle(
                                      color: secondaryTextColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'MOOD',
                                    style: TextStyle(
                                      color: secondaryTextColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 48,
                                  child: Text(
                                    'TIME',
                                    style: TextStyle(
                                      color: secondaryTextColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 80),
                              ],
                            ),
                          ),
                          Divider(color: borderColor, height: 1),
                        ],
                      ],
                    ),
                  ),
                ),

                // Virtualized Track List or Empty State
                if (songs.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 24),
                        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.grey1A : AppColors.pureWhite,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: borderColor, width: 1),
                        ),
                        child: EmptyStateView(
                          icon: Icons.music_off_rounded,
                          title: 'No songs found',
                          subtitle: hasActiveFilter
                              ? 'No tracks match the current filter or search criteria.'
                              : 'Import your local audio files to populate this collection.',
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    sliver: SliverList.builder(
                      itemCount: songs.length,
                      itemBuilder: (context, i) {
                        final song = songs[i];
                        return SongTile(
                          song: song,
                          index: i,
                          isDesktop: isDesktop,
                          isSelectable: _selectionMode,
                          isChecked: validSelectedIds.contains(song.id),
                          onCheckChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _selectedSongIds.add(song.id);
                              } else {
                                _selectedSongIds.remove(song.id);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
