import 'package:flutter/material.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import '../theme/theme_manager.dart';
import '../theme/theme_pack.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/tilt_sheen_layer.dart';
import 'song_tag_editor_view.dart';

/// Editorial Liner-Note Album experience displaying gatefold sleeve art,
/// format fidelity badges, Side A / Side B track partitions, and archival liner notes.
class AlbumDetailView extends StatefulWidget {
  final String albumName;
  final List<Song> songs;

  const AlbumDetailView({
    super.key,
    required this.albumName,
    required this.songs,
  });

  @override
  State<AlbumDetailView> createState() => _AlbumDetailViewState();
}

class _AlbumDetailViewState extends State<AlbumDetailView> {
  bool _showLinerNotes = true;

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final theme = context.soniqo;

    final sortedSongs = List<Song>.from(widget.songs);
    if (sortedSongs.any((s) => s.trackNumber > 0)) {
      sortedSongs.sort((a, b) => a.trackNumber.compareTo(b.trackNumber));
    }

    final firstSong = sortedSongs.isNotEmpty ? sortedSongs.first : null;
    final artistName = firstSong?.artist ?? 'Unknown Artist';
    final genre = (firstSong != null && firstSong.genres.isNotEmpty) ? firstSong.genres.first : 'Local Library';
    final year = firstSong?.addedAt?.year != null ? '${firstSong!.addedAt!.year}' : 'Archived';

    final totalDuration = sortedSongs.fold(
      Duration.zero,
      (acc, s) => acc + s.duration,
    );
    final durationStr = _formatDuration(totalDuration);
    final repArt = sortedSongs.firstWhere((s) => s.hasArtwork, orElse: () => sortedSongs.first).artworkPath;
    final repBytes = sortedSongs.firstWhere((s) => s.hasArtwork, orElse: () => sortedSongs.first).artworkBytes;
    final qualityBadge = _resolveFidelityBadge(firstSong);

    // Side A / Side B splitting for authentic vinyl feel
    final hasSides = sortedSongs.length >= 4;
    final midPoint = (sortedSongs.length + 1) ~/ 2;
    final sideASongs = hasSides ? sortedSongs.sublist(0, midPoint) : sortedSongs;
    final sideBSongs = hasSides ? sortedSongs.sublist(midPoint) : <Song>[];

