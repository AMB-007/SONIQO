import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/theme_manager.dart';

/// Reusable Fast Alphabetical Scroller widget.
/// Provides a draggable vertical A–Z strip on the right edge,
/// jumping directly to that section with a floating letter bubble next to the finger.
/// Non-Latin characters (including Malayalam and numerals) group cleanly under '#'.
class FastAlphabetScroller<T> extends StatefulWidget {
  final ScrollController scrollController;
  final List<T> items;
  final String Function(T item) titleSelector;
  final Widget child;
  final double itemExtent;
  final bool enabled;

  const FastAlphabetScroller({
    super.key,
    required this.scrollController,
    required this.items,
    required this.titleSelector,
    required this.child,
    this.itemExtent = 72.0,
    this.enabled = true,
  });

  @override
  State<FastAlphabetScroller<T>> createState() => _FastAlphabetScrollerState<T>();
}

class _FastAlphabetScrollerState<T> extends State<FastAlphabetScroller<T>> {
  static const List<String> _alphabet = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M',
    'N', 'O', 'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', 'X', 'Y', 'Z', '#'
  ];

  final Map<String, int> _letterIndices = {};
  final Set<String> _availableLetters = {};
  String? _selectedLetter;
  double _bubbleY = 0.0;
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    _recomputeIndices();
  }

  @override
  void didUpdateWidget(FastAlphabetScroller<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _recomputeIndices();
    }
  }

  void _recomputeIndices() {
    _letterIndices.clear();
    _availableLetters.clear();

    for (int i = 0; i < widget.items.length; i++) {
      final title = widget.titleSelector(widget.items[i]).trim();
      if (title.isEmpty) continue;

      final firstChar = title[0].toUpperCase();
      final key = (firstChar.codeUnitAt(0) >= 65 && firstChar.codeUnitAt(0) <= 90)
          ? firstChar
          : '#';

      if (!_letterIndices.containsKey(key)) {
        _letterIndices[key] = i;
        _availableLetters.add(key);
      }
    }
  }

  void _handleTouch(Offset localPos, double stripHeight) {
    if (stripHeight <= 0 || _alphabet.isEmpty) return;

    final itemHeight = stripHeight / _alphabet.length;
    final index = (localPos.dy / itemHeight).floor().clamp(0, _alphabet.length - 1);
    final letter = _alphabet[index];

    if (_selectedLetter != letter) {
      HapticFeedback.selectionClick();
      setState(() {
        _selectedLetter = letter;
        _bubbleY = (index * itemHeight) + (itemHeight / 2);
      });

      // Jump to the closest item index for this letter or nearest following
      int? targetIdx = _letterIndices[letter];
      if (targetIdx == null) {
        // Find next nearest available letter
        for (int i = index; i < _alphabet.length; i++) {
          final nextL = _alphabet[i];
          if (_letterIndices.containsKey(nextL)) {
            targetIdx = _letterIndices[nextL];
            break;
          }
        }
      }

      if (targetIdx != null && widget.scrollController.hasClients) {
        final targetOffset = targetIdx * widget.itemExtent;
        final maxScroll = widget.scrollController.position.maxScrollExtent;
        final clampedOffset = targetOffset.clamp(0.0, maxScroll);
        widget.scrollController.jumpTo(clampedOffset);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Only show if enabled and enough items exist
    if (!widget.enabled || widget.items.length < 10) {
      return widget.child;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final stripHeight = math.min(constraints.maxHeight - 80, 480.0);
        final topMargin = (constraints.maxHeight - stripHeight) / 2;

        return Stack(
          children: [
            widget.child,

            // Draggable Strip Container
            Positioned(
              right: 2,
              top: topMargin,
              height: stripHeight,
              width: 28,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: (details) {
                  setState(() => _isDragging = true);
                  _handleTouch(details.localPosition, stripHeight);
                },
                onVerticalDragUpdate: (details) {
                  _handleTouch(details.localPosition, stripHeight);
                },
                onVerticalDragEnd: (_) {
                  setState(() {
                    _isDragging = false;
                    _selectedLetter = null;
                  });
                },
                onVerticalDragCancel: () {
                  setState(() {
                    _isDragging = false;
                    _selectedLetter = null;
                  });
                },
                onTapDown: (details) {
                  setState(() => _isDragging = true);
                  _handleTouch(details.localPosition, stripHeight);
                },
                onTapUp: (_) {
                  setState(() {
                    _isDragging = false;
                    _selectedLetter = null;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: _isDragging
                        ? context.soniqo.background.withValues(alpha: 0.7)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: _alphabet.map((letter) {
                      final isPresent = _availableLetters.contains(letter);
                      final isSelected = _selectedLetter == letter;

                      return Expanded(
                        child: Center(
                          child: Text(
                            letter,
                            style: TextStyle(
                              color: isSelected
                                  ? context.soniqo.accent
                                  : isPresent
                                      ? context.soniqo.textSecondary
                                      : context.soniqo.textDisabled.withValues(alpha: 0.35),
                              fontSize: isSelected ? 11 : 9,
                              fontWeight: isSelected || isPresent
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),

            // Floating Letter Bubble
            if (_isDragging && _selectedLetter != null)
              Positioned(
                right: 38,
                top: (topMargin + _bubbleY - 26).clamp(8.0, constraints.maxHeight - 60),
                child: _buildThemedScrollerBubble(context, _selectedLetter!),
              ),
          ],
        );
      },
    );
  }

  Widget _buildThemedScrollerBubble(BuildContext context, String letter) {
    final theme = context.soniqo;
    final worldId = ThemeManager.instance.activeWorld.id;

    BoxDecoration decoration;
    TextStyle textStyle = TextStyle(
      color: theme.textPrimary,
      fontSize: 24,
      fontWeight: FontWeight.w800,
    );

    switch (worldId) {
      case 'matrix_hacker':
        decoration = BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: BorderRadius.circular(2),
          border: Border.all(color: theme.accent, width: 1.5),
        );
        textStyle = textStyle.copyWith(
          color: theme.accent,
          fontFamily: 'monospace',
          letterSpacing: 1.0,
        );
        break;

      case 'synthwave_80s':
        decoration = BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(12),
            bottomRight: Radius.circular(12),
          ),
          border: Border.all(color: theme.accent, width: 2.0),
          boxShadow: [
            BoxShadow(
              color: theme.accent.withAlpha(90),
              blurRadius: 10,
            ),
          ],
        );
        textStyle = textStyle.copyWith(color: theme.accent);
        break;

      case 'vintage_lofi':
        decoration = BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: theme.accent.withAlpha(160), width: 1.2),
        );
        textStyle = textStyle.copyWith(fontFamily: 'monospace');
        break;

      case 'obsidian_gold':
        decoration = BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.accent, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: theme.accent.withAlpha(60),
              blurRadius: 8,
            ),
          ],
        );
        break;

      case 'sweetheart_romance':
        decoration = BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.accent, width: 1.8),
        );
        textStyle = textStyle.copyWith(color: theme.accent);
        break;

      case 'bloodmoon_horror':
        decoration = BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(4),
          ),
          border: Border.all(color: theme.accent, width: 1.5),
        );
        textStyle = textStyle.copyWith(color: theme.accent);
        break;

      case 'nordic_frost':
        decoration = BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.accent, width: 1.4),
        );
        break;

      case 'deep_ocean':
        decoration = BoxDecoration(
          color: theme.surfaceRaised,
          shape: BoxShape.circle,
          border: Border.all(color: theme.accent, width: 1.8),
          boxShadow: [
            BoxShadow(
              color: theme.accent.withAlpha(80),
              blurRadius: 12,
            ),
          ],
        );
        textStyle = textStyle.copyWith(color: theme.accent);
        break;

      case 'midnight_jazz':
      case 'platinum_aurora':
      default:
        decoration = BoxDecoration(
          color: theme.surfaceRaised,
          shape: BoxShape.circle,
          border: Border.all(color: theme.accent, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: theme.background.withAlpha(100),
              blurRadius: 10,
              offset: const Offset(-2, 2),
            ),
          ],
        );
        break;
    }

    return Container(
      width: 52,
      height: 52,
      decoration: decoration,
      alignment: Alignment.center,
      child: Text(letter, style: textStyle),
    );
  }
}
