import 'package:flutter/material.dart';
import '../models/smart_playlist.dart';
import '../models/song.dart';
import '../theme/app_theme.dart';
import 'music_player_scope.dart';

/// Modal dialog allowing bulk language classification and verification
/// for one or multiple selected songs, with instant persistence to MySQL.
class BulkEditLanguageDialog extends StatefulWidget {
  final List<Song> songs;

  const BulkEditLanguageDialog({super.key, required this.songs});

  @override
  State<BulkEditLanguageDialog> createState() => _BulkEditLanguageDialogState();
}

class _BulkEditLanguageDialogState extends State<BulkEditLanguageDialog> {
  late String _selectedLanguage;
  late TextEditingController _customLanguageController;
  late TextEditingController _secondaryLangController;
  bool _isCustom = false;
  bool _markVerified = true;
  bool _isSaving = false;

  static const List<String> _presetLanguages = [
    MusicLanguages.malayalam,
    MusicLanguages.tamil,
    MusicLanguages.hindi,
    MusicLanguages.english,
    MusicLanguages.unknown,
  ];

  @override
  void initState() {
    super.initState();
    // Default to the first song's language if available, or Malayalam
    if (widget.songs.isNotEmpty) {
      final firstLang = MusicLanguages.normalize(widget.songs.first.language);
      if (_presetLanguages.contains(firstLang)) {
        _selectedLanguage = firstLang;
      } else {
        _selectedLanguage = _presetLanguages.first;
      }
    } else {
      _selectedLanguage = MusicLanguages.malayalam;
    }

    _customLanguageController = TextEditingController();
    _secondaryLangController = TextEditingController();
  }

  @override
  void dispose() {
    _customLanguageController.dispose();
    _secondaryLangController.dispose();
    super.dispose();
  }

  Future<void> _handleApply() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    final targetLanguage = _isCustom
        ? _customLanguageController.text.trim().toLowerCase()
        : _selectedLanguage;

    if (targetLanguage.isEmpty) {
      setState(() => _isSaving = false);
      return;
    }

    final normalized = MusicLanguages.normalize(targetLanguage);
    final secondary = _secondaryLangController.text.trim().isEmpty
        ? null
        : _secondaryLangController.text.trim();

    final controller = MusicPlayerScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);

    try {
      final songIds = widget.songs.map((s) => s.id).toList();
      final count = await controller.bulkUpdateLanguage(
        songIds,
        normalized,
        verified: _markVerified,
        secondaryLanguages: secondary,
      );

      if (!mounted) return;
      nav.pop(true);

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Assigned "$normalized" to $count track(s)${_markVerified ? ' (marked verified)' : ''}.',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Failed to update language: $e'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final secondaryTextColor = isDark ? AppColors.grey88 : AppColors.grey66;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final dialogBg = isDark ? AppColors.grey1A : AppColors.pureWhite;
    final cardBg = isDark ? AppColors.grey24 : AppColors.greyF5;

    return Dialog(
      backgroundColor: dialogBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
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
                      Icon(Icons.translate_rounded, size: 22, color: primaryTextColor),
                      const SizedBox(width: 10),
                      Text(
                        'Set Music Language',
                        style: TextStyle(
                          color: primaryTextColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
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
              const SizedBox(height: 6),
              Text(
                'Applying to ${widget.songs.length} selected track(s). Persists to MySQL database.',
                style: TextStyle(color: secondaryTextColor, fontSize: 13),
              ),
              const SizedBox(height: 20),

              // Track preview summary
              if (widget.songs.length <= 4) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Column(
                    children: widget.songs.map((s) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${s.title} — ${s.artist}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: primaryTextColor, fontSize: 12),
                              ),
                            ),
                            Text(
                              s.displayLanguage,
                              style: TextStyle(color: secondaryTextColor, fontSize: 11),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Language selector options
              Text(
                'PRIMARY LANGUAGE',
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 8),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._presetLanguages.map((lang) {
                    final isSelected = !_isCustom && _selectedLanguage == lang;
                    return ChoiceChip(
                      label: Text(
                        MusicLanguages.displayName(lang),
                        style: TextStyle(
                          color: isSelected
                              ? (isDark ? AppColors.pureBlack : AppColors.pureWhite)
                              : primaryTextColor,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                      backgroundColor: cardBg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                        side: BorderSide(
                          color: isSelected
                              ? (isDark ? AppColors.pureWhite : AppColors.pureBlack)
                              : borderColor,
                        ),
                      ),
                      onSelected: (val) {
                        if (val) {
                          setState(() {
                            _selectedLanguage = lang;
                            _isCustom = false;
                          });
                        }
                      },
                    );
                  }),
                  ChoiceChip(
                    label: Text(
                      'Custom...',
                      style: TextStyle(
                        color: _isCustom
                            ? (isDark ? AppColors.pureBlack : AppColors.pureWhite)
                            : primaryTextColor,
                        fontWeight: _isCustom ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                    selected: _isCustom,
                    selectedColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                    backgroundColor: cardBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                      side: BorderSide(
                        color: _isCustom
                            ? (isDark ? AppColors.pureWhite : AppColors.pureBlack)
                            : borderColor,
                      ),
                    ),
                    onSelected: (val) {
                      if (val) {
                        setState(() => _isCustom = true);
                      }
                    },
                  ),
                ],
              ),

              if (_isCustom) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _customLanguageController,
                  autofocus: true,
                  style: TextStyle(color: primaryTextColor, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: 'Enter language name (e.g. Telugu, Kannada, French)',
                    hintStyle: TextStyle(color: secondaryTextColor, fontSize: 13),
                    isDense: true,
                    filled: true,
                    fillColor: cardBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(color: borderColor),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Secondary languages optional input
              Text(
                'SECONDARY LANGUAGES (OPTIONAL)',
                style: TextStyle(
                  color: secondaryTextColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _secondaryLangController,
                style: TextStyle(color: primaryTextColor, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'e.g. English, Tamil (comma-separated)',
                  hintStyle: TextStyle(color: secondaryTextColor, fontSize: 13),
                  isDense: true,
                  filled: true,
                  fillColor: cardBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: borderColor),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Verified Checkbox
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => setState(() => _markVerified = !_markVerified),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          value: _markVerified,
                          activeColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                          checkColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                          onChanged: (val) => setState(() => _markVerified = val ?? false),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Mark as User Verified',
                              style: TextStyle(
                                color: primaryTextColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Protects classification from being overwritten during future rescans.',
                              style: TextStyle(color: secondaryTextColor, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Action Buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primaryTextColor,
                      side: BorderSide(color: borderColor),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _isSaving ? null : _handleApply,
                    icon: _isSaving
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 16),
                    label: Text(
                      _isSaving
                          ? 'Applying...'
                          : 'Apply to ${widget.songs.length} Track${widget.songs.length == 1 ? '' : 's'}',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: isDark ? AppColors.pureWhite : AppColors.pureBlack,
                      foregroundColor: isDark ? AppColors.pureBlack : AppColors.pureWhite,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