    return Scaffold(
      backgroundColor: theme.background,
      appBar: PremiumAppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: theme.textPrimary),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: widget.albumName,
        subtitle: artistName,
        actions: [
          IconButton(
            icon: Icon(Icons.edit_note_rounded, color: theme.accent),
            tooltip: 'Batch Edit Album Tags',
            onPressed: sortedSongs.isNotEmpty
                ? () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SongTagEditorView(
                        song: sortedSongs.first,
                        batchSongs: sortedSongs,
                      ),
                    ),
                  )
                : null,
          ),
          IconButton(
            icon: Icon(Icons.shuffle_rounded, color: theme.accent),
            tooltip: 'Shuffle Album',
            onPressed: sortedSongs.isNotEmpty ? () => controller.shufflePlay(sortedSongs) : null,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          // 1. Gatefold Vinyl Header (Sleeve Jacket + Peeking Vinyl Record)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Gatefold Sleeve Jacket Stack
                SizedBox(
                  width: 140,
                  height: 140,
                  child: Stack(
                    alignment: Alignment.centerLeft,
                    children: [
                      // Vinyl record peeking out to the right
                      Positioned(
                        right: 0,
                        child: Container(
                          width: 125,
                          height: 125,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.surfaceRaised,
                            border: Border.all(color: theme.accent.withValues(alpha: 0.35), width: 1.2),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.pureBlack.withValues(alpha: 0.4),
                                blurRadius: 10,
                                offset: const Offset(3, 3),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: theme.accent,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Front Jacket with Spine Highlight
                      TiltSheenLayer(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 125,
                          height: 125,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.pureBlack.withValues(alpha: 0.5),
                                blurRadius: 16,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: PremiumArtwork(
                            artworkPath: repArt,
                            artworkBytes: repBytes,
                            size: 125,
                            borderRadius: 12,
                            fallbackIcon: Icons.album_rounded,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),

                // Album Editorial Information
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.albumName,
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        artistName,
                        style: TextStyle(
                          color: theme.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),

                      // Fidelity Badges
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: theme.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: theme.accent.withValues(alpha: 0.3), width: 0.8),
                            ),
                            child: Text(
                              qualityBadge,
                              style: TextStyle(
                                color: theme.accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: theme.surfaceRaised,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: theme.border, width: 0.8),
                            ),
                            child: Text(
                              '${sortedSongs.length} tracks • $durationStr',
                              style: TextStyle(
                                color: theme.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Action Buttons: Play All & Shuffle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.play_arrow_rounded, size: 20),
                    label: const Text('Play Album'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.accent,
                      foregroundColor: theme.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                      elevation: 0,
                    ),
                    onPressed: () {
                      controller.setPlaybackSourceDescription('Playing from ${widget.albumName}');
                      controller.playAll(sortedSongs);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: Icon(Icons.shuffle_rounded, size: 18, color: theme.accent),
                    label: Text('Shuffle', style: TextStyle(color: theme.textPrimary, fontSize: 13, fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: theme.border, width: 1.0),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      controller.setPlaybackSourceDescription('Playing from ${widget.albumName}');
                      controller.shufflePlay(sortedSongs);
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 2. Archival Liner Notes (Expandable Card)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => setState(() => _showLinerNotes = !_showLinerNotes),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.surfaceRaised,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.border, width: 0.8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.notes_rounded, size: 16, color: theme.accent),
                        const SizedBox(width: 8),
                        Text(
                          'ARCHIVAL LINER NOTES',
                          style: TextStyle(
                            color: theme.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          _showLinerNotes ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                          color: theme.textSecondary,
                          size: 18,
                        ),
                      ],
                    ),
                    if (_showLinerNotes) ...[
                      const SizedBox(height: 10),
                      Divider(color: theme.border, height: 1),
                      const SizedBox(height: 10),
                      _buildLinerRow('Artist / Band', artistName, theme),
                      _buildLinerRow('Release Year', year, theme),
                      _buildLinerRow('Primary Genre', genre, theme),
                      _buildLinerRow('Collection Size', '${sortedSongs.length} local master files', theme),
                      if (firstSong?.filePath != null)
                        _buildLinerRow(
                          'Master Location',
                          firstSong!.filePath!.split(RegExp(r'[/\\]')).take(firstSong.filePath!.split(RegExp(r'[/\\]')).length - 1).join('/'),
                          theme,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),
          Divider(color: theme.border, height: 1),

          // 3. Track List: Side A & Side B
          if (hasSides) ...[
            _buildSideHeader('SIDE A • 33⅓ RPM', theme),
            ...sideASongs.asMap().entries.map((entry) {
              return _buildTrackTile(entry.value, entry.key + 1, controller, sortedSongs, theme);
            }),
            const SizedBox(height: 12),
            _buildSideHeader('SIDE B • 33⅓ RPM', theme),
            ...sideBSongs.asMap().entries.map((entry) {
              return _buildTrackTile(entry.value, midPoint + entry.key + 1, controller, sortedSongs, theme);
            }),
          ] else ...[
            _buildSideHeader('TRACKLISTING', theme),
            ...sortedSongs.asMap().entries.map((entry) {
              return _buildTrackTile(entry.value, entry.key + 1, controller, sortedSongs, theme);
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildLinerRow(String label, String value, SoniqoTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: theme.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideHeader(String title, SoniqoTheme theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.album_outlined, size: 14, color: theme.accent),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              color: theme.accent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackTile(
    Song song,
    int trackIndex,
    dynamic controller,
    List<Song> allSongs,
    SoniqoTheme theme,
  ) {
    final isPlaying = controller.currentSong?.id == song.id && controller.isPlaying;
    final isFav = controller.isFavorite(song.id);
    final trackNumStr = trackIndex.toString().padLeft(2, '0');

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: SizedBox(
        width: 32,
        child: Center(
          child: isPlaying
              ? Icon(Icons.equalizer_rounded, color: theme.accent, size: 18)
              : Text(
                  trackNumStr,
                  style: TextStyle(
                    color: theme.textDisabled,
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
      ),
      title: Text(
        song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: isPlaying ? theme.accent : theme.textPrimary,
          fontSize: 14,
          fontWeight: isPlaying ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: Text(
        song.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: theme.textSecondary,
          fontSize: 12,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatDuration(song.duration),
            style: TextStyle(
              color: theme.textDisabled,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? theme.accent : theme.textDisabled,
              size: 20,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            onPressed: () => controller.toggleFavorite(song.id),
          ),
        ],
      ),
      onTap: () => controller.playSong(
        song,
        queueContext: allSongs,
        sourceContext: 'Playing from ${widget.albumName}',
      ),
    );
  }

  static String _resolveFidelityBadge(Song? song) {
    if (song == null) return 'AUDIO';
    final fmt = song.fileFormat.toUpperCase();
    final path = song.filePath?.toUpperCase() ?? '';
    if (fmt.contains('FLAC') || path.endsWith('.FLAC')) {
      return 'FLAC HI-RES';
    }
    if (fmt.contains('WAV') || path.endsWith('.WAV')) {
      return 'WAV LOSSLESS';
    }
    if (fmt.contains('AAC') || path.endsWith('.M4A')) {
      return 'AAC STEREO';
    }
    return 'MP3 320 KBPS';
  }

  static String _formatDuration(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    if (m >= 60) {
      final h = m ~/ 60;
      final remM = m % 60;
      return '${h}h ${remM}m';
    }
    return '$m min ${s > 0 ? '$s sec' : ''}';
  }
}
