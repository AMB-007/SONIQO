import 'dart:io';
import 'package:flutter/material.dart';
import '../controllers/music_player_controller.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import '../utils/app_strings.dart';
import '../widgets/fast_alphabet_scroller.dart';
import '../widgets/import_music_dialog.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/song_actions_bottom_sheet.dart';
import 'album_detail_view.dart';
import 'artist_detail_view.dart';
import 'folder_details_view.dart';

/// Full mobile Library screen supporting Songs, Albums, Artists, and Folders tabs
/// with search, sorting, filtering, multi-select, batch removal/deletion, and folder import.
/// Strictly conforms to the SONIQO 2.0 Monochrome identity.
class LibraryView extends StatefulWidget {
  const LibraryView({super.key});

  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _songsScrollController = ScrollController();
  final ScrollController _artistsScrollController = ScrollController();
  bool _isSearching = false;
  bool _isMultiSelect = false;
  final Set<String> _selectedSongIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _songsScrollController.dispose();
    _artistsScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final songs = controller.filteredSongs;
    final albums = controller.albumMap;
    final artists = controller.artistMap;
    final folders = controller.folderMap;

    return PopScope(
      canPop: !_isSearching && !_isMultiSelect,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isSearching) {
          setState(() {
            _isSearching = false;
            _searchController.clear();
            controller.setSearchQuery('');
          });
          return;
        }
        if (_isMultiSelect) {
          setState(() {
            _isMultiSelect = false;
            _selectedSongIds.clear();
          });
          return;
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.primaryBackground,
        appBar: PreferredSize(
          preferredSize: Size.fromHeight(_isSearching ? 164 : 112),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.primaryBackground,
              border: Border(bottom: BorderSide(color: AppColors.subtleBorder, width: 0.8)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top Action Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Row(
                      children: [
                        const Text(
                          'Library',
                          style: TextStyle(
                            color: AppColors.primaryText,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const Spacer(),
                        // Multi-select toggle
                        IconButton(
                          icon: Icon(
                            _isMultiSelect ? Icons.checklist_rtl_rounded : Icons.checklist_rounded,
                            color: _isMultiSelect ? AppColors.silver : AppColors.primaryText,
                          ),
                          tooltip: 'Multi-Select',
                          onPressed: () {
                            setState(() {
                              _isMultiSelect = !_isMultiSelect;
                              if (!_isMultiSelect) _selectedSongIds.clear();
                            });
                          },
                        ),
                        // Search toggle
                        IconButton(
                          icon: Icon(
                            _isSearching ? Icons.close_rounded : Icons.search_rounded,
                            color: _isSearching ? AppColors.silver : AppColors.primaryText,
                          ),
                          tooltip: 'Search',
                          onPressed: () {
                            setState(() {
                              _isSearching = !_isSearching;
                              if (!_isSearching) {
                                _searchController.clear();
                                controller.setSearchQuery('');
                              }
                            });
                          },
                        ),
                        // Sort Menu
                        PopupMenuButton<SongSortOption>(
                          icon: const Icon(Icons.sort_rounded, color: AppColors.silver),
                          tooltip: 'Sort Options',
                          color: AppColors.elevatedSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: const BorderSide(color: AppColors.subtleBorder, width: 1),
                          ),
                          onSelected: (opt) => controller.setSortOption(opt),
                          itemBuilder: (ctx) => [
                            _buildSortItem(SongSortOption.dateAdded, 'Recently Added', controller.sortOption),
                            _buildSortItem(SongSortOption.title, 'Title (A-Z)', controller.sortOption),
                            _buildSortItem(SongSortOption.artist, 'Artist (A-Z)', controller.sortOption),
                            _buildSortItem(SongSortOption.album, 'Album (A-Z)', controller.sortOption),
                            _buildSortItem(SongSortOption.duration, 'Duration (Longest)', controller.sortOption),
                            _buildSortItem(SongSortOption.mostPlayed, 'Most Played', controller.sortOption),
                          ],
                        ),
                        // Import Action
                        IconButton(
                          icon: const Icon(Icons.drive_folder_upload_rounded, color: AppColors.silver),
                          tooltip: 'Import Music',
                          onPressed: () {
                            showDialog(
                              context: context,
                              builder: (ctx) => const ImportMusicDialog(),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  // Search Bar Input if visible
                  if (_isSearching)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                      child: SizedBox(
                        height: 42,
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          style: const TextStyle(color: AppColors.primaryText, fontSize: 13.5),
                          decoration: InputDecoration(
                            hintText: 'Search songs, artists, albums, formats...',
                            hintStyle: const TextStyle(color: AppColors.mutedText, fontSize: 13),
                            prefixIcon: const Icon(Icons.search_rounded, size: 18, color: AppColors.darkSilver),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 16, color: AppColors.secondaryText),
                                    onPressed: () {
                                      _searchController.clear();
                                      controller.setSearchQuery('');
                                      setState(() {});
                                    },
                                  )
                                : null,
                            filled: true,
                            fillColor: AppColors.primarySurface,
                            contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppColors.subtleBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppColors.subtleBorder),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppColors.silver, width: 1.2),
                            ),
                          ),
                          onChanged: (val) {
                            setState(() {});
                            controller.setSearchQuery(val);
                          },
                        ),
                      ),
                    ),

                  // Tab Bar
                  TabBar(
                    controller: _tabController,
                    indicatorColor: AppColors.silver,
                    indicatorWeight: 2.2,
                    indicatorSize: TabBarIndicatorSize.label,
                    labelColor: AppColors.primaryText,
                    unselectedLabelColor: AppColors.mutedText,
                    labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    dividerColor: Colors.transparent,
                    tabs: const [
                      Tab(text: 'Songs'),
                      Tab(text: 'Albums'),
                      Tab(text: 'Artists'),
                      Tab(text: 'Folders'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            // Multi-Select Action Bar if active
            if (_isMultiSelect) _buildMultiSelectBar(context, controller, songs),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildSongsTab(context, controller, songs),
                  _buildAlbumsTab(context, controller, albums),
                  _buildArtistsTab(context, controller, artists),
                  _buildFoldersTab(context, controller, folders),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  PopupMenuItem<SongSortOption> _buildSortItem(
    SongSortOption opt,
    String label,
    SongSortOption current,
  ) {
    final isSelected = opt == current;
    return PopupMenuItem<SongSortOption>(
      value: opt,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isSelected ? AppColors.silver : AppColors.primaryText,
              fontSize: 13.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          if (isSelected) const Icon(Icons.check_rounded, color: AppColors.silver, size: 16),
        ],
      ),
    );
  }

  Widget _buildSongsTab(
    BuildContext context,
    MusicPlayerController controller,
    List<Song> songs,
  ) {
    if (songs.isEmpty) {
      return Center(
        child: PremiumEmptyState(
          icon: Icons.music_note_rounded,
          title: 'No Songs Found',
          message: controller.searchQuery.isNotEmpty
              ? 'No songs matched "${controller.searchQuery}".'
              : 'Your music library is currently empty. Import local files to listen.',
          buttonText: 'Import Audio Files',
          onButtonPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => const ImportMusicDialog(),
            );
          },
        ),
      );
    }

    final isAlphabetical = controller.sortOption == SongSortOption.title ||
        controller.sortOption == SongSortOption.artist ||
        controller.sortOption == SongSortOption.album;

    return FastAlphabetScroller<Song>(
      scrollController: _songsScrollController,
      items: songs,
      titleSelector: (s) => controller.sortOption == SongSortOption.artist ? s.artist : s.title,
      itemExtent: 68.0,
      enabled: isAlphabetical && !_isMultiSelect,
      child: ListView.builder(
        controller: _songsScrollController,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 6),
        itemCount: songs.length,
        itemBuilder: (context, idx) {
        final song = songs[idx];
        final isSelected = _selectedSongIds.contains(song.id);
        final isCur = controller.currentSong?.id == song.id && controller.isPlaying;

        if (_isMultiSelect) {
          return CheckboxListTile(
            value: isSelected,
            activeColor: AppColors.silver,
            checkColor: AppColors.primaryBackground,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            secondary: PremiumArtwork(
              artworkPath: song.artworkPath,
              artworkBytes: song.artworkBytes,
              size: 42,
              borderRadius: 6,
            ),
            title: Text(
              song.title,
              style: const TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              '${song.artist} • ${song.formattedDuration}',
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
              maxLines: 1,
            ),
            onChanged: (val) {
              setState(() {
                if (val == true) {
                  _selectedSongIds.add(song.id);
                } else {
                  _selectedSongIds.remove(song.id);
                }
              });
            },
          );
        }

        return PremiumSongTile(
          song: song,
          isPlaying: isCur,
          isFavorite: controller.isFavorite(song.id),
          onTap: () => controller.playSong(song, queueContext: songs),
          onFavoriteToggle: () => controller.toggleFavorite(song.id),
          onMoreOptions: () => SongActionsBottomSheet.show(context, song),
        );
      },
    ),
  );
  }

