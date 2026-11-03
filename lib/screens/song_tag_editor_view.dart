import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/editable_audio_tags.dart';
import '../models/song.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';

/// Screen for viewing and editing song metadata and embedded album art.
/// Supports both single-track editing and multi-track batch editing.
class SongTagEditorView extends StatefulWidget {
  final Song song;
  final List<Song>? batchSongs;

  const SongTagEditorView({
    super.key,
    required this.song,
    this.batchSongs,
  });

  bool get isBatch => batchSongs != null && batchSongs!.length > 1;

  @override
  State<SongTagEditorView> createState() => _SongTagEditorViewState();
}

class _SongTagEditorViewState extends State<SongTagEditorView> {
  late final TextEditingController _titleController;
  late final TextEditingController _artistController;
  late final TextEditingController _albumArtistController;
  late final TextEditingController _albumController;
  late final TextEditingController _yearController;
  late final TextEditingController _genreController;
  late final TextEditingController _trackNumberController;
  late final TextEditingController _discNumberController;

  Uint8List? _newArtworkBytes;
  bool _removeArtwork = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.song.title);
    _artistController = TextEditingController(text: widget.song.artist);
    _albumArtistController = TextEditingController();
    _albumController = TextEditingController(text: widget.song.album);
    _yearController = TextEditingController();
    _genreController = TextEditingController(
      text: widget.song.genres.isNotEmpty ? widget.song.genres.first : '',
    );
    _trackNumberController = TextEditingController(
      text: widget.song.trackNumber.toString(),
    );
    _discNumberController = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _albumArtistController.dispose();
    _albumController.dispose();
    _yearController.dispose();
    _genreController.dispose();
    _trackNumberController.dispose();
    _discNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickArtwork() async {
    try {
      final pickedFiles = await FilePicker.pickFiles(
        type: FileType.image,
      );

      if (pickedFiles.isNotEmpty) {
        final file = pickedFiles.first;
        if (file.path != null) {
          final bytes = await File(file.path!).readAsBytes();
          if (bytes.isNotEmpty) {
            setState(() {
              _newArtworkBytes = bytes;
              _removeArtwork = false;
            });
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: $e'),
            backgroundColor: ThemeManager.instance.activeWorld.accentDeep,
          ),
        );
      }
    }
  }

  Future<void> _saveTags() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final controller = MusicPlayerScope.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    try {
      if (widget.isBatch) {
        await controller.batchEditSongs(
          songs: widget.batchSongs!,
          newArtist: _artistController.text.trim(),
          newAlbum: _albumController.text.trim(),
          newGenre: _genreController.text.trim(),
          newYear: _yearController.text.trim(),
          newArtworkBytes: _newArtworkBytes,
        );
        if (mounted) {
          scaffoldMessenger.showSnackBar(
            SnackBar(
              content: Text('Updated ${widget.batchSongs!.length} tracks successfully'),
              backgroundColor: ThemeManager.instance.activeWorld.surfaceRaised,
            ),
          );
          nav.pop(true);
        }
      } else {
        final tags = EditableAudioTags(
          title: _titleController.text.trim(),
          artist: _artistController.text.trim(),
          album: _albumController.text.trim(),
          albumArtist: _albumArtistController.text.trim(),
          year: _yearController.text.trim(),
          genre: _genreController.text.trim(),
          trackNumber: int.tryParse(_trackNumberController.text) ?? widget.song.trackNumber,
          discNumber: int.tryParse(_discNumberController.text) ?? 1,
          newArtworkBytes: _newArtworkBytes,
          removeArtwork: _removeArtwork,
        );

        final result = await controller.editSongTags(widget.song, tags);
        if (mounted) {
          if (result.success) {
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(
                  result.modifiedPhysicalFile
                      ? 'Saved tags & audio file successfully'
                      : 'Saved metadata to SONIQO library',
                ),
                backgroundColor: ThemeManager.instance.activeWorld.surfaceRaised,
              ),
            );
            nav.pop(true);
          } else {
            scaffoldMessenger.showSnackBar(
              SnackBar(
                content: Text(result.errorMessage ?? 'Could not save tags'),
                backgroundColor: ThemeManager.instance.activeWorld.accentDeep,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text('Save error: $e'),
            backgroundColor: ThemeManager.instance.activeWorld.accentDeep,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final world = ThemeManager.instance.activeWorld;
    final path = widget.song.filePath ?? '';
    final ext = path.isNotEmpty ? path.split('.').last.toUpperCase() : 'AUDIO';

    return Scaffold(
      backgroundColor: world.background,
      appBar: AppBar(
        backgroundColor: world.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close_rounded, color: world.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.isBatch ? 'Batch Tag Editor' : 'Audio Tag & Artwork Editor',
          style: TextStyle(
            color: world.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: _isSaving
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation<Color>(world.accent),
                    ),
                  )
                : TextButton(
                    onPressed: _saveTags,
                    style: TextButton.styleFrom(
                      backgroundColor: world.accent,
                      foregroundColor: world.onAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                    ),
                    child: Text(
                      'Save',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: world.onAccent,
                      ),
                    ),
                  ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Artwork Selector
            Center(
              child: Stack(
                alignment: Alignment.bottomRight,
                children: [
                  GestureDetector(
                    onTap: _pickArtwork,
                    child: Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        color: world.surfaceRaised,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: world.border,
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: world.background.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: _removeArtwork
                            ? Center(
                                child: Icon(
                                  Icons.music_note_rounded,
                                  size: 48,
                                  color: world.textSecondary,
                                ),
                              )
                            : _newArtworkBytes != null
                                ? Image.memory(
                                    _newArtworkBytes!,
                                    fit: BoxFit.cover,
                                  )
                                : PremiumArtwork(
                                    artworkPath: widget.song.artworkPath,
                                    artworkBytes: widget.song.artworkBytes,
                                    size: 140,
                                    borderRadius: 15,
                                  ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: _pickArtwork,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: world.accent,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: world.background.withValues(alpha: 0.4),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.camera_alt_rounded,
                          size: 18,
                          color: world.onAccent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: _pickArtwork,
                  icon: Icon(Icons.image_outlined, size: 16, color: world.accent),
                  label: Text('Change Cover', style: TextStyle(color: world.accent, fontSize: 13)),
                ),
                if (widget.song.artworkPath != null || _newArtworkBytes != null) ...[
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _removeArtwork = true;
                        _newArtworkBytes = null;
                      });
                    },
                    icon: Icon(Icons.delete_outline, size: 16, color: world.accentDeep),
                    label: Text('Remove Cover', style: TextStyle(color: world.accentDeep, fontSize: 13)),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),

            if (widget.isBatch) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: world.surfaceRaised,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: world.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.layers_rounded, color: world.accent, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Batch editing ${widget.batchSongs!.length} tracks. Values left unchanged will remain preserved.',
                        style: TextStyle(color: world.textSecondary, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Text Form Fields
            if (!widget.isBatch) ...[
              _buildField(
                controller: _titleController,
                label: 'Title',
                icon: Icons.title_rounded,
                world: world,
              ),
              const SizedBox(height: 16),
            ],
            _buildField(
              controller: _artistController,
              label: 'Artist',
              icon: Icons.person_rounded,
              world: world,
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _albumArtistController,
              label: 'Album Artist',
              icon: Icons.people_outline_rounded,
              world: world,
            ),
            const SizedBox(height: 16),
            _buildField(
              controller: _albumController,
              label: 'Album',
              icon: Icons.album_rounded,
              world: world,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildField(
                    controller: _yearController,
                    label: 'Year',
                    icon: Icons.calendar_today_rounded,
                    keyboardType: TextInputType.number,
                    world: world,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildField(
                    controller: _genreController,
                    label: 'Genre',
                    icon: Icons.category_rounded,
                    world: world,
                  ),
                ),
              ],
            ),
            if (!widget.isBatch) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildField(
                      controller: _trackNumberController,
                      label: 'Track #',
                      icon: Icons.format_list_numbered_rounded,
                      keyboardType: TextInputType.number,
                      world: world,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildField(
                      controller: _discNumberController,
                      label: 'Disc #',
                      icon: Icons.disc_full_rounded,
                      keyboardType: TextInputType.number,
                      world: world,
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 28),

            // File Info Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: world.surfaceRaised,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: world.border, width: 0.8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: world.accent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: world.accent.withValues(alpha: 0.4)),
                        ),
                        child: Text(
                          ext,
                          style: TextStyle(
                            color: world.accent,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'File Details',
                        style: TextStyle(
                          color: world.textPrimary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    path,
                    style: TextStyle(
                      color: world.textSecondary,
                      fontSize: 11.5,
                      fontFamily: 'monospace',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Safe copy-verify-write pipeline active. Physical file tags and SONIQO database records update synchronously.',
                    style: TextStyle(
                      color: world.textSecondary.withValues(alpha: 0.8),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required ThemedWorld world,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: world.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(
            color: world.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
          cursorColor: world.accent,
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: world.surfaceRaised,
            prefixIcon: Icon(icon, size: 18, color: world.textSecondary),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: world.border, width: 0.8),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: world.accent, width: 1.4),
            ),
          ),
        ),
      ],
    );
  }
}

