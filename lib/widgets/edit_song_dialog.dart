import 'package:flutter/material.dart';
import '../models/smart_playlist.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import 'monochrome_artwork.dart';
import 'music_player_scope.dart';

/// Modal dialog allowing users to view and update track metadata,
/// including language classification, verification status, and mood tags.
class EditSongDialog extends StatefulWidget {
  final Song song;

  const EditSongDialog({super.key, required this.song});

  @override
  State<EditSongDialog> createState() => _EditSongDialogState();
}

class _EditSongDialogState extends State<EditSongDialog> {
  late TextEditingController _titleController;
  late TextEditingController _artistController;
  late TextEditingController _albumController;
  late TextEditingController _secondaryLangController;
  late String _selectedLanguage;
  late bool _languageVerified;
  late Set<String> _selectedMoods;
  late List<String> _genres;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.song.title);
    _artistController = TextEditingController(text: widget.song.artist);
    _albumController = TextEditingController(text: widget.song.album);
    _secondaryLangController = TextEditingController(text: widget.song.secondaryLanguages ?? '');
    _selectedLanguage = MusicLanguages.normalize(widget.song.language);
    _languageVerified = widget.song.languageVerified;
    _selectedMoods = Set<String>.from(widget.song.moods);
    _genres = List<String>.from(widget.song.genres);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _artistController.dispose();
    _albumController.dispose();
    _secondaryLangController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final controller = MusicPlayerScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    await controller.updateSongMetadata(
      widget.song.id,
      title: _titleController.text.trim(),
      artist: _artistController.text.trim(),
      album: _albumController.text.trim(),
      language: _selectedLanguage,
      languageVerified: _languageVerified,
      secondaryLanguages: _secondaryLangController.text.trim().isEmpty
          ? null
          : _secondaryLangController.text.trim(),
      moods: _selectedMoods.toList(),
      genres: _genres,
    );

    if (!mounted) return;
    nav.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Updated "${_titleController.text.trim()}" metadata.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.grey1A : AppColors.pureWhite;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;

    return Dialog(
      backgroundColor: bgColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: borderColor, width: 1),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      MonochromeArtwork(
                        size: 44,
                        borderRadius: 6,
                        artworkBytes: widget.song.artworkBytes,
                        artworkPath: widget.song.artworkPath,
                        icon: Icons.edit_note_rounded,
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Edit Track Metadata',
                            style: TextStyle(
                              color: primaryTextColor,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            widget.song.languageVerified
                                ? 'User-verified language classification'
                                : 'Source: ${widget.song.language != null && widget.song.language != "Unknown / Other" ? "Embedded tags" : "Unclassified"}',
                            style: TextStyle(color: secondaryTextColor, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    tooltip: 'Close',
                    color: secondaryTextColor,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Divider(color: borderColor, height: 1),
              const SizedBox(height: 12),

              // Form fields in scrollable view
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      _buildTextField('Track Title', _titleController, primaryTextColor, secondaryTextColor, borderColor, isDark),
                      const SizedBox(height: 12),
                      // Artist & Album side-by-side
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField('Artist', _artistController, primaryTextColor, secondaryTextColor, borderColor, isDark),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildTextField('Album', _albumController, primaryTextColor, secondaryTextColor, borderColor, isDark),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Language Classification Section
                      Text(
                        'LANGUAGE CLASSIFICATION',
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: MusicLanguages.all.map((lang) {
                          final isSelected = _selectedLanguage == lang;
                          return ChoiceChip(
                            label: Text(lang),
                            selected: isSelected,
                            selectedColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                            backgroundColor: isDark ? AppColors.grey24 : AppColors.greyF5,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? (isDark ? AppColors.pureBlack : AppColors.pureWhite)
                                  : primaryTextColor,
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                              side: BorderSide(color: isSelected ? Colors.transparent : borderColor),
                            ),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() {
                                  _selectedLanguage = lang;
                                  _languageVerified = true;
                                });
                              }
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      // Language verified checkbox
                      InkWell(
                        onTap: () {
                          setState(() {
                            _languageVerified = !_languageVerified;
                          });
                        },
                        child: Row(
                          children: [
                            Checkbox(
                              value: _languageVerified,
                              activeColor: primaryTextColor,
                              checkColor: bgColor,
                              onChanged: (val) {
                                setState(() {
                                  _languageVerified = val ?? false;
                                });
                              },
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Mark language as verified by user (takes priority over fallbacks)',
                                style: TextStyle(color: secondaryTextColor, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(
                        'Secondary Languages (Optional)',
                        _secondaryLangController,
                        primaryTextColor,
                        secondaryTextColor,
                        borderColor,
                        isDark,
                      ),
                      const SizedBox(height: 16),

                      // Mood Assignment Section
                      Text(
                        'MOOD ASSIGNMENT (MULTI-SELECT)',
                        style: TextStyle(
                          color: secondaryTextColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: MusicMoods.all.where((m) => m != 'Unclassified').map((mood) {
                          final isSelected = _selectedMoods.contains(mood);
                          return FilterChip(
                            label: Text(mood),
                            selected: isSelected,
                            selectedColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                            backgroundColor: isDark ? AppColors.grey24 : AppColors.greyF5,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? (isDark ? AppColors.pureBlack : AppColors.pureWhite)
                                  : primaryTextColor,
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                              side: BorderSide(color: isSelected ? Colors.transparent : borderColor),
                            ),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  _selectedMoods.add(mood);
                                } else {
                                  _selectedMoods.remove(mood);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),
              Divider(color: borderColor, height: 1),
              const SizedBox(height: 16),

              // Actions
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text('Cancel', style: TextStyle(color: secondaryTextColor)),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                      foregroundColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Save Changes'),
                    onPressed: _handleSave,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    Color primaryColor,
    Color secondaryColor,
    Color borderColor,
    bool isDark,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: secondaryColor,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          style: TextStyle(color: primaryColor, fontSize: 13),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: isDark ? AppColors.grey24 : AppColors.greyF5,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide(color: primaryColor),
            ),
          ),
        ),
      ],
    );
  }
}
