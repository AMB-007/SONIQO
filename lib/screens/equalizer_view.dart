import '../widgets/themed_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/music_player_controller.dart';
import '../services/equalizer_service.dart';
import '../theme/theme_manager.dart';
import '../widgets/equalizer_curve_painter.dart';
import '../widgets/music_player_scope.dart';
import '../widgets/premium_components.dart';
import '../widgets/rotary_knob.dart';

/// Production Equalizer View conforming to the SONIQO Obsidian Hi-Fi Design System.
/// Features a 5/10-band sliding toggle, interactive draggable glowing curve,
/// zero-scroll adaptive vertical sliders, dual rotary knobs,
/// A/B compare bypass toggle, and per-output audio profiles.
class EqualizerView extends StatefulWidget {
  const EqualizerView({super.key});

  @override
  State<EqualizerView> createState() => _EqualizerViewState();
}

class _EqualizerViewState extends State<EqualizerView>
    with SingleTickerProviderStateMixin {
  final EqualizerService _eq = EqualizerService.instance;
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _quickAuditionScrollController = ScrollController();
  bool _isLocked = false;
  String _selectedCategory = 'all';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: 0);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _quickAuditionScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.soniqo;
    MusicPlayerController? controller;
    try {
      controller = MusicPlayerScope.of(context);
    } catch (_) {}

    final isPlaying = controller?.isPlaying ?? false;
    final reduceEffects = controller?.reduceEffects ?? false;

    return ListenableBuilder(
      listenable: _eq,
      builder: (context, _) {
        final activeBands = _eq.activeBands;
        final presets = _eq.presets;
        final activePreset = _eq.currentPreset;

        return ThemedBackground(
          showAmbient: true,
          child: Scaffold(
            backgroundColor: Colors.transparent,
          appBar: PremiumAppBar(
            title: 'Equalizer',
            subtitle: _eq.isHardwareAttached
                ? 'Hardware AudioFX (Session #${_eq.activeSessionId})'
                : 'Offline DSP Engine',
            actions: [
              // Lock / Unlock Button
              IconButton(
                icon: Icon(
                  _isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                  size: 20,
                  color: _isLocked ? theme.accent : theme.textSecondary,
                ),
                tooltip: _isLocked
                    ? 'Locked (Tap to unlock editing)'
                    : 'Unlocked (Tap to lock sliders)',
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _isLocked = !_isLocked;
                  });
                },
              ),

              // Reset Flat Button
              IconButton(
                icon: Icon(
                  Icons.restart_alt_rounded,
                  size: 20,
                  color: (_eq.isEnabled && !_isLocked)
                      ? theme.accent
                      : theme.textDisabled,
                ),
                tooltip: 'Reset all bands flat (0 dB)',
                onPressed: (_eq.isEnabled && !_isLocked)
                    ? () async {
                        HapticFeedback.mediumImpact();
                        await _eq.resetToFlat();
                      }
                    : null,
              ),

              // A/B Compare Button
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: _eq.isAbComparing
                        ? theme.accentDeep.withValues(alpha: 0.25)
                        : theme.surfaceRaised,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: _eq.isAbComparing ? theme.accentDeep : theme.border,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    _eq.isAbComparing ? 'B: FLAT' : 'A: EQ',
                    style: TextStyle(
                      color: _eq.isAbComparing ? theme.accentDeep : theme.accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                tooltip: _eq.isAbComparing
                    ? 'Comparing: Flat (Tap to restore EQ curve)'
                    : 'A/B Compare (Tap to bypass curve to Flat)',
                onPressed: _eq.isEnabled ? () => _eq.toggleAbCompare() : null,
              ),

              // Master Power Switch
              Switch.adaptive(
                value: _eq.isEnabled,
                activeThumbColor: theme.accent,
                activeTrackColor: theme.accentDeep.withValues(alpha: 0.4),
                inactiveThumbColor: theme.textDisabled,
                inactiveTrackColor: theme.surfaceRaised,
                onChanged: (val) {
                  _eq.setEnabled(val);
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final soundCanvasHeight = (constraints.maxHeight * 0.44).clamp(180.0, 320.0);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Upper Deck (Sound Canvas): Non-scrolling with handles on the curve!
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 1. Output Profile Selector & Status Row
                          _buildOutputProfileRow(theme),
                          const SizedBox(height: 6),

                          // 2. 5/10-Band Sliding Pill Toggle
                          _buildBandModePill(theme),
                          const SizedBox(height: 6),

                          // 3. One Large Sound Canvas with Handles on the Curve
                          InteractiveEqCurveView(
                            height: soundCanvasHeight,
                            bands: activeBands,
                            isEnabled: _eq.isEnabled,
                            accentColor: theme.accent,
                            surfaceColor: theme.surface,
                            borderColor: theme.border,
                            isPlaying: isPlaying,
                            reduceEffects: reduceEffects,
                            themeId: ThemeManager.instance.activePack.id,
                            isLocked: _isLocked,
                            onResetAll: () => _eq.resetToFlat(),
                            onBandChanged: (data) {
                              if (_isLocked) return;
                              if (_eq.bandMode == EqBandMode.five) {
                                _eq.setFiveBandGain(data.index, data.gainDb);
                              } else {
                                _eq.setBandGain(data.index, data.gainDb);
                              }
                            },
                          ),
                          const SizedBox(height: 8),

                          // 4. Quick-Audition Preset Strip: 1-Tap explore across all tabs!
                          _buildQuickAuditionStrip(presets, activePreset, theme),
                        ],
                      ),
                    ),

                    // Lower Deck: Swipeable TabBar & TabBarView with snap-safe padding
                    // PRESETS is Tab 0 so the user immediately sees all calibrated presets!
                    TabBar(
                      controller: _tabController,
                      indicatorColor: theme.accent,
                      labelColor: theme.accent,
                      unselectedLabelColor: theme.textSecondary,
                      indicatorWeight: 2.5,
                      labelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      unselectedLabelStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                      tabs: const [
                        Tab(
                          icon: Icon(Icons.tune_rounded, size: 16),
                          text: 'Presets',
                        ),
                        Tab(
                          icon: Icon(Icons.dialpad_rounded, size: 16),
                          text: 'Tone',
                        ),
                        Tab(
                          icon: Icon(Icons.spatial_audio_rounded, size: 16),
                          text: 'Space',
                        ),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          // Tab 0: Presets (Categorized, Searchable, Curve-Preview Gallery)
                          SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 76),
                            child: _buildPresetsSection(presets, activePreset, theme),
                          ),
                          // Tab 1: Tone (Rotary Knobs)
                          SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 76),
                            child: _buildRotaryKnobsCard(theme),
                          ),
                          // Tab 2: Space (3D Soundstage & Reverb)
                          SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 76),
                            child: _buildSpatialCard(theme),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      },
    );
  }

  /// Output Profile Selector row (Speaker / Wired / Bluetooth)
  Widget _buildOutputProfileRow(SoniqoTheme theme) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        PremiumStatusBadge(
          isActive: _eq.isEnabled && _eq.isHardwareAttached,
          label: _eq.isEnabled
              ? (_eq.isHardwareAttached ? 'Hardware Active' : 'DSP Active')
              : 'Bypassed',
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildProfileIconBtn(AudioOutputProfile.speaker, Icons.speaker_rounded, 'Speaker', theme),
            const SizedBox(width: 4),
            _buildProfileIconBtn(AudioOutputProfile.wired, Icons.headphones_rounded, 'Wired', theme),
            const SizedBox(width: 4),
            _buildProfileIconBtn(AudioOutputProfile.bluetooth, Icons.bluetooth_audio_rounded, 'Bluetooth', theme),
          ],
        ),
      ],
    );
  }

  Widget _buildProfileIconBtn(
    AudioOutputProfile profile,
    IconData icon,
    String tooltip,
    SoniqoTheme theme,
  ) {
    final isSelected = _eq.currentProfile == profile;
    return Tooltip(
      message: 'Profile: $tooltip',
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          _eq.setOutputProfile(profile);
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: isSelected ? theme.accent.withValues(alpha: 0.16) : theme.surfaceRaised,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? theme.accent : theme.border,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? theme.accent : theme.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                tooltip,
                style: TextStyle(
                  color: isSelected ? theme.accent : theme.textSecondary,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Sliding Segmented Pill Toggle for 5-Band vs 10-Band
  Widget _buildBandModePill(SoniqoTheme theme) {
    final is5Band = _eq.bandMode == EqBandMode.five;

    return Center(
      child: Container(
        height: 38,
        width: 220,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: theme.surfaceRaised,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.border, width: 0.8),
        ),
        child: Stack(
          children: [
            // Sliding animated pill background
            AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: is5Band ? Alignment.centerLeft : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1.0,
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            // Clickable segments
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _eq.setBandMode(EqBandMode.five);
                    },
                    child: Center(
                      child: Text(
                        '5-Band',
                        style: TextStyle(
                          color: is5Band ? theme.onAccent : theme.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _eq.setBandMode(EqBandMode.ten);
                    },
                    child: Center(
                      child: Text(
                        '10-Band',
                        style: TextStyle(
                          color: !is5Band ? theme.onAccent : theme.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Rotary Knobs Section for Bass Boost and Loudness / Preamp
  Widget _buildRotaryKnobsCard(SoniqoTheme theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border, width: 0.8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          RotaryKnob(
            label: 'Bass Boost',
            value: _eq.bassBoost,
            min: 0.0,
            max: 1.0,
            displayValue: '${(_eq.bassBoost * 100).round()}%',
            onChanged: _eq.isEnabled ? _eq.setBassBoost : (_) {},
            accentColor: theme.accent,
            surfaceColor: theme.surfaceRaised,
            borderColor: theme.border,
            isEnabled: _eq.isEnabled,
            size: 78,
          ),
          RotaryKnob(
            label: 'Loudness / Preamp',
            value: _eq.preampDb,
            min: -12.0,
            max: 12.0,
            displayValue: '${_eq.preampDb > 0 ? '+' : ''}${_eq.preampDb.toStringAsFixed(1)} dB',
            onChanged: _eq.isEnabled ? _eq.setPreampDb : (_) {},
            accentColor: theme.accent,
            surfaceColor: theme.surfaceRaised,
            borderColor: theme.border,
            isEnabled: _eq.isEnabled,
            size: 78,
          ),
        ],
      ),
    );
  }

  /// Quick-Audition Preset Strip located directly beneath the Sound Canvas.
  /// Allows instant 1-tap switching and listening without leaving the current view.
  Widget _buildQuickAuditionStrip(List<EqPreset> presets, EqPreset activePreset, SoniqoTheme theme) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        controller: _quickAuditionScrollController,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: presets.length,
        separatorBuilder: (context, index) => const SizedBox(width: 6),
        itemBuilder: (context, idx) {
          final p = presets[idx];
          final isSelected = p.name.toLowerCase() == activePreset.name.toLowerCase();

          return InkWell(
            onTap: () {
              if (_eq.isEnabled) {
                HapticFeedback.selectionClick();
                _eq.applyPreset(p);
              }
            },
            borderRadius: BorderRadius.circular(19),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.accent
                    : theme.surfaceRaised,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: isSelected ? theme.accent : theme.border,
                  width: isSelected ? 1.5 : 0.8,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: theme.accent.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSelected) ...[
                    Icon(
                      Icons.check_rounded,
                      size: 13,
                      color: theme.onAccent,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    p.name,
                    style: TextStyle(
                      color: isSelected ? theme.onAccent : theme.textPrimary,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Presets Selection Gallery with live search, category filters, and visual EQ curve previews.
  Widget _buildPresetsSection(List<EqPreset> presets, EqPreset activePreset, SoniqoTheme theme) {
    // 1. Filter presets by category
    var filtered = presets.where((p) {
      if (_selectedCategory == 'all') return true;
      if (_selectedCategory == 'custom') return !p.isBuiltIn;
      return p.category == _selectedCategory;
    }).toList();

    // 2. Filter presets by search query
    final query = _searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      filtered = filtered.where((p) {
        return p.name.toLowerCase().contains(query) ||
            p.description.toLowerCase().contains(query);
      }).toList();
    }

    final customCount = presets.where((p) => !p.isBuiltIn).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header & Actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 3.5,
                      height: 16,
                      decoration: BoxDecoration(
                        color: theme.accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Acoustic Presets (${presets.length})',
                        style: TextStyle(
                          fontFamily: theme.headingFont,
                          color: theme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!activePreset.isBuiltIn && activePreset.name != 'Custom')
                    IconButton(
                      icon: Icon(Icons.delete_outline_rounded, color: theme.accentDeep, size: 20),
                      tooltip: 'Delete custom preset',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                      onPressed: () => _showDeletePresetDialog(context, activePreset),
                    ),
                  IconButton(
                    icon: Icon(Icons.bookmark_add_rounded, color: theme.accent, size: 20),
                    tooltip: 'Save custom preset',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    onPressed: _eq.isEnabled ? () => _showSavePresetDialog(context) : null,
                  ),
                  TextButton(
                    onPressed: _eq.isEnabled ? () => _eq.resetToFlat() : null,
                    child: Text(
                      'Flat',
                      style: TextStyle(
                        color: _eq.isEnabled ? theme.accent : theme.textDisabled,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),

        // Live Search Bar
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: theme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.border, width: 0.8),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 18, color: theme.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                  style: TextStyle(
                    color: theme.textPrimary,
                    fontSize: 13,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search 25 presets or acoustic purpose...',
                    hintStyle: TextStyle(
                      color: theme.textSecondary.withValues(alpha: 0.7),
                      fontSize: 13,
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                  ),
                ),
              ),
              if (_searchQuery.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                  child: Icon(Icons.close_rounded, size: 16, color: theme.textSecondary),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _buildCategoryChip('All (25)', 'all', theme),
              const SizedBox(width: 6),
              _buildCategoryChip('Genres (8)', 'genre', theme),
              const SizedBox(width: 6),
              _buildCategoryChip('Vocals & Speech (5)', 'vocal', theme),
              const SizedBox(width: 6),
              _buildCategoryChip('Bass & Treble (4)', 'bassTreble', theme),
              const SizedBox(width: 6),
              _buildCategoryChip('Profiles (7)', 'profile', theme),
              if (customCount > 0) ...[
                const SizedBox(width: 6),
                _buildCategoryChip('Custom ($customCount)', 'custom', theme),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Presets List
        if (filtered.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_off_rounded, size: 36, color: theme.textDisabled),
                  const SizedBox(height: 8),
                  Text(
                    'No presets match "$_searchQuery"',
                    style: TextStyle(color: theme.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _selectedCategory = 'all';
                      });
                    },
                    child: Text('Reset Filters', style: TextStyle(color: theme.accent, fontSize: 12)),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, idx) {
              final p = filtered[idx];
              final isSelected = p.name.toLowerCase() == activePreset.name.toLowerCase();

              return _buildPresetCard(p, isSelected, theme);
            },
          ),
      ],
    );
  }

  Widget _buildCategoryChip(String label, String categoryKey, SoniqoTheme theme) {
    final isSelected = _selectedCategory == categoryKey;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _selectedCategory = categoryKey;
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? theme.accent.withValues(alpha: 0.18) : theme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? theme.accent : theme.border,
            width: isSelected ? 1.4 : 0.8,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? theme.accent : theme.textSecondary,
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildPresetCard(EqPreset preset, bool isSelected, SoniqoTheme theme) {
    final categoryLabel = _resolveCategoryLabel(preset.category, preset.isBuiltIn);

    return InkWell(
      onTap: () {
        if (_eq.isEnabled) {
          HapticFeedback.selectionClick();
          _eq.applyPreset(preset);
        }
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.accent.withValues(alpha: 0.14)
              : theme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? theme.accent : theme.border,
            width: isSelected ? 1.6 : 0.8,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: theme.accent.withValues(alpha: 0.18),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            // Left Column: Category tag, Name, Purpose Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Wrap(
                    spacing: 5,
                    runSpacing: 3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? theme.accent.withValues(alpha: 0.22)
                              : theme.surfaceRaised,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isSelected ? theme.accent.withValues(alpha: 0.6) : theme.border,
                            width: 0.6,
                          ),
                        ),
                        child: Text(
                          categoryLabel,
                          style: TextStyle(
                            color: isSelected ? theme.accent : theme.textSecondary,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      if (preset.bassBoost > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: theme.accentDeep.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '+${(preset.bassBoost * 100).round()}% BASS',
                            style: TextStyle(
                              color: theme.accentDeep,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    preset.name,
                    style: TextStyle(
                      color: isSelected ? theme.accent : theme.textPrimary,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                      fontSize: 14.5,
                      letterSpacing: -0.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    preset.description.isNotEmpty
                        ? preset.description
                        : (preset.isBuiltIn ? 'Studio calibrated' : 'Custom preset'),
                    style: TextStyle(
                      color: isSelected
                          ? theme.accent.withValues(alpha: 0.95)
                          : theme.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Right Column: Mini EQ Curve Preview Thumbnail + Active Checkmark
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _PresetCurveThumbnail(
                  gains: preset.gains,
                  accentColor: theme.accent,
                  isSelected: isSelected,
                  width: 58,
                  height: 30,
                ),
                const SizedBox(height: 4),
                if (isSelected)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_rounded, color: theme.accent, size: 14),
                      const SizedBox(width: 3),
                      Text(
                        'ACTIVE',
                        style: TextStyle(
                          color: theme.accent,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    'TAP TO APPLY',
                    style: TextStyle(
                      color: theme.textDisabled,
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _resolveCategoryLabel(String category, bool isBuiltIn) {
    if (!isBuiltIn) return 'CUSTOM';
    switch (category) {
      case 'genre':
        return 'GENRE';
      case 'vocal':
        return 'VOCAL / SPEECH';
      case 'bassTreble':
        return 'BASS & TREBLE';
      case 'profile':
      default:
        return 'PROFILE';
    }
  }

  /// 3D Virtual Soundstage & Reverb Section
  Widget _buildSpatialCard(SoniqoTheme theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.spatial_audio_rounded, size: 18, color: theme.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '3D Soundstage & Reverb',
                        style: TextStyle(
                          color: theme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _eq.spatialEnabled,
                activeThumbColor: theme.accent,
                activeTrackColor: theme.accentDeep.withValues(alpha: 0.4),
                inactiveThumbColor: theme.textDisabled,
                inactiveTrackColor: theme.surfaceRaised,
                onChanged: _eq.isEnabled
                    ? (val) => _eq.setSpatialEnabled(val)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!_eq.isNativeSupported) ...[
            Text(
              'Spatial virtualization and DSP reverb require physical Android audio hardware with AudioEffect support. Software fallback is engaged.',
              style: TextStyle(
                color: theme.textSecondary,
                fontSize: 11.5,
              ),
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Virtualizer 3D Width',
                  style: TextStyle(color: theme.textSecondary, fontSize: 12),
                ),
                Text(
                  '${(_eq.virtualizerStrength * 100).round()}%',
                  style: TextStyle(
                    color: theme.accent,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: theme.accent,
                inactiveTrackColor: theme.surfaceRaised,
                trackHeight: 3.0,
                thumbColor: theme.accent,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: _eq.virtualizerStrength,
                onChanged: (_eq.isEnabled && _eq.spatialEnabled)
                    ? (val) => _eq.setVirtualizerStrength(val)
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Environmental Reverb Room Preset',
              style: TextStyle(color: theme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: EqualizerService.reverbPresets.map((preset) {
                final isSel = _eq.reverbPreset == preset;
                return ChoiceChip(
                  label: Text(
                    preset,
                    style: TextStyle(
                      color: isSel ? theme.onAccent : theme.textPrimary,
                      fontSize: 11.5,
                      fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  selected: isSel,
                  selectedColor: theme.accent,
                  backgroundColor: theme.surfaceRaised,
                  onSelected: (_eq.isEnabled && _eq.spatialEnabled)
                      ? (_) => _eq.setReverbPreset(preset)
                      : null,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  void _showSavePresetDialog(BuildContext context) {
    final textController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: ThemeManager.instance.activeWorld.surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: ThemeManager.instance.activeWorld.border, width: 1),
          ),
          title: Text(
            'Save Acoustic Preset',
            style: TextStyle(color: ThemeManager.instance.activeWorld.textPrimary, fontWeight: FontWeight.w700),
          ),
          content: TextField(
            controller: textController,
            autofocus: true,
            style: TextStyle(color: ThemeManager.instance.activeWorld.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Preset Name (e.g. Warm Vinyl, Studio Bass)',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('Cancel', style: TextStyle(color: ThemeManager.instance.activeWorld.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: ThemeManager.instance.activeWorld.accent,
                foregroundColor: ThemeManager.instance.activeWorld.onAccent,
              ),
              onPressed: () {
                final name = textController.text.trim();
                if (name.isNotEmpty) {
                  _eq.saveCustomPreset(name);
                  Navigator.of(ctx).pop();
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _showDeletePresetDialog(BuildContext context, EqPreset preset) {
    showDialog(
      context: context,
      builder: (ctx) {
        return PremiumConfirmationDialog(
          title: 'Delete Preset',
          message: 'Delete custom preset "${preset.name}"?',
          confirmText: 'Delete',
          isDestructive: true,
          onConfirm: () {
            _eq.deleteCustomPreset(preset.id);
          },
        );
      },
    );
  }
}

/// Mini EQ Curve preview thumbnail showing the acoustic contour of a preset.
class _PresetCurveThumbnail extends StatelessWidget {
  final List<double> gains;
  final Color accentColor;
  final bool isSelected;
  final double width;
  final double height;

  const _PresetCurveThumbnail({
    required this.gains,
    required this.accentColor,
    required this.isSelected,
    this.width = 58,
    this.height = 30,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: isSelected
            ? accentColor.withValues(alpha: 0.12)
            : accentColor.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isSelected
              ? accentColor.withValues(alpha: 0.5)
              : accentColor.withValues(alpha: 0.15),
          width: 0.7,
        ),
      ),
      child: CustomPaint(
        painter: _PresetCurvePainter(
          gains: gains,
          color: isSelected ? accentColor : accentColor.withValues(alpha: 0.55),
          fillColor: isSelected
              ? accentColor.withValues(alpha: 0.25)
              : accentColor.withValues(alpha: 0.08),
        ),
      ),
    );
  }
}

class _PresetCurvePainter extends CustomPainter {
  final List<double> gains;
  final Color color;
  final Color fillColor;

  _PresetCurvePainter({
    required this.gains,
    required this.color,
    required this.fillColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    final centerY = h * 0.5;

    // Draw subtle 0 dB reference baseline
    final baseLinePaint = Paint()
      ..color = color.withValues(alpha: 0.20)
      ..strokeWidth = 0.6;
    canvas.drawLine(Offset(0, centerY), Offset(w, centerY), baseLinePaint);

    if (gains.isEmpty) return;

    // Generate points mapped from gain (-15dB .. +15dB) to canvas height (h .. 0)
    final points = <Offset>[];
    final count = gains.length;
    for (int i = 0; i < count; i++) {
      final x = (i / (count - 1)) * w;
      // Clamp to -15.0..+15.0 dB
      final clampedGain = gains[i].clamp(-15.0, 15.0);
      // Normalized: +15dB -> 0.0 (top), -15dB -> 1.0 (bottom)
      final normY = 0.5 - (clampedGain / 30.0);
      final y = (normY * h).clamp(2.0, h - 2.0);
      points.add(Offset(x, y));
    }

    // Build smooth curved path using quadratic beziers
    final curvePath = Path();
    curvePath.moveTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) * 0.5;
      final midY = (p0.dy + p1.dy) * 0.5;
      curvePath.quadraticBezierTo(p0.dx, p0.dy, midX, midY);
    }
    curvePath.lineTo(points.last.dx, points.last.dy);

    // Draw gradient fill under curve
    final fillPath = Path.from(curvePath);
    fillPath.lineTo(w, centerY);
    fillPath.lineTo(0, centerY);
    fillPath.close();

    final fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = fillColor;
    canvas.drawPath(fillPath, fillPaint);

    // Draw curve stroke
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawPath(curvePath, strokePaint);
  }

  @override
  bool shouldRepaint(covariant _PresetCurvePainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.gains != gains;
  }
}
