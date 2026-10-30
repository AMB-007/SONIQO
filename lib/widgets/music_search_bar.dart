import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'music_player_scope.dart';

/// Reusable search input with monochrome styling and automatic filter clearing.
class MusicSearchBar extends StatefulWidget {
  final double? width;

  const MusicSearchBar({super.key, this.width});

  @override
  State<MusicSearchBar> createState() => _MusicSearchBarState();
}

class _MusicSearchBarState extends State<MusicSearchBar> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentQuery = MusicPlayerScope.of(context).searchQuery;
    if (_controller.text != currentQuery) {
      _controller.text = currentQuery;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fillColor = isDark ? AppColors.grey1A : AppColors.pureWhite;
    final borderColor = isDark ? AppColors.grey33 : AppColors.greyD9;
    final focusedBorderColor = isDark
        ? AppColors.pureWhite
        : AppColors.pureBlack;
    final textColor = isDark ? AppColors.pureWhite : AppColors.pureBlack;
    final iconColor = isDark ? AppColors.grey88 : AppColors.grey66;

    final field = SizedBox(
      height: 40,
      width: widget.width,
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        style: TextStyle(
          color: textColor,
          fontSize: 14,
          fontWeight: FontWeight.normal,
        ),
        textAlignVertical: TextAlignVertical.center,
        onChanged: (val) {
          controller.setSearchQuery(val);
          setState(() {});
        },
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: fillColor,
          hintText: 'Search songs, artists, albums...',
          hintStyle: const TextStyle(
            color: AppColors.grey88,
            fontSize: 13,
            fontWeight: FontWeight.normal,
          ),
          prefixIcon: Icon(Icons.search_rounded, size: 18, color: iconColor),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 16),
                  color: iconColor,
                  tooltip: 'Clear search',
                  onPressed: () {
                    _controller.clear();
                    controller.clearSearch();
                    setState(() {});
                  },
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: borderColor, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: borderColor, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: focusedBorderColor, width: 1.5),
          ),
        ),
      ),
    );

    return field;
  }
}
