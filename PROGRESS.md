# SONIQO 2.0 Progress Tracker

Last Updated: 2026-11-03

## Phase Overview

| Phase | Description | Status |
|---|---|---|
| **Phase 0** | Critical Bug Fixes & Audit (Next-button bug, Theme audit, Equalizer audit, Palette icon removal, Regression checklist) | **Completed** ✅ |
| **Phase 1** | Theme Engine Rewrite (One source of truth, ThemePack model, ThemeExtension, Splash screen, Skin Level, Live Gallery) | **Completed** ✅ |
| **Phase 2** | The 10 Themed Worlds (Tokens, Contrast WCAG AA, Hero scenes, Disc skins, Ambient shaders, Typography, Icons, Copy) | **In Progress** 🔄 |
| **Phase 3** | SONIQO Signature Design Language (Needle drop, Tilt sheen, Crate view, Liner notes, Groove seek) | **Pending** ⏳ |
| **Phase 4** | Equalizer (5/10 band toggle, glowing curve, presets, A/B compare, rotary knobs, VU meters) | **Pending** ⏳ |
| **Phase 5** | Mood Player (Offline smart mixes, weighted shuffle, mood chips, library resilience) | **Pending** ⏳ |
| **Phase 6** | Completion Audit of Earlier Features (Fast scroller, Favourites, Playlists, SAF tag editor, Widgets, Ambience, Crossfade) | **Pending** ⏳ |
| **Phase 7** | Performance, QA & Release (Analyze, full test suite, R8 release build, performance budget, CHANGELOG.md, LICENSES.md) | **Pending** ⏳ |

---

## Phase 0 Summary
- **Root Cause of Next-Button Bug**: Dual advancement handlers. `AudioPlayerService._handleTrackCompletion()` was firing `onTrackCompleted?.call()` (which invoked `MusicPlayerController.nextSong()`), and then immediately called `AudioPlayerService.playNext()`. This caused back-to-back skips. Furthermore, the UI button, notification, and media handlers each triggered their own un-debounced skip routines.
- **Next-Button Fix**:
  - Made `AudioPlayerService` the single source of truth for queue indexing and track skips.
  - Implemented an atomic skip lock (`_isSkipInProgress`) and a 250ms debounce guard (`_lastSkipTime`).
  - Added debug caller logging (`[SONIQO Playback] Skip to next requested by: $caller`).
  - Isolated `onTrackCompleted` strictly to stat calculation and sleep-timer checks; removed `nextSong(autoAdvance: true)` from controller completion callback.
  - Capped unplayable file failure skips to 1 to prevent cascade loops.
  - Authored `test/next_button_skip_test.dart` verifying exactly one track change per Next tap and debouncing of rapid multi-taps.
- **Theme State Audit**: Documented hard-coded `AppColors` across screens causing desynchronization with `ThemeManager`.
- **Equalizer Audit**: Documented missing 5/10 toggle, interactive curve, knobs, and VU meters to be built in Phase 4.
- **Palette Icon Removal**: Removed quick theme palette icon from `HomeView` header and artwork `onLongPress` switcher from `NowPlayingView`.
- **Checklist**: Authored `docs/REGRESSION_CHECKLIST.md`.

---

## Phase 1 Summary
- **ThemePack Data Architecture**:
  - Authored `lib/theme/theme_pack.dart` defining `ThemePack`, `ThemedCategory`, `DiscSkinType`, `AmbientEffectType`, `HapticPersonality`, `SignatureMicroInteraction`, `SkinLevel`, `IconStyleConfig`, `ThemeGreetingSet`, `ThemeCopyOverrides`.
  - Built `SoniqoTheme` (extending `ThemeExtension<SoniqoTheme>`) implementing `copyWith` and `lerp` for smooth transitions.
  - Added `context.soniqo` convenience extension on `BuildContext`.
  - Integrated automated WCAG 2.1 AA relative luminance and contrast ratio validation (`validateContrastRatios()`, `calculateContrastRatio()`).
- **Synchronous First-Frame Loading**:
  - Updated `lib/main.dart` to await `LocalDatabaseService.instance.getSetting()` for `soniqo_active_theme_world` and `soniqo_skin_level` before calling `runApp()`.
  - Eliminates initial Obsidian Gold flash on startup when another theme is persisted.
- **Skin Level Setting ("Full World" vs "Minimal")**:
  - Added "Skin Level" control in `SettingsView` (`lib/screens/settings_view.dart`) under "Appearance & Worlds".
  - Full World: ambient aura, tinted cards, colored glow, custom vinyl disc skin.
  - Minimal: neutral charcoal background (`#0C0C0D` / `#F7F7F8`), muted gray text, active theme accent on active buttons/sliders only, zero ambient particle rendering.
  - Respected dynamically in `SoniqoTheme.fromPack` and `AmbientParticleLayer`.
- **Theme Gallery View Polish**:
  - Full-screen swipeable card carousel with live mini-UI preview on each card.
  - Each inactive card features "Try" (triggers live preview) and "Apply" (commits with circular reveal).
  - The active card displays an "ACTIVE" checkmark badge with no Try button.
  - Floating bottom preview bar with "Previewing: [Name]", "Cancel", and "Apply".
  - Circular reveal transition (`_CircularRevealClipper`) radiating outward from the Apply button coordinates.
- **Zero Hardcoded Colors**:
  - Cleaned all hardcoded hex values and raw `Colors.*` across `lib/screens/` and `lib/widgets/`.
  - Authored `test/theme_purity_test.dart` verifying 0 hardcoded colors or theme copy phrases outside `lib/theme/` and `lib/l10n/`.
- **Quality & Test Verification**:
  - `flutter analyze` reports "No issues found!".
  - All unit & widget tests pass (`theme_purity_test.dart`, `themed_worlds_test.dart`, `next_button_skip_test.dart`, `widget_test.dart`, `ambient_sound_test.dart`, `api_client_test.dart`).

