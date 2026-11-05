import 'package:flutter/material.dart';
import '../models/song.dart';
import '../screens/song_tag_editor_view.dart';
import '../theme/app_theme.dart';
import 'bulk_edit_language_dialog.dart';
import 'monochrome_artwork.dart';
import 'music_player_scope.dart';

/// Responsive song tile displaying either a compact mobile row or a structured desktop table row,
/// complete with language badges, mood indicators, and metadata editing options.
class SongTile extends StatelessWidget {
  final Song song;
  final int index;
  final bool isDesktop;
  final bool isSelectable;
  final bool isChecked;
  final ValueChanged<bool?>? onCheckChanged;

  const SongTile({
    super.key,
    required this.song,
    required this.index,
    this.isDesktop = false,
    this.isSelectable = false,
    this.isChecked = false,
    this.onCheckChanged,
  });

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isSelected = controller.currentSong?.id == song.id;
    final isFav = controller.isFavorite(song.id);

    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;

    final rowBg = isSelected
        ? (isDark ? AppColors.grey24 : AppColors.greyF5)
        : Colors.transparent;

    if (isDesktop) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () {
            if (isSelectable) {
              onCheckChanged?.call(!isChecked);
            } else {
              controller.selectSong(song);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isChecked
                  ? (isDark ? AppColors.grey33 : AppColors.greyD9)
                  : rowBg,
              borderRadius: BorderRadius.circular(6),
              border: isSelected ? Border.all(color: borderColor, width: 1) : null,
            ),
            child: Row(
              children: [
                // Track Number / Playing indicator / Selection checkbox
                SizedBox(
                  width: 28,
                  child: isSelectable
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: Checkbox(
                            value: isChecked,
                            activeColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                            checkColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                            onChanged: onCheckChanged,
                          ),
                        )
                      : isSelected && controller.isPlaying
                          ? Icon(
                              Icons.graphic_eq_rounded,
                              size: 16,
                              color: primaryTextColor,
                            )
                          : Text(
                              '${index + 1}',
                              style: TextStyle(
                                color: secondaryTextColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                ),
                const SizedBox(width: 8),
                // Title & Track info
                Expanded(
                  flex: 4,
                  child: Row(
                    children: [
                      MonochromeArtwork(
                        size: 32,
                        borderRadius: 4,
                        song: song,
                        artworkBytes: song.artworkBytes,
                        artworkPath: song.artworkPath,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: primaryTextColor,
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Language Badge
                      _LanguageBadge(language: song.displayLanguage, isDark: isDark),
                      const SizedBox(width: 4),
                      _FormatBadge(
                        format: song.fileFormat,
                        isDemo: song.isDemo,
                      ),
                    ],
                  ),
                ),
                // Artist
                Expanded(
                  flex: 3,
                  child: Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: secondaryTextColor, fontSize: 13),
                  ),
                ),
                // Album
                Expanded(
                  flex: 2,
                  child: Text(
                    song.album,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: secondaryTextColor, fontSize: 13),
                  ),
                ),
                // Genre Tags
                Expanded(
                  flex: 2,
                  child: song.genres.isNotEmpty
                      ? Text(
                          song.genres.join(', '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: secondaryTextColor, fontSize: 11),
                        )
                      : Text(
                          '-',
                          style: TextStyle(color: secondaryTextColor, fontSize: 11),
                        ),
                ),
                // Duration
                SizedBox(
                  width: 48,
                  child: Text(
                    song.formattedDuration,
                    style: TextStyle(color: secondaryTextColor, fontSize: 12),
                  ),
                ),
                // Favorite button
                IconButton(
                  icon: Icon(
                    isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 18,
                  ),
                  color: isFav ? primaryTextColor : secondaryTextColor,
                  tooltip: isFav ? 'Remove favorite' : 'Add to favorites',
                  onPressed: () => controller.toggleFavorite(song.id),
                ),
                // More actions menu
                _SongActionsMenu(song: song),
              ],
            ),
          ),
        ),
      );
    }

    // Mobile compact row
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (isSelectable) {
            onCheckChanged?.call(!isChecked);
          } else {
            controller.selectSong(song);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isChecked
                ? (isDark ? AppColors.grey33 : AppColors.greyD9)
                : rowBg,
            border: isSelected
                ? Border(left: BorderSide(color: primaryTextColor, width: 3))
                : null,
          ),
          child: Row(
            children: [
              if (isSelectable) ...[
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: isChecked,
                    activeColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                    checkColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                    onChanged: onCheckChanged,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              MonochromeArtwork(
                size: 40,
                borderRadius: 6,
                song: song,
                artworkBytes: song.artworkBytes,
                artworkPath: song.artworkPath,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: primaryTextColor,
                              fontSize: 14,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${song.artist} • ${song.displayLanguage}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: secondaryTextColor,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                song.formattedDuration,
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: 12,
                ),
              ),
              IconButton(
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  size: 18,
                ),
                color: isFav ? primaryTextColor : secondaryTextColor,
                onPressed: () => controller.toggleFavorite(song.id),
              ),
              _SongActionsMenu(song: song),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageBadge extends StatelessWidget {
  final String language;
  final bool isDark;

  const _LanguageBadge({required this.language, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
      decoration: BoxDecoration(
        color: isDark ? AppColors.grey24 : AppColors.greyD9,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        language,
        style: TextStyle(
          color: isDark ? AppColors.pureWhite : AppColors.pureBlack,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _FormatBadge extends StatelessWidget {
  final String format;
  final bool isDemo;

  const _FormatBadge({required this.format, required this.isDemo});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDemo ? 'DEMO' : format.toUpperCase();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
      decoration: BoxDecoration(
        color: isDemo
            ? (isDark ? AppColors.grey1A : AppColors.greyF5)
            : (isDark ? AppColors.grey33 : AppColors.greyD9),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isDark ? AppColors.grey88 : AppColors.grey66,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SongActionsMenu extends StatelessWidget {
  final Song song;

  const _SongActionsMenu({required this.song});

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final menuBg = isDark ? AppColors.grey1A : AppColors.pureWhite;

    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded, size: 18, color: secondaryTextColor),
      tooltip: 'Track options',
      color: menuBg,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isDark ? AppColors.grey33 : AppColors.greyD9,
          width: 1,
        ),
      ),
      onSelected: (val) {
        if (val == 'edit_tags') {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => SongTagEditorView(song: song),
            ),
          );
        } else if (val == 'set_language') {
          showDialog(
            context: context,
            builder: (ctx) => BulkEditLanguageDialog(songs: [song]),
          );
        } else if (val.startsWith('add_to_')) {
          final plId = val.substring('add_to_'.length);
          controller.addSongToPlaylist(plId, song);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Added "${song.title}" to playlist'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      itemBuilder: (ctx) {
        final playlists = controller.playlists;
        return [
          PopupMenuItem(
            value: 'set_language',
            child: Row(
              children: [
                Icon(Icons.translate_rounded, size: 16, color: primaryTextColor),
                const SizedBox(width: 10),
                Text('Set Language...', style: TextStyle(color: primaryTextColor, fontSize: 13)),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'edit_tags',
            child: Row(
              children: [
                Icon(Icons.edit_note_rounded, size: 16, color: primaryTextColor),
                const SizedBox(width: 10),
                Text('Edit Metadata & Tags', style: TextStyle(color: primaryTextColor, fontSize: 13)),
              ],
            ),
          ),
          const PopupMenuDivider(),
          PopupMenuItem(
            enabled: false,
            child: Text(
              'ADD TO PLAYLIST',
              style: TextStyle(
                color: secondaryTextColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.0,
              ),
            ),
          ),
          ...playlists.map(
            (pl) => PopupMenuItem(
              value: 'add_to_${pl.id}',
              child: Text(
                'Add to "${pl.name}"',
                style: TextStyle(color: primaryTextColor, fontSize: 13),
              ),
            ),
          ),
        ];
      },
    );
  }
}