  Widget _buildAlbumsTab(
    BuildContext context,
    MusicPlayerController controller,
    Map<String, List<Song>> albumMap,
  ) {
    if (albumMap.isEmpty) {
      return const Center(
        child: PremiumEmptyState(
          icon: Icons.album_rounded,
          title: 'No Albums Found',
          message: 'Import music files with ID3/MP4 metadata tags to view albums.',
        ),
      );
    }

    final albumNames = albumMap.keys.toList();
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 0.82,
      ),
      itemCount: albumNames.length,
      itemBuilder: (context, idx) {
        final albumName = albumNames[idx];
        final aSongs = albumMap[albumName]!;
        final coverPath = aSongs.firstWhere((s) => s.hasArtwork, orElse: () => aSongs.first).artworkPath;

        return PremiumAlbumCard(
          title: albumName,
          artist: aSongs.first.artist,
          songCount: aSongs.length,
          artworkPath: coverPath,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AlbumDetailView(
                  albumName: albumName,
                  songs: aSongs,
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildArtistsTab(
    BuildContext context,
    MusicPlayerController controller,
    Map<String, List<Song>> artistMap,
  ) {
    if (artistMap.isEmpty) {
      return const Center(
        child: PremiumEmptyState(
          icon: Icons.person_rounded,
          title: 'No Artists Found',
          message: 'Import music files to automatically index artists.',
        ),
      );
    }

    final artistNames = artistMap.keys.toList();
    return FastAlphabetScroller<String>(
      scrollController: _artistsScrollController,
      items: artistNames,
      titleSelector: (name) => name,
      itemExtent: 64.0,
      child: ListView.builder(
        controller: _artistsScrollController,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        physics: const BouncingScrollPhysics(),
        itemCount: artistNames.length,
        itemBuilder: (context, idx) {
          final artistName = artistNames[idx];
          final aSongs = artistMap[artistName]!;
          final albumsCount = aSongs.map((s) => s.album).toSet().length;

          return ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            leading: ArtistAvatar(
              name: artistName,
              size: 48,
              artworkPath: aSongs.firstWhere((s) => s.hasArtwork, orElse: () => aSongs.first).artworkPath,
              artworkBytes: aSongs.firstWhere((s) => s.hasArtwork, orElse: () => aSongs.first).artworkBytes,
            ),
            title: Text(
              artistName,
              style: const TextStyle(color: AppColors.primaryText, fontSize: 14.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${AppStrings.albums(albumsCount)} • ${AppStrings.tracks(aSongs.length)}',
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.mutedText, size: 20),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ArtistDetailView(
                    artistName: artistName,
                    songs: aSongs,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFoldersTab(
    BuildContext context,
    MusicPlayerController controller,
    Map<String, List<Song>> folderMap,
  ) {
    if (folderMap.isEmpty) {
      return const Center(
        child: PremiumEmptyState(
          icon: Icons.folder_rounded,
          title: 'No Folders Indexed',
          message: 'Import music folders to browse your local audio hierarchy.',
        ),
      );
    }

    final folderPaths = folderMap.keys.toList();
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      physics: const BouncingScrollPhysics(),
      itemCount: folderPaths.length,
      itemBuilder: (context, idx) {
        final fPath = folderPaths[idx];
        final fSongs = folderMap[fPath]!;
        final folderName = fPath.split(Platform.pathSeparator).last;

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: AppColors.primarySurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.subtleBorder, width: 0.8),
          ),
          child: ListTile(
            leading: const Icon(Icons.folder_rounded, color: AppColors.silver, size: 28),
            title: Text(
              folderName,
              style: const TextStyle(color: AppColors.primaryText, fontSize: 14.5, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${fSongs.length} audio file${fSongs.length == 1 ? '' : 's'}\n$fPath',
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 11.5),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              icon: const Icon(Icons.play_circle_outline_rounded, color: AppColors.silver, size: 26),
              tooltip: 'Play Folder',
              onPressed: () => controller.playAll(fSongs),
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => FolderDetailsView(
                    folderPath: fPath,
                    songs: fSongs,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildMultiSelectBar(
    BuildContext context,
    MusicPlayerController controller,
    List<Song> songs,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.primarySurface,
        border: Border(bottom: BorderSide(color: AppColors.subtleBorder, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  '${_selectedSongIds.length} selected',
                  style: const TextStyle(
                    color: AppColors.silver,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                    minimumSize: const Size(40, 28),
                  ),
                  onPressed: () {
                    setState(() {
                      if (_selectedSongIds.length == songs.length) {
                        _selectedSongIds.clear();
                      } else {
                        _selectedSongIds.addAll(songs.map((s) => s.id));
                      }
                    });
                  },
                  child: Text(
                    _selectedSongIds.length == songs.length ? 'Deselect All' : 'Select All',
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                // Add to Queue
                IconButton(
                  icon: const Icon(Icons.queue_music_rounded, color: AppColors.primaryText, size: 20),
                  tooltip: 'Add to Queue',
                  onPressed: _selectedSongIds.isEmpty
                      ? null
                      : () {
                          final selectedSongs = controller.allSongs
                              .where((s) => _selectedSongIds.contains(s.id))
                              .toList();
                          controller.addSongsToQueue(selectedSongs);
                          setState(() {
                            _isMultiSelect = false;
                            _selectedSongIds.clear();
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Added ${AppStrings.songs(selectedSongs.length)} to queue.')),
                          );
                        },
                ),
                // Remove from Library
                IconButton(
                  icon: const Icon(Icons.bookmark_remove_outlined, color: AppColors.secondaryText, size: 20),
                  tooltip: 'Remove from Library',
                  onPressed: _selectedSongIds.isEmpty ? null : () => _confirmBulkRemove(context, controller),
                ),
                // Delete physical files
                IconButton(
                  icon: const Icon(Icons.delete_forever_rounded, color: AppColors.error, size: 20),
                  tooltip: 'Delete Audio Files',
                  onPressed: _selectedSongIds.isEmpty ? null : () => _confirmBulkDelete(context, controller),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmBulkRemove(BuildContext context, MusicPlayerController controller) {
    final count = _selectedSongIds.length;
    bool excludeFromRescan = true;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: AppColors.elevatedSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
                side: const BorderSide(color: AppColors.subtleBorder, width: 1),
              ),
              title: Text(
                'Remove $count Tracks?',
                style: const TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w700),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This removes $count tracks from SONIQO. All original audio files will remain safe on your device.',
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 13.5, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: excludeFromRescan,
                    activeColor: AppColors.silver,
                    checkColor: AppColors.primaryBackground,
                    title: const Text(
                      'Do not re-import during future scans',
                      style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5),
                    ),
                    onChanged: (val) {
                      setState(() => excludeFromRescan = val ?? true);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primarySurface,
                    foregroundColor: AppColors.primaryText,
                    side: const BorderSide(color: AppColors.subtleBorder),
                  ),
                  onPressed: () {
                    final ids = _selectedSongIds.toList();
                    controller.removeSongsFromLibraryBatch(ids, excludeFromFutureScans: excludeFromRescan);
                    Navigator.of(ctx).pop();
                    setState(() {
                      _isMultiSelect = false;
                      _selectedSongIds.clear();
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Removed ${AppStrings.tracks(ids.length)} from library.')),
                    );
                  },
                  child: const Text('Remove from Library'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmBulkDelete(BuildContext context, MusicPlayerController controller) {
    final count = _selectedSongIds.length;
    final selectedSongs = controller.allSongs
        .where((s) => _selectedSongIds.contains(s.id))
        .toList();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.elevatedSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
            side: const BorderSide(color: AppColors.error, width: 1.2),
          ),
          title: Row(
            children: [
              const Icon(Icons.warning_rounded, color: AppColors.error, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Delete $count Audio Files?',
                  style: const TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: Text(
            'This permanently deletes $count original audio file(s) from device storage. This action cannot be undone.',
            style: const TextStyle(color: AppColors.secondaryText, fontSize: 13.5, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: AppColors.onAccent,
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                final res = await controller.deleteAudioFilesBatch(selectedSongs);
                setState(() {
                  _isMultiSelect = false;
                  _selectedSongIds.clear();
                });
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Deleted ${res['deleted']} files.${res['failed']! > 0 ? ' ${res['failed']} failed.' : ''}'),
                    ),
                  );
                }
              },
              child: const Text('Permanently Delete'),
            ),
          ],
        );
      },
    );
  }
}
