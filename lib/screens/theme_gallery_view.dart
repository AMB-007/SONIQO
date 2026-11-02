import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../theme/theme_manager.dart';
import '../theme/themed_worlds.dart';
import '../widgets/ambient_particle_layer.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/themed_disc_painter.dart';

/// Interactive gallery showcasing the 9 Themed Worlds.
/// Features live mini-UI preview cards, category filters, circular reveal apply,
/// and night mode / launcher icon settings.
class ThemeGalleryView extends StatefulWidget {
  const ThemeGalleryView({super.key});

  @override
  State<ThemeGalleryView> createState() => _ThemeGalleryViewState();
}

class _ThemeGalleryViewState extends State<ThemeGalleryView> with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _spinController;
  ThemedCategory _selectedCategory = ThemedCategory.all;
  int _currentPageIndex = 0;

  @override
  void initState() {
    super.initState();
    final initialWorld = ThemeManager.instance.currentWorld;
    final initialIdx = ThemedWorlds.all.indexWhere((w) => w.id == initialWorld.id);
    _currentPageIndex = initialIdx >= 0 ? initialIdx : 0;
    _pageController = PageController(initialPage: _currentPageIndex, viewportFraction: 0.82);

    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _spinController.dispose();
    ThemeManager.instance.cancelPreview();
    super.dispose();
  }

  List<ThemedWorld> get _filteredWorlds {
    if (_selectedCategory == ThemedCategory.all) {
      return ThemedWorlds.all;
    }
    return ThemedWorlds.all.where((w) => w.category == _selectedCategory).toList();
  }

  @override
  Widget build(BuildContext context) {
    final controller = MusicPlayerScope.of(context);
    final themeManager = ThemeManager.instance;
    final activeWorld = themeManager.activeWorld;
    final worlds = _filteredWorlds;

    return Scaffold(
      backgroundColor: activeWorld.background,
      appBar: AppBar(
        backgroundColor: activeWorld.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: activeWorld.textPrimary),
          onPressed: () {
            themeManager.cancelPreview();
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          'Themed Worlds',
          style: TextStyle(
            color: activeWorld.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              themeManager.autoNightSwitchEnabled ? Icons.nights_stay_rounded : Icons.bedtime_outlined,
              color: themeManager.autoNightSwitchEnabled ? activeWorld.accent : activeWorld.textSecondary,
            ),
            tooltip: 'Auto night switch (Midnight Jazz after 9 PM)',
            onPressed: () {
              final nextVal = !themeManager.autoNightSwitchEnabled;
              themeManager.setAutoNightSwitch(
                nextVal,
                onSavePref: (k, v) => controller.setSetting(k, v),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(nextVal
                      ? 'Auto night switch enabled (Midnight Jazz after 9 PM)'
                      : 'Auto night switch disabled'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background ambient particle layer
          Positioned.fill(
            child: AmbientParticleLayer(
              world: activeWorld,
              reduceEffects: controller.reduceMotion,
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Category Filter Chips
                SizedBox(
                  height: 48,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: ThemedCategory.values.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      final cat = ThemedCategory.values[idx];
                      final isSelected = _selectedCategory == cat;
                      return ChoiceChip(
                        label: Text(cat.label),
                        selected: isSelected,
                        selectedColor: activeWorld.accent,
                        backgroundColor: activeWorld.surfaceRaised,
                        labelStyle: TextStyle(
                          color: isSelected ? activeWorld.onAccent : activeWorld.textSecondary,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        ),
                        side: BorderSide(
                          color: isSelected ? activeWorld.accent : activeWorld.border,
                          width: 0.8,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() {
                              _selectedCategory = cat;
                              _currentPageIndex = 0;
                            });
                            if (_pageController.hasClients) {
                              _pageController.jumpToPage(0);
                            }
                          }
                        },
                      );
                    },
                  ),
                ),

                const SizedBox(height: 8),

                // Swipeable Carousel of Live Mini-UI Cards
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: worlds.length,
                    onPageChanged: (idx) {
                      setState(() => _currentPageIndex = idx);
                      HapticFeedback.selectionClick();
                    },
                    itemBuilder: (context, idx) {
                      final world = worlds[idx];
                      final isApplied = themeManager.currentWorld.id == world.id;
                      final isPreview = themeManager.previewWorld?.id == world.id;

                      return _buildThemeCard(
                        context: context,
                        controller: controller,
                        world: world,
                        isApplied: isApplied,
                        isPreview: isPreview,
                      );
                    },
                  ),
                ),

                // Indicator dots
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(worlds.length, (idx) {
                      final isCur = idx == _currentPageIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isCur ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isCur ? activeWorld.accent : activeWorld.border,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      );
                    }),
                  ),
                ),

                // Bottom Preview/Apply Action Bar
                if (themeManager.isPreviewing)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: activeWorld.surfaceRaised,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: activeWorld.accent, width: 1.2),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Previewing: ${activeWorld.displayName}',
                            style: TextStyle(
                              color: activeWorld.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            themeManager.cancelPreview();
                          },
                          child: Text('Cancel', style: TextStyle(color: activeWorld.textSecondary)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: activeWorld.accent,
                            foregroundColor: activeWorld.onAccent,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: () {
                            themeManager.applyWorld(
                              activeWorld,
                              onSavePref: (k, v) => controller.setSetting(k, v),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Applied "${activeWorld.displayName}" theme.'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          child: const Text('Apply', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  )
                else
                  const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeCard({
    required BuildContext context,
    required MusicPlayerController controller,
    required ThemedWorld world,
    required bool isApplied,
    required bool isPreview,
  }) {
    return GestureDetector(
      onTap: () {
        ThemeManager.instance.preview(world);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: world.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isApplied
                ? world.accent
                : isPreview
                    ? world.accent.withValues(alpha: 0.8)
                    : world.border,
            width: (isApplied || isPreview) ? 2.0 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            // Header with World Name & Status
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: world.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: world.accent.withValues(alpha: 0.3), width: 0.8),
                    ),
                    child: Text(
                      world.category.label.toUpperCase(),
                      style: TextStyle(
                        color: world.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (isApplied)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: world.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_rounded, color: world.onAccent, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            'ACTIVE',
                            style: TextStyle(
                              color: world.onAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Live Mini-UI Representation (Real UI tokens)
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: world.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: world.border, width: 0.8),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Mini Ambient Effect
                    Positioned.fill(
                      child: AmbientParticleLayer(
                        world: world,
                        reduceEffects: controller.reduceMotion,
                      ),
                    ),

                    // Spinning Vinyl Disc
                    AnimatedBuilder(
                      animation: _spinController,
                      builder: (context, _) {
                        return RepaintBoundary(
                          child: CustomPaint(
                            size: const Size(130, 130),
                            painter: ThemedDiscPainter(
                              world: world,
                              rotation: _spinController.value * 2 * 3.14159,
                            ),
                          ),
                        );
                      },
                    ),

                    // Mini Player Bar at bottom of live preview
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: world.surfaceRaised,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: world.border, width: 0.8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: world.accent,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.play_arrow_rounded, color: world.onAccent, size: 14),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    world.displayName,
                                    style: TextStyle(
                                      color: world.textPrimary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    world.moodPhrase,
                                    style: TextStyle(
                                      color: world.textSecondary,
                                      fontSize: 9,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Card Footer: Mood Phrase & Color Dots
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    world.displayName,
                    style: TextStyle(
                      color: world.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    world.moodPhrase,
                    style: TextStyle(
                      color: world.textSecondary,
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),

                  // 4 Color Palette Swatches & Apply Button
                  Row(
                    children: [
                      _buildColorDot(world.background, 'BG'),
                      _buildColorDot(world.surface, 'Surface'),
                      _buildColorDot(world.accent, 'Accent'),
                      _buildColorDot(world.textPrimary, 'Text'),
                      const Spacer(),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isApplied ? world.surfaceRaised : world.accent,
                          foregroundColor: isApplied ? world.textSecondary : world.onAccent,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: isApplied ? world.border : Colors.transparent,
                            ),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () {
                          ThemeManager.instance.applyWorld(
                            world,
                            onSavePref: (k, v) => controller.setSetting(k, v),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Applied "${world.displayName}" theme.'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        child: Text(
                          isApplied ? 'Applied' : 'Apply',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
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
    );
  }

  Widget _buildColorDot(Color color, String tooltip) {
    return Container(
      margin: const EdgeInsets.only(right: 6),
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white24, width: 0.8),
      ),
    );
  }
}
