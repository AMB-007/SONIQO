# SONIQO 2.0 Progress Tracker

Last Updated: 2026-11-03

## Phase Overview

| Phase | Description | Status |
|---|---|---|
| **Phase 0** | Critical Bug Fixes & Audit (Next-button bug, Theme audit, Equalizer audit, Palette icon removal, Regression checklist) | **Completed** ✅ |
| **Phase 1** | Theme Engine Rewrite (One source of truth, ThemePack model, ThemeExtension, Splash screen, Skin Level, Live Gallery) | **In Progress** 🔄 |
| **Phase 2** | The 10 Themed Worlds (Tokens, Contrast WCAG AA, Hero scenes, Disc skins, Ambient shaders, Typography, Icons, Copy) | **Pending** ⏳ |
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

