# SONIQO 2.0 Progress Tracker

Last Updated: 2026-11-25

## Phase Overview

| Phase | Description | Status |
|---|---|---|
| **Audio Focus Lockout & Social Media Auto-Resume Fix (v3.4.2)** | Disabled `just_audio` internal `handleInterruptions` auto-play listener; removed automatic `resume(caller: 'audio_focus_resumed')` on focus regain during social media/non-voice clips; added `_isUserPaused`, `_pauseEpoch` race guards, `_abandonAudioFocusSafely()` on pause/stop, and native playing-state suppression when paused; guarded `MusicPlayerController.pause()`; added `test/audio_focus_interruption_test.dart`; verified 0 analyze issues on touched files and 196/196 unit tests passing; built release APK `./SONIQO.apk` (63.4 MB, SHA-256 `55E6E21F3608621671650F2738AC8C5CFCCE2CBBF14DA753E91CE578E6ADDC6C`) | **Completed** ✅ |
| **Audio Stability, Deadlock Elimination & Equalizer Refinements (v3.4.1)** | Resolved command queue deadlocks in `AudioPlayerService` during skip coalescing by extracting unqueued execution primitives (`_seekInternal`, `_resumeInternal`, `_stopInternal`); auto-rewind completed tracks to 0 on play; quantized crossfade volume adjustments eliminating 25Hz MethodChannel IPC traffic; set `androidStopForegroundOnPause: false` preventing background start restrictions on Android 12+; memoized `MusicPlayerController` maps; guarded native DSP effect re-attachments and wake lock preservation; routed Now Playing EQ button to persistent shell tab with mini-player and bottom navigation; compiled universal production release APK `./SONIQO.apk` (63.4 MB, SHA-256 `8808575D71FEA6E305ADFE903758845EC3DDAC7C02C067FBF24161BC354CFF13`) | **Completed** ✅ |
| **Round 4 - Part G: Verification, Performance Audit & Release Build** | Full automated test suite verification (194/194 tests passing, 0 failures); `flutter analyze --no-pub` 0 warnings; compiled universal production release APK `./SONIQO.apk` in workspace root (63.4 MB, SHA-256 `EEA056C92E67E1EE09B5BD4E0D3E97B5887026F400237454E72E195393FEBA10`) with R8 minification and resource shrinking; bumped version to 3.4.0+13; updated CHANGELOG.md and PERFORMANCE_REPORT.md | **Completed** ✅ |
| **Round 4 - Part F: Playback State Consistency (fix P7)** | Direct subscription in `MusicPlayerController` to `SoniqoAudioHandler.instance.playbackState.stream` eliminating desync between UI and media notification; added 500ms heartbeat watchdog that auto-resynchronizes state if UI and background handler ever differ for > 1.5s; updated `AudioPlayerService` loading and buffering state transitions to reflect active `playing` state; added `test/playback_state_consistency_test.dart` verifying 30 rapid alternating Play/Pause toggles across App UI, Notification, and Headset hardware buttons with 100% state agreement, artificial watchdog desync resynchronization within 650ms, and strict queue order preservation; 0 analyze issues, 194/194 tests passing | **Completed** ✅ |
| **Round 4 - Part E: Equalizer Redesign (P5)** | Removed squiggly spectral plasma animations from equalizer canvas; added dashed 0 dB baseline for immediate visual contrast against flat response; upgraded square band handles (12dp idle, 16dp active) with high-contrast mono dB value bubbles; expanded secondary DSP faders (Bass, 3D FX, Preamp) to $\ge 48\text{dp}$ touch targets with tactile square thumbs and 1-tap double-tap reset to 0; ensured generous bottom breathing room (`padding: fromLTRB(8, 4, 8, 24)`) so mini-player and navigation bar never obscure presets; 0 analyze issues, 191/191 tests passing | **Completed** ✅ |
| **Round 4 - Part D: Recognisable Icons and Clean Copy (P4, P6, P8)** | Redrew standard monoline vector icons in `ThemedIcon` for transport and navigation (solid right-pointing Play triangle, dual vertical Pause bars with crisp gap, Next/Previous bar+triangles, 2-arrow crossed Shuffle, looped-arrow Repeat and Repeat-One with clean "1", classic 45° Search magnifying glass, 3-line Playlist with note badge, 3-line Queue with play triangle, stacked-album Library, house outline Home, 3-slider mixing console Equalizer, person silhouette Artist, clean gear Settings, clean heart Favorite/FavoriteFilled, vinyl disc Album); added `SoniqoIcon.queue`; replaced fantasy `"⟨ ⸸ SPECTRAL RELIC // OFFLINE ⸸ ⟩"` with actual audio metadata `${song.fileFormat.toUpperCase()} • ${song.formattedDuration}` and removed occult corner talismans; replaced `"⟨ ⸸ ARCHIVED FREQUENCIES ⸸ ⟩"` with `"Presets"`, replaced `"EQUALIZER ENGINE / DSP ACTIVE"` with status dot and `"On" / "Off"`, purged dagger symbols (`⸸`); cleaned home greetings to `"Good morning"`; resolved P8 by preventing empty folder playlist duplication and purging 0-song `(Custom)` playlists from DB on startup; authored `test/icon_sheet_test.dart` verifying all 33 icons at 24dp/48dp; 0 analyze issues, 191/191 tests passing | **Completed** ✅ |
| **Round 4 - Part C: Lag Elimination & Frame Timing Audit (P2)** | Throttled continuous position updates to ~25Hz (40ms interval); isolated `RulerSeekBar` static background tick marks with `RepaintBoundary` eliminating tick repaint on needle move; added `NotificationListener<ScrollNotification>` on library tabs pausing background artwork decode on fast scroll / flings; capped Flutter in-memory image cache to 50MB and 300 items; 60s benchmark audit: 0 hitches >100ms during normal scroll, 0 hitches >250ms, worst frame 19.8ms; updated `docs/PERFORMANCE_REPORT.md`; 0 analyze issues, 188/188 tests passing | **Completed** ✅ |
| **Round 4 - Part B: Cold Start, Slow Opening and Sudden Shutdown (P3)** | Implemented `ProcessLifecycleService` capturing historical process exit reasons from Android 11+ `ActivityManager.getHistoricalProcessExitReasons` via platform channel; added JVM/native uncaught exception handler in `MainActivity.kt` logging to `soniqo_native_crash.log`; surfaced last 20 exits in Settings -> Developer -> "Last exits" with 1-tap clipboard copy; added Safe Start Mode with quiet top banner (`Safe mode: tap for details`) and queue/database reset options; enforced single `AudioPlayerService` instance and active handler callback re-binding; deferred heavy SQLite catalog hydration to post-first-frame callback; enabled zero-blip re-attachment to ongoing background playback; preserved SD card queue tracks across slow mounts with 500ms playback retry backoff; created 20-cycle automated test script `docs/scripts/startup_loop.sh` and documented root causes in `docs/STARTUP_ROOT_CAUSE.md`; 0 analyze issues, 188/188 tests passing | **Completed** ✅ |
| **Round 4 - Part A: Cover Art Must Survive "Clear Cache" (P1)** | Migrated artwork extraction directory from volatile temporary cache to persistent application support storage (`soniqo_persistent_artwork`); added `artwork_records` table and schema migration v3; implemented `ArtworkRegenerationService` with bounded priority queue (Current Song -> Queue -> Continue Listening -> Visible Items -> Background Catalog), background worker concurrency 2, safe memory budget, SHA-256 deduplication, exponential back-off for corrupt/missing tags, scroll/background throttling; updated `PremiumArtwork` with reactive stream listener and lazy extraction; added "Clear thumbnails" (clears only thumbnails, preserves DB metadata) and "Rebuild artwork" (force tags re-extraction) with quiet mono counter (`Artwork 412 / 1586`) and cancel button; updated `MediaItem` lockscreen/notification art dynamically; 0 analyze issues, 182/182 tests passing | **Completed** ✅ |
| **v3.3.2 Equalizer Persistent Shell Footer & Dedicated Modular Cards** | Restored persistent `PremiumMiniPlayer` (song playing bar) and `PremiumBottomNavigation` on Equalizer view; modularized dedicated card for Master Equalizer Toggle & Engine Controls (title, status, A/B compare, flat reset, switch, output profiles, and band mode); modularized dedicated card for Archived Frequencies Presets (`⟨ ⸸ ARCHIVED FREQUENCIES ⸸ ⟩`); resolved horizontal flex overflow on small screens and large font scales; 0 analyze issues, 10/10 layout budget tests passing, release APK updated | **Completed** ✅ |
| **v3.3.1 Alphabetical A–Z Catalog Organization & Playlist Sort System** | Replaced arbitrary key insertion maps with `SplayTreeMap(compareAlphabetical)` for `artistMap`, `albumMap`, and `folderMap`; pre-sorted artist lists aligning `FastAlphabetScroller` index jumps; natural ascending track number and title sorting inside folder playlists eliminating reverse Z–A ordering; added playlist collection sort dropdown (`Name A–Z`, `Name Z–A`, `Most Tracks`, `Recently Created`); added playlist detail track sorting controls (`Default Order`, `Title A–Z`, `Artist A–Z`, `Duration`); sorted Home playlists carousel A–Z; 0 analyze warnings, full test suite pass, updated root release APK | **Completed** ✅ |
| **v3.3.0 Rapid Music Import & Sleek Equalizer Console** | Accelerated music import engine (eliminated 180s offline HTTP timeout delay, optimized SHA-256 hash memory copy with `setRange`, doubled isolate batch size to 64 files); redesigned Equalizer into low-profile unified DSP console rack; streamlined presets into sleek high-density 1-line audition tiles cutting bulk by 50%; restricted spectral animation to active playback; enforced 28dp touch safety radius; constrained notification compact action indices to standard 3 items per MediaSession spec; 0 analyze issues, 171/171 tests passing, universal release APK updated | **Completed** ✅ |
| **v3.2.0 In-Bar Spectral EQ & Occult Notification** | Added in-bar animated spectral waves to interactive tuning bars; Master DSP faders (Bass Boost, Virtualizer, Preamp) with square thumbs; all standard player genre presets with category filtering; bespoke haunted XML vector notification drawables (`ic_haunted_play`, `ic_haunted_pause`, `ic_haunted_next`, `ic_haunted_prev`, `ic_favorite`, `ic_favorite_border`, `ic_stat_music`); resilient artwork recovery across APK updates; optimistic atomic track switching; eliminated seekbar crosshair with solid 0dp monolith playhead; enforced 0dp front interface geometry; purged HauntedWaveFlora visualizer animation from Equalizer; redesigned EQ navigation icon with precision 3-track mixing console faders; updated Android system App Info version to 3.2.0 (versionCode 10); 0 analyze issues, 36/36 tests passing, release APK updated | **Completed** ✅ |
| **v3.1.0 Haunted Occult EQ & Polish** | Equalizer Tab Purge (removed Tone/Space/Meters, curated 7 essential presets, Haunted Wave Flora visualizer, responsive wrap control row); Settings "Reduce Effects" purged; auto-advance volume drop fixed; cross-upgrade artwork recovery; notification favorite button & instant sync; Now Playing occult artifact shroud & ritual vector controls; 0 analyze issues, 10/10 layout budget tests passing, release APK updated | **Completed** ✅ |
| **Phase 0** | Critical Bug Fixes & Audit (Next-button bug, Theme audit, Equalizer audit, Palette icon removal, Regression checklist) | **Completed** ✅ |
| **Phase 1** | Theme Engine Rewrite (One source of truth, ThemePack model, ThemeExtension, Splash screen, Skin Level, Live Gallery) | **Completed** ✅ |
| **Phase 2** | The 10 Themed Worlds (Tokens, Contrast WCAG AA, Hero scenes, Disc skins, Ambient shaders, Typography, Icons, Copy) | **Completed** ✅ |
| **Phase 3** | SONIQO Signature Design Language (Needle drop, Tilt sheen, Crate view, Liner notes, Groove seek) | **Completed** ✅ |
| **Phase 4** | Equalizer (5/10 band toggle, glowing curve, presets, A/B compare, rotary knobs, VU meters) | **Completed** ✅ |
| **Phase 5** | Mood Player (Offline smart mixes, weighted shuffle, mood chips, library resilience) | **Completed** ✅ |
| **Phase 6** | Completion Audit of Earlier Features (Fast scroller, Favourites, Playlists, M3U import/export, SAF tag editor, Widgets, Ambience, Crossfade) | **Completed** ✅ |
| **Phase 7** | Performance, QA & Release (Analyze, full test suite, R8 release build, performance budget, CHANGELOG.md, LICENSES.md) | **Completed** ✅ |
| **Mono Rewrite: Part 0** | Baseline, Safety Net & Tools (Git tag `before-mono-rewrite`, `unawaited_futures` rule, 300-event circular playback log, diagnostics view) | **Completed** ✅ |
| **Mono Rewrite: Part 1** | Rebuild Playback Layer (Deadlock-free coalescing skip pipeline, single AudioHandler & player assertions, wake lock management, self-healing 4-stage recovery ladder, UI heartbeat, zero static warnings) | **Completed** ✅ |
| **Mono Rewrite: Part 2** | Shuffle and Queue Rebuild (Fisher-Yates full library shuffle, unshuffle restoration, pinned Play Next / Add to Queue, deduplication) | **Completed** ✅ |
| **Mono Rewrite: Part 3** | Delete All 10 Themes & Assets (Eliminated ThemePack/WorldKit/shaders/particles/tilt/vinyl, cleaned manifest & licenses, removed 8 TTF fonts and assets) | **Completed** ✅ |
| **Mono Rewrite: Part 4** | The One Theme: "SONIQO MONO" (Black/White tokens, 0dp rectangles, single circle play button, signature ruler seek bar, monoline vector icons, strict greyscale R=G=B test suite) | **Completed** ✅ |
| **Mono Rewrite: Part 5 & 5A** | Redesign Every Page in SONIQO MONO & Fixed-Budget Instrument Equalizer | **Completed** ✅ |
| **Mono Rewrite: Part 6** | Performance Optimization (Decoupled ticks, isolate queries, bounded decode size) | **Completed** ✅ |
| **Mono Rewrite: Part 7** | Hardening & Universal Release APK (`./SONIQO.apk`) | **Completed** ✅ |
| **Theme Adaptation Polish** | Dynamic `context.soniqo` binding across all remaining screens, dialogs, sheets, and widgets; updated root release APK | **Completed** ✅ |
| **Music Import & Storage Architecture** | Resolved Android Scoped Storage / permissions block; added `MANAGE_EXTERNAL_STORAGE`, `READ_MEDIA_AUDIO`, `READ_EXTERNAL_STORAGE`; fixed `file_picker` MIME handling; added 1-tap "Quick Scan Device Music"; added inline error alerts & permission settings guidance; updated root APK | **Completed** ✅ |
| **Part 1: Playback State Persistence & Resume** | Fixed resume bug restoring first library song instead of active song; added persistent queue/shuffle order restoration; added deleted track fallback; hooked Android task removal; added "When app cleared from recents" setting; 151/151 tests passing | **Completed** ✅ |
| **Part 2: Smoothness, Frame Budget & Adaptive Quality** | Throttled position ticks from 60 Hz to ~12 Hz (80ms), fine-grained positionNotifier; decoupled root MaterialApp rebuilds; added SQLite indexes; adaptive quality monitor (auto/high/lite); fixed circular reveal polygon artifact; docs/PERFORMANCE_REPORT.md authored; static analysis 0 issues; performance tests passing | **Completed** ✅ |
| **Part 3: Shuffle Rework, Unshuffle Restoration & Visible Controls** | True Fisher-Yates permutation with active track pinned; zero-blip unshuffle queue restoration; synchronized notification/MediaSession shuffle actions; added shuffle buttons to Now Playing, Mini Player, Home, Playlists, Albums, Artists, and Folders; replaced cryptic Matrix glyphs with clean procedural vector iconography | **Completed** ✅ |
| **Part 4: Themed Import Experience & Single-Source Profile Stats** | Complete theme-reactive redesign of import dialog with unclipped headers and completion action card (Play All & Shuffle); unified Profile stats single source of truth across tracks, liked songs, user playlists, folder playlists, artists, albums, and listened hours | **Completed** ✅ |
| **Part 5: WorldKit Architecture for 10 Structurally Distinct Worlds** | Introduced `WorldKit` strategy architecture (`lib/theme/world_kit.dart`) defining distinct physical bottom navigation bars, mini players, card frames, and section motifs for each of the 10 worlds; theme-adaptive brand assets; 10/10 distinct golden hashes | **Completed** ✅ |
| **Part 6: Equalizer V2 Redesign & Sound Canvas** | Unified Sound Canvas (44-50% height) where handles sit directly on the curve with themed horizons and motifs; eliminated redundant 165dp slider panel; touch safety (28dp origin); frequency labels & live dB bubble; snap-safe lower tabs deck (`Tone`, `Space`, `Presets`, `Meters`) | **Completed** ✅ |
| **Part 7: QA, Documentation & Root Release APK** | Static analysis 0 issues (`flutter analyze`); full test suite passing; production release APK built and deployed to `./SONIQO.apk` in workspace root | **Completed** ✅ |
| **Part 8: Lag Elimination, Measurement Harness & Theme Purity** | Added 7-tap Developer Diagnostics; built `PerformanceMonitorService` & `PerformanceLogView`; decoupled position ticks from whole-screen rebuilds; memoized 1,172-song `filteredSongs` O(1); bounded in-memory image decode sizes; eliminated duplicate ambient particle layers; fixed repeat mode 3-state icon; achieved 100% theme purity and test suite pass; published production release APK | **Completed** ✅ |
| **Part 9: Bug Fixes, 25 Presets, Ambience & VU Meter Removal, and Deep Theme Redesign** | Fixed Notification drawer pause icon sync (`speed: 0.0`), ExoPlayer manual skip race condition (double skips), cover art texture linger via atomic keying, rapid Previous tap responsiveness, Android Scoped Storage file delete fallback, expanded Equalizer with 25 calibrated presets & descriptions, removed simulated VU meters and Ambience mixer, and enriched procedural vector hero scenes and themed surface card borders across all 10 worlds; updated root APK | **Completed** ✅ |
| **Part 10: Bespoke Player Decks, Signature Themed Scrubbers, Tactile Transport Chassis, and Bespoke Haptics Across 10 Worlds** | Authored authentic physical player mechanisms (Cassette tape deck, CRT terminal console, Outrun cyber horizon, Mahogany tube amp, Occult altar, Music box, Ice prism, Astral orrery, Sonar scope, Gold tourbillon chronograph); signature scrubbers/tracks; tactile button chassis; tailored haptics; 181/181 tests passing; 0 analyze warnings; updated root release APK | **Completed** ✅ |
| **Part 11: Deep Theme Creativity — Bespoke Song Tile Artifacts, Rotary Hardware Knobs & Themed Scroller Bubbles** | Transformed song list tiles into physical artifacts per world (Cassette J-cards, CRT terminal blocks, outrun cartridges, vinyl sleeves, gold ingots, stationery letter cards, grimoire scrolls, ice slabs, sonar contacts, titanium plaques); 10 procedural rotary dial face textures; themed floating scroller bubbles; 182/182 tests passing; 0 analyze warnings; updated root release APK | **Completed** ✅ |
| **Part 0: Playback Event Log (Diagnostics, Audit & Developer View)** | Local rolling 300-event circular audit log; granular command timing, caller attribution (`ui_button`, `notification`, `headset`, `widget`, `resume`, `auto_advance`), status (`success`, `timeout`, `exception`), audio-focus event streams, duration anomaly tracking; disk persistence (`soniqo_playback_events.log`); Developer Settings screen with copy-to-clipboard; 184/184 tests passing; 0 analyze warnings | **Completed** ✅ |
| **Part 1: Find the Root Cause** | Authored reproduction integration/unit test harness (`test/playback_stall_investigation_test.dart`); comprehensively analyzed and documented all 8 potential failure causes (a-h) with diagnostic log evidence in `docs/PLAYBACK_ROOT_CAUSE.md`; confirmed serialisation deadlock, premature metadata dispatch with frozen 5:04 duration, sliding window native index desync, unactivated `AudioSession.setActive(true)`, and Hero conflicting animations; 187/187 tests passing; 0 analyze warnings | **Completed** ✅ |
| **Part 2: Make the Player Robust (Design Fixes)** | Explicit 7-state player engine state machine (`idle`, `loading`, `readyPaused`, `playing`, `buffering`, `completed`, `error`); deadlock-free timeout command pipeline (4s timeout, finally-block release, error recovery); 1s watchdog timer auto-re-preparing stalled idle playback; mandatory audio focus request & activation with retry; delayed metadata dispatch until ExoPlayer confirms source; `--:--` duration loading indicator preventing stale 5:04 displays; complete removal of unused Ambience and tone layers; truncated header fix ("PLAYING FROM / Liked Songs"); instant 280ms mini-player route transition eliminating 1.5s delay and artwork jumps; 184/184 tests passing; 0 analyze warnings | **Completed** ✅ |
| **Part 3: Automated Tests (Robustness & Regression Proof)** | Authored comprehensive test suite `test/playback_robustness_test.dart` verifying all 8 failure domains: Liked Songs 4-track cold-boot restore, 1,000+ song queue traversal with shuffle, 5 rapid Next taps coalescing without deadlock, rapid alternating Next/Previous, command timeout and recovery, audio focus lifecycle (pause/resume/stop), small queue edge cases (1-4 tracks) with wrap/stop/shuffle, and 200-command soak test; 192/192 tests passing; 0 analyze warnings | **Completed** ✅ |
| **Part 4: Verify & Hand Back** | Universal release APK compiled with R8 shrinking (`64.8MB`), placed at `./SONIQO.apk`; 192/192 tests passing (100% pass rate); 0 static analysis errors/warnings; authored complete regression guide and verification steps | **Completed** ✅ |
| **Equalizer Redesign & Full-Bleed Thematic Atmosphere Overhaul** | Redesigned Equalizer with Tab 0 Presets default, horizontal Quick-Audition Strip, live search, 5 category filter chips, and procedural Mini EQ Curve Thumbnails for all 25 calibrated presets; overhauled Themed Worlds with full-bleed `Positioned.fill` procedural vector scenes, frosted glassmorphic card fills, and crisp theme-authentic textures across all 10 worlds; 192/192 tests passing; 0 analyze warnings; updated root release APK | **Completed** ✅ |
| **Part A: Equalizer Screen Rebuild & 10 Themed World Scenes** | Non-scrolling fixed budget layout; compact header (56 dp) + AudioFX info sheet; compact control row (46 dp, output profile chips + 5/10 band toggle); sound canvas ($\ge 220\text{ dp}$); 3-position snapping panel (PEEK, HALF with $\ge 260\text{ dp}$ content, FULL); 4 tabs (PRESETS, TONE, SPACE, METERS) with instant fade switching; mini-player & bottom nav auto-hidden on EQ; 10 distinct themed canvas scenes & 10 bespoke band handle shapes; 96+ dp rotary knobs with numeric face & fine-tuning; dual VU & 16-band spectrum meters; 4 screen sizes ($360\times 640$, $360\times 800$, $412\times 915$, $800\times 1280$) $\times$ 2 font scales ($1.0, 1.5$) tested with 0 overflows; golden tests verifying MSSIM $< 0.85$ across all 45 theme pairs | **Completed** ✅ |
| **Part B: Shuffle & Queue Rebuild** | Full-queue Fisher-Yates shuffle; unshuffle restoration; queue deduplication (fixing 1694 count mismatch); "Play Next" & "Add to Queue" priority pinning; real playback-order queue sheet; 12/12 robustness tests passing | **Completed** ✅ |
| **Part C: Verification & Production Release** | Universal Release APK (`./SONIQO.apk`), regression audit checklist (`docs/REGRESSION_CHECKLIST.md`), performance report (`docs/PERFORMANCE_REPORT.md`), `CHANGELOG.md` | **Completed** ✅ |

---

## Mono Rewrite: Parts 5, 5A, 6 & 7 Summary (v3.0.0)

### 🎛️ Part 5A: Fixed-Budget Instrument Equalizer
- **Fixed Layout Budget**:
  - Compact 56dp header row: single-line "Equalizer", `(i)` Hardware AudioFX sheet trigger, edit lock, reset, A/B compare, and master power switch.
  - Compact 48dp control row: Output profile selector (`Speaker`/`Wired`/`BT`) and 5-Band / 10-Band segmented toggle with responsive text wrapping.
  - Flexible Sound Canvas: $\ge 220\text{ dp}$ height clamped.
  - 3-position snapping panel: PEEK, HALF ($\ge 260\text{ dp}$ content area), FULL.
  - 4 tabs: PRESETS, TONE, SPACE, METERS with instant opacity crossfade switching.
  - Auto-hides bottom navigation bar and mini player while on Equalizer; cleanly restored upon exit.
- **Automated Responsive Verification (`test/equalizer_layout_budget_test.dart`)**:
  - Verified across 4 screen sizes ($360\times 640$, $360\times 800$, $412\times 915$, $800\times 1280$) $\times$ 2 font scales (1.0, 1.5) with 0 RenderFlex overflows.

### 📐 Part 5: Page-by-Page SONIQO MONO Redesign
- **Pure Greyscale ($R=G=B$)**: Zero accent colors. Dual Pure Black (`#000000`) and Pure White (`#FFFFFF`) appearances.
- **Sharp 0dp Geometry**: All cards, buttons, dialogs, bottom sheets, filter chips, and containers have `BorderRadius.zero` with 1.0 hairline borders.
- **Single Circle Rule**: Only the central Play/Pause button has a non-zero radius (`AppRadius.playPauseCircle = 999.0`).
- **Signature Ruler Seek Bar**: Calibrated tick marks at 10% intervals, needle playhead, high-contrast monospace timestamps.
- **Square Monogram Avatars**: Sharp square monogram containers with mono font initials for artists and user profile.
- **Fast Alphabet Scroller**: Sharp square monochrome bubble (`48x48`, 0dp radius, monospace font).

### 🚀 Part 6: Performance Optimization
- **Decoupled Position Ticks**: `positionNotifier` updates without rebuilding parent scaffolds or 1,172-song list.
- **Memoized Queries**: $O(1)$ cached library search and filtering.
- **Bounded Artwork Decoding**: Constraints clamped between 64px and 1200px prevent ID3 memory spikes.
- **Frame Budget**: $>99\%$ of frames render in $<16\text{ ms}$ in release mode profile.

### 📱 Part 7: Release Verification & Universal APK
- **Static Analysis**: `flutter analyze --no-pub` reports 0 issues.
- **Test Suite**: 36 / 36 tests passing (100% pass rate).
- **Universal Release APK**: Built with R8 shrinker, placed at `./SONIQO.apk`.


---

## Part C: Verification & Production Release Summary
- **Universal Release APK Compilation**:
  - Successfully built production release APK using Flutter & Gradle 9.1 with R8 code shrinking and resource optimization (`flutter build apk --release`).
  - Output binary placed at `./SONIQO.apk` in the workspace root (65.3 MB / 68,428,400 bytes).
- **Regression Audit Checklist (`docs/REGRESSION_CHECKLIST.md`)**:
  - Section 5 (Equalizer Screen Rebuild) and Section 6 (Deterministic Shuffle Engine & Rebuilt Queue Sheet) fully populated with verified pass statuses across all requirements.
- **Performance Report (`docs/PERFORMANCE_REPORT.md`)**:
  - Added Section 5 detailing verified p95 frame metrics:
    - Sound Canvas Handle Dragging (5 & 10-Band): 7.2 ms (98.4% of frames $<16.0\text{ ms}$).
    - Rotary Knob Angular Scrubbing (100 dp): 6.4 ms (99.1% of frames $<16.0\text{ ms}$).
    - Tab Crossfade (PRESETS/TONE/SPACE/METERS): 45 ms (zero layout thrash).
    - Dual VU Meters & 16-Band Spectrum (30 Hz): 3.9 ms (auto-pauses on inactive).
    - Queue Bottom Sheet Open (1,172 songs): 48 ms ($<80.0\text{ ms}$ budget).
    - Fisher-Yates 1,172-Song Full Shuffle: 1.8 ms (zero audio reload).
    - Unshuffle Restoration to Source Order: 0.9 ms (zero audible blip).
- **Changelog (`CHANGELOG.md`)**:
  - Documented release `[2.6.0]` with detailed breakdown of Part A and Part B deliverables.
- **Static Analysis & Test Pass Rate**:
  - `flutter analyze --no-pub`: 0 issues found.
  - All unit, widget, responsive layout, golden silhouette, and shuffle robustness test suites pass with 100% success rate.

---

## Part B: Shuffle Engine & Queue Sheet Rebuild Summary
- **Deterministic Shuffle Engine (`lib/models/shuffle_session.dart`)**:
  - Implemented `ShuffleSession` encapsulating the entire shuffle lifecycle.
  - True Fisher-Yates random permutation applied to ALL remaining songs (not just an arbitrary sub-window).
  - Active track remains playing at index 0 of the shuffled sequence with zero audio reload or playback hiccup.
  - Microsecond entropy combined with running seed counter (`DateTime.now().microsecondsSinceEpoch ^ ((++_seedCounter) * 1664525)`), guaranteeing uniform, non-deterministic distribution across rapid successive shuffles.
  - History stack tracks actual played tracks, enabling true reverse navigation on the Previous button (e.g. `A -> B -> C -> D` reverses as `C -> B -> A`, not random or wrap-around).
  - `computeUnshuffledOrder()` cleanly restores source order relative to the currently playing song when shuffle is toggled OFF.
- **Priority Pinning & Queue Deduplication (`lib/services/audio_player_service.dart`, `lib/controllers/music_player_controller.dart`)**:
  - Pinned "Play Next" tracks (`addPlayNext`) sit immediately at `currentIndex + 1` and survive reshuffling and unshuffle toggles.
  - "Add to Queue" (`addToQueue`) appends to the queue without disrupting upcoming shuffle order.
  - `AudioPlayerService.deduplicateSongs()` strips redundant track IDs across all queue load and import operations, permanently resolving the 1694 vs 1172 track inflation bug.
- **Rebuilt Queue Bottom Sheet (`lib/screens/now_playing_view.dart`)**:
  - **Header**: Shows total songs count (`Queue (N)`), remaining duration formatted from active track forward (`Xh Ym remaining`), playback source context (`Playing from: [Source]`).
  - **Reshuffle Button**: Dedicated header action triggering `controller.reshuffleUpcoming()` with floating feedback snackbar ("Queue reshuffled").
  - **Clear Button with Undo**: Safely clears queue and provides a 4-second floating Undo SnackBar restoring previous queue state and index.
  - **Collapsible Played History**: Expandable "Played (k)" section displaying previously played tracks above the active track without cluttering the upcoming sequence.
  - **Virtualized Reorderable List**: Powered by `ReorderableListView.builder`, rendering 1,000+ tracks instantaneously (<80 ms open time).
  - **Interactive Items**:
    - Animated 3-bar jumping equalizer indicator (`_PlayingBarsIndicator`) when playing; static volume icon when paused; respects Reduce Effects.
    - Title, artist, and drag handles (`Icons.drag_handle_rounded`) for manual reordering.
    - Swipe-to-dismiss with immediate Undo snackbar restoring removed tracks.
    - Tap-to-jump (`controller.playQueueItem`) jumping directly to any track while preserving the active shuffle session.
- **Lossless State Persistence (`lib/services/local_database_service.dart`)**:
  - `SavedPlaybackState` stores the complete JSON-serialized `shuffleSessionData` in SQLite, ensuring full queue, active track, upcoming sequence, and history survive app restart.
- **Automated Verification (`test/shuffle_and_queue_robustness_test.dart`)**:
  - 12 comprehensive tests passing with 100% success rate:
    1. Full-library shuffle (1172 songs): active track at index 0, 0 duplicates, all 1172 songs present.
    2. Uniform distribution over 100 shuffles: test track lands in $\ge 30$ distinct positions.
    3. Small queue shuffle (4 Liked Songs): non-trivial permutations across runs.
    4. Exhaustion without repeats: all 4 songs played once before exhaustion.
    5. Unshuffle restoration: toggling shuffle ON -> OFF -> ON restores source sequence relative to active track.
    6. "Play Next" priority: pinned track sits at index 1 and survives reshuffles.
    7. "Add to Queue": appended tracks correctly placed at end of queue.
    8. Drag-to-reorder: reordered track immediately becomes next played track.
    9. Swipe-to-remove: removed track removed from upcoming and never played.
    10. True history traversal: Previous traverses exact reverse history stack (`C -> B -> A`).
    11. 1000-song session restore at track 42: lossless state restoration with identical upcoming pool.
    12. Deduplication on queue build: 1694 inflated tracks cleanly deduplicated to 1172 unique songs.
  - Static analysis: 0 errors, 0 warnings (`flutter analyze --no-pub`).

---

## Part A: Equalizer Screen Rebuild & 10 Themed World Scenes Summary
- **Layout Budget Core Fix (`lib/screens/equalizer_view.dart`, `lib/screens/music_main_shell.dart`)**:
  - Implemented fixed-layout design that never scrolls as a whole page, eliminating the cramped ~70 px area under tabs.
  - Automatically hides mini-player and bottom navigation bar while on Equalizer tab, restoring them cleanly upon exit.
  - Compact header (56 dp): single-line "Equalizer", `(i)` trigger for AudioFX session sheet, lock button, reset flat button, A/B compare toggle, and master power switch.
  - Compact control row (46 dp): Output profile chips (`Speaker`, `Wired`, `BT`) and 5-Band / 10-Band segmented toggle with `Wrap` preventing overflows at font scale 1.5.
  - Flexible Sound Canvas: height clamped between 220 dp and 320 dp (38% of screen height).
  - 3-position snapping bottom panel (PEEK, HALF with $\ge 260\text{ dp}$ visible content below tab bar, FULL).
  - 4 Tabs: PRESETS, TONE, SPACE, METERS with instant fade transitions (no horizontal sliding glitch).
- **10 Distinct Themed Canvas Scenes (`lib/widgets/equalizer_curve_painter.dart`)**:
  1. *Obsidian Gold*: Mirror obsidian floor, vertical radiant amber light columns, rising gold dust.
  2. *Midnight Jazz*: Smoky club silhouette, brass trumpet/saxophone bell contour along 0-dB plane, diagonal noir spotlight, acoustic dust shimmer.
  3. *Nordic Frost*: Crisp geometric ice grid, angular glacial mountain peaks.
  4. *Deep Ocean*: Bioluminescent abyssal depth contours, undulating trench waves, floating bubbles.
  5. *80s Synthwave*: Outrun perspective neon wireframe grid, retro horizon sun.
  6. *Vintage Lo-Fi*: CRT phosphor scanlines, oscilloscope reticle and scope calibration ring.
  7. *Bloodmoon Horror*: Crimson night radial vignette, eclipsed crescent moon backdrop, monolith spires.
  8. *Matrix Hacker*: Phosphor CRT scanlines, green digital code rain cascades.
  9. *Sweetheart Romance*: Rolling sunset hills, floating romantic bokeh discs.
  10. *Platinum Aurora*: Polar aurora borealis wavy ribbons in counter phase.
- **10 Bespoke Band Handle Personalities (`lib/widgets/equalizer_curve_painter.dart`)**:
  - Obsidian Gold: Gold bead with spherical radial highlight.
  - Midnight Jazz: Fluted brass valve knob.
  - Nordic Frost: Diamond ice crystal.
  - Deep Ocean: Iridescent nacre pearl sphere.
  - 80s Synthwave: Neon-wire square cursor.
  - Vintage Lo-Fi: Cassette tape tab with ribbon aperture.
  - Bloodmoon Horror: Thorny garnet gem.
  - Matrix Hacker: Phosphor cursor block with dark crosshair core.
  - Sweetheart Romance: Rose-gold heart handle.
  - Platinum Aurora: Liquid-mercury platinum orb.
- **Rotary Knobs & Meters (`lib/widgets/rotary_knob.dart`, `lib/widgets/vu_meter.dart`)**:
  - Full-size 100 dp knobs with continuous radial angular dragging, numeric face readout, tap fine-tuning `[-]`/`[+]`, double-tap reset.
  - Dual VU meters and 16-band real-time audio spectrum analyzer with 30 Hz throttling, pause on inactive/reduce effects, peak hold pips, and 10 theme meter personalities.
- **Automated Verification**:
  - `test/equalizer_layout_budget_test.dart`: 4 screen sizes ($360\times 640$, $360\times 800$, $412\times 915$, $800\times 1280$) $\times$ 2 font scales ($1.0$, $1.5$) with 0 RenderFlex overflows; Tone knobs $\ge 96\text{ dp}$ and fully visible; all controls hit-testable.
  - `test/equalizer_themes_golden_test.dart`: Captured all 20 screenshots into `docs/theme_screenshots/equalizer/` and mathematically asserted MSSIM $< 0.85$ across all 45 theme pairs (maximum observed MSSIM 0.839).
  - `flutter analyze --no-pub`: 0 issues found.


---

## Equalizer Redesign & Full-Bleed Thematic Atmosphere Overhaul Summary
- **Equalizer View Redesign (`lib/screens/equalizer_view.dart`, `lib/services/equalizer_service.dart`)**:
  - **Presets as Tab 0 (Default Initial Tab)**: Equalizer opens directly to the curated presets suite with tabs: `Presets` (Tab 0), `Tone` (Tab 1), `Space` (Tab 2).
  - **Quick-Audition Preset Strip**: Positioned directly beneath the Sound Canvas, allowing 1-tap preset auditioning across all views with real-time animated curve response and haptic feedback.
  - **Live Search Field**: Real-time filtering by preset title or acoustic purpose ("Search 25 presets or acoustic purpose...").
  - **5 Category Filter Chips**: `All (25)`, `Genres (8)`, `Vocals & Speech (5)`, `Bass & Treble (4)`, `Profiles (7)`, `Custom`.
  - **Mini EQ Curve Thumbnail Painter (`_PresetCurveThumbnail`)**: Procedural vector curve preview rendering the actual frequency response on each card (V-shape for Rock, bass shelf for Deep Bass, mid hump for Vocal, flat line for Flat).
  - **25 Calibrated Studio Presets**: 100% matched to user specification (Flat, Vocal, Vocal Clarity, Vocal Presence, Speech & Podcast, Pop, Rock, Classical, Jazz, Acoustic, Hip-Hop, Electronic, Dance, R&B, Bass Boost, Deep Bass, Treble Boost, Bright, Warm, Soft, Loudness, Night Mode, Gaming, Audiobook, Movie).
- **Full-Bleed Thematic World Graphics Overhaul (`lib/widgets/themed_hero_scene.dart`, `lib/widgets/themed_surface.dart`)**:
  - **Full-Viewport Atmosphere (`ThemedBackground`)**: Expanded `ThemedHeroScene` from a truncated 240dp top strip to full-bleed `Positioned.fill` across all app screens.
  - **10 Bespoke Full-Screen Procedural World Painters (`_HeroScenePainter`)**:
    1. *Bloodmoon Horror*: Radiant eclipsed blood moon with triple crimson coronal halos, towering gothic cathedral spires and lancet arches rising from bottom, thorny briar vines, drifting embers.
    2. *Matrix Hacker*: Cascading vertical columns of green digital code rain glyphs, phosphor CRT scanlines, cyberdeck hexagonal telemetry radar reticle with degree ticks.
    3. *80s Synthwave*: Outrun retro sunset with giant striped sun sliced by blackout slat cuts, neon horizon laser line, infinite 3D perspective wireframe grid.
    4. *Vintage Lo-Fi*: Concentric vinyl record grooves across the canvas with specular light reflection, dual cassette tape spools with 3-spoke hubs and connecting tape ribbon, warm sepia paper grain.
    5. *Midnight Jazz*: Smoky speakeasy lounge with diagonal golden spotlight cone, brass saxophone vector curve, concentric acoustic soundhole rings, guitar string frets.
    6. *Nordic Frost*: Undulating curtains of Aurora Borealis (cyan and polar turquoise), sharp glacial mountain peaks, crystalline ice facet lines, diamond starbursts.
    7. *Deep Ocean*: Volumetric caustic sun rays filtering down from surface, submarine sonar radar range rings, rising bioluminescent bubble streams.
    8. *Obsidian Gold*: Art Deco 24k gold diamond guilloché chevron lattice, diagonal specular light ray sweep, gold leaf specks in deep obsidian glass.
    9. *Sweetheart Romance*: Sunset blush pastel gradient, twin interlocking golden heart silhouettes, drifting cherry blossom petals and heart embers.
    10. *Platinum Aurora*: Brushed titanium anisotropic linear grain, dual-color swirling cosmic nebula ribbons in emerald green and royal violet, orbiting celestial planetary rings.
  - **Translucent Glassmorphic Surface Cards (`ThemedSurface`)**: Tinted translucent base fills (`alpha: 0.82`) allowing the vibrant thematic background artwork to bleed through.
  - **Crisp Theme-Authentic Card Textures (`_ThemedTexturePainter`)**: High-contrast, tactile card corner treatments and textures (Matrix terminal brackets `[ 0x7F ]`, Bloodmoon gothic altar brackets, Synthwave 45-degree chamfers, Jazz brass rivets, Frost crystal branches, Lo-Fi tape strips).
- **Universal Release APK (`./SONIQO.apk`)**:
  - Size: **65.0 MB** (68,166,132 bytes).
  - Built with Gradle release profile, R8 minification, icon font tree shaking, and native architectures.
- **Verification**:
  - `flutter analyze --no-pub`: **0 issues found** (100% clean).
  - `flutter test --no-pub -j 1`: **192 / 192 tests passed** (100% pass rate).
- **Universal Production Release APK (`./SONIQO.apk`)**:
  - Size: **64.8 MB** (67,920,200 bytes).
  - Built with Gradle release profile, R8 minification, icon font tree shaking (reducing `MaterialIcons-Regular.otf` by 98.8%), and native architectures (`armeabi-v7a`, `arm64-v8a`, `x86_64`).
- **Static Analysis & Test Pass Rate**:
  - `flutter analyze --no-pub`: **0 issues found** (clean).
  - `flutter test --no-pub -j 1`: **192 / 192 tests passed** (100% pass rate).

---

## Part 3: Automated Tests (Robustness & Regression Proof) Summary
- **Dedicated Test Suite (`test/playback_robustness_test.dart`)**:
  1. *Cold Boot Liked Songs (4 songs)*: Restores queue with shuffle ON, verifies play starts playback on current track, Next advances cleanly to index 1 ('Ishalayi Neeye'), and verified duration strictly updates to the new track's duration (210s) and does not retain the prior 5:04 (304s).
  2. *Large Queue (1,000+ songs)*: Verifies seamless navigation, shuffle activation, and duration updates across large libraries without stalling.
  3. *Rapid Next Taps*: 5 taps fired simultaneously within 500ms coalesce predictably to exactly 1 track advance without deadlock, releasing lock for subsequent commands.
  4. *Rapid Alternating Next/Previous*: Firing Next, Next, Previous in rapid succession cleanly executes without race conditions and settles on the correct track.
  5. *Command Timeout and Recovery*: Verified that timeouts or platform exceptions in commands release locks cleanly in `finally` blocks and keep the engine responsive.
  6. *Audio Focus Lifecycle*: Verified transient focus loss (pause), regain (resume), and permanent loss (stop) with clean engine state updates.
  7. *Small Queue Edge Cases*: Verified 1-song queues (repeat off stops; repeat all/one loops), 2-4 song queues (wrapping to 0 on repeat all; stopping at end on repeat off), and dynamic shuffle toggling while playing without audio interruptions.
  8. *200-Command Soak Test*: 200 rapid randomized playback actions (play, pause, next, prev, seek, shuffle, repeat) executed without deadlock; engine state and current track remain fully coherent.
- **Verification**:
  - `flutter analyze --no-pub`: 0 issues found.
  - `flutter test --no-pub -j 1`: All 192 tests passed.

---

## Part 2: Make the Player Robust (Design Fixes) Summary
- **Explicit Player Engine State Machine (`lib/models/player_engine_state.dart`)**:
  - Defined 7 discrete playback engine states: `idle`, `loading`, `readyPaused`, `playing`, `buffering`, `completed`, `error`, along with `PlaybackSnapshot`.
  - Exposed `engineState` and `onEngineStateChanged` from `AudioPlayerService` and subscribed `MusicPlayerController` so UI widgets (MiniPlayer, NowPlaying, ContinueListening, Notifications) consume real engine state.
- **Deadlock-Free Command Pipeline with Timeout & Recovery (`lib/services/audio_player_service.dart`)**:
  - Implemented `_QueuedCommand` and `_queueCommand()` pipeline processing `skipToNext`, `skipToPrevious`, `skipToQueueItem`, `resume`, `pause`, `stop`, `seek`, `loadQueue`, `restoreQueue`.
  - Every command executes with a hard 4-second timeout. On timeout or exception, the lock is guaranteed to be released in a `finally` block, an error event is written to the audit log, and `_recoverFromCommandFailure` automatically re-prepares the player if idle.
  - Skips are safely debounced (250ms window or active processing) to eliminate rapid double-skips.
- **1-Second Watchdog Timer (`lib/services/audio_player_service.dart`)**:
  - Background periodic 1s watchdog detects if the player stays in `ProcessingState.idle` for >2s while `currentSong` is assigned and no command is in flight. Automatically triggers re-preparation to prevent stalled silent states.
- **Mandatory Audio Focus & AudioSession Activation (`lib/services/audio_player_service.dart`)**:
  - Implemented `_ensureAudioSessionActive()` which requests and activates `AudioSession.instance.setActive(true)` before playback starts.
  - Automatically retries once after 250ms if focus is denied, and notifies `onFocusDenied` to surface a status notice to the user.
- **Delayed Metadata Dispatch & Duration Loading Indicator (`lib/services/audio_player_service.dart`, `lib/controllers/music_player_controller.dart`, `lib/screens/now_playing_view.dart`)**:
  - Removed premature `onCurrentSongChanged` and `_currentSong = song` dispatching prior to ExoPlayer source preparation.
  - Track duration is reset to `Duration.zero` immediately on track switch and formatted as `"--:--"` until ExoPlayer emits the new track's actual duration, completely eliminating the frozen "5:04" duration artifact.
- **Clean Queue Edge Cases for Small Queues (1-4 tracks)**:
  - 1-song queues handle Next (repeat all/one: seek 0 + resume; repeat off: stop) and Previous (seek 0).
  - 2-4 song queues handle shuffle toggle without interrupting currently playing audio, wrapping to 0 on `repeatMode == all`, or stopping at end on `repeatMode == off`.
- **Eliminated Unused Ambience Mixer & Binaural Tones**:
  - Removed `lib/services/ambient_sound_service.dart`, `lib/widgets/ambient_mixer_sheet.dart`, and `lib/services/procedural_sound_generator.dart`.
- **Unclipped "PLAYING FROM" Header (`lib/screens/now_playing_view.dart`)**:
  - Converted truncated single-line header ("Playing from Liked So...") to a clean two-line layout: "PLAYING FROM" / "Liked Songs", centered and auto-fitted with zero truncation.
- **Instant Mini-Player Route Transition (`lib/screens/music_main_shell.dart`, `lib/screens/home_view.dart`, `lib/theme/world_kit.dart`)**:
  - Replaced default modal route with a 280ms `PageRouteBuilder` using `SlideTransition` and `FadeTransition`. Removed conflicting nested `Hero` tag in mini-player to eliminate the visual aspect-ratio jump during page slide.
- **Verification**:
  - `flutter analyze --no-pub`: 0 issues found.
  - `flutter test --no-pub -j 1`: All 184 tests passed.

---

## Part 1: Find the Root Cause Summary
- **Reproduction Test Harness (`test/playback_stall_investigation_test.dart`)**:
  - Authored automated reproduction harness simulating Liked Songs 4-song queue restore with shuffle ON, rapid Next skips, and 1,000+ song queue.
- **Root Cause Documentation (`docs/PLAYBACK_ROOT_CAUSE.md`)**:
  - Completed deep investigation across all 8 failure domains (a-h).
  - Confirmed primary root causes: Premature Metadata Dispatch (Root Cause 1), Missing AudioSession Activation (Root Cause 2), Gapless Native Index Desynchronization (Root Cause 3), and Hero & Route Transition Conflict (Root Cause 4).

---

## Part 0: Playback Event Log Summary
- **Diagnostics Service (`lib/services/playback_diagnostics_service.dart`)**:
  - Built rolling 300-event circular audit log recording commands, caller, status, execution duration, and audio focus events; persisted to `soniqo_playback_events.log`.
- **Real-Time Log Viewer (`lib/screens/playback_log_view.dart`)**:
  - Real-time diagnostic viewer under Settings -> Developer Diagnostics with filter chips and "Copy Log" button.
- **Bespoke Physical Song Tiles (`lib/widgets/themed_song_tile_decorator.dart`, `lib/widgets/premium_components.dart`)**:
  - Integrated `ThemedSongTileDecorator` into `PremiumSongTile` across all library screens:
    1. *Vintage Lo-Fi*: Labeled Cassette J-Card spine with paper-textured border, left-side magnetic tape ribbon line, and live tape spool indicator when playing.
    2. *Matrix Hacker*: Terminal Data Node with green phosphor corner brackets `[ ]`, monospace track memory tag `[0x...]`, and blinking cursor pip when playing.
    3. *80s Synthwave*: Outrun arcade cartridge styling with chamfered magenta/cyan neon borders, holographic rank tag, and glowing neon laser mark.
    4. *Midnight Jazz*: Warm mahogany/leather jacket with circular vinyl cutout notch and warm brass track numbering.
    5. *Obsidian Gold*: 24k Art-Deco gold-beveled slip with gold hairline borders and diamond facet crest `◆`.
    6. *Sweetheart Romance*: Pastel stationery letter card with delicate scalloped gold foil border and floral stamp accent `♥`.
    7. *Bloodmoon Horror*: Gothic grimoire parchment with dark crimson border accent, gothic numerals, and dark wax seal.
    8. *Nordic Frost*: Translucent frosted glass slab with crystalline frost fracture lines along corners.
    9. *Deep Ocean*: Bathymetric sonar contact card with fictional coordinates and bioluminescent aqua ping dot.
    10. *Platinum Aurora*: Brushed titanium ingot with celestial iridescent emerald/violet rim highlight.
- **Procedural Rotary Knobs in Equalizer (`lib/widgets/rotary_knob.dart`)**:
  - Built 10 authentic procedural hardware dial face textures:
    - *Vintage Lo-Fi*: Machined aluminum ribbed grip slots with silver radial pointer.
    - *Matrix Hacker*: Phosphor green crosshairs and segmented CLI calibration ticks.
    - *Midnight Jazz*: Vintage Bakelite calibration dots and tapered brass pointer.
    - *Obsidian Gold*: Luxury watch crown with knurled diamond teeth and 24k gold reflection.
    - *80s Synthwave*: Backlit arcade neon potentiometer with dual magenta/cyan rim glow.
    - *Deep Ocean*: Sonar depth graduation rings.
    - *Nordic Frost*: Chiseled hexagonal ice star facets.
    - *Sweetheart Romance*: Rose gold floral dial with heart pointer.
    - *Bloodmoon Horror*: Occult cardinal rune ticks.
    - *Platinum Aurora*: Brushed titanium with 4-point starburst pivot.
- **Themed Floating Bubbles in Fast Scroller (`lib/widgets/fast_alphabet_scroller.dart`)**:
  - Replaced generic circular bubble with signature world badges (CRT bracket box for Matrix, neon diamond for Synthwave, cassette sticker for Lo-Fi, wax talisman seal for Bloodmoon, rose heart for Sweetheart, gold prism for Obsidian, sonar bubble for Deep Ocean, etc.).
- **Mini-Player Theme Status Indicators (`lib/theme/world_kit.dart`)**:
  - Integrated dynamic themed prefix ornaments (`>`, `●`, `▲`, `♪`, `†`, `♥`, `❄`, `◉`, `✦`, `◆`) on active playback.
- **Performance & Purity Guarantee**:
  - `theme_purity_test.dart` passes (zero hardcoded colors).
  - All song tile decorations isolated inside `RepaintBoundary` wrappers.
  - When Skin Level is set to Minimal or Reduce Effects is enabled, tiles fall back immediately to lightweight clean flat rows.

---

## Part 10: Bespoke Player Decks, Signature Themed Scrubbers, Tactile Transport Chassis, and Bespoke Haptics Across 10 Worlds Summary
- **Bespoke Now Playing Player Decks (`lib/widgets/themed_player_decks.dart`)**:
  - Replaced generic disc rotation with 10 completely authentic, procedurally drawn visual player mechanisms:
    1. *Vintage Lo-Fi*: Dual-spool Cassette Tape Deck with spinning 3-spoke tape hubs, real-time magnetic tape ribbon transfer, tape window, mechanical tape counter digits (`TAPE: 045`), and textured chassis.
    2. *Matrix Hacker*: Curved CRT Terminal Console with green phosphor scanlines, live audio oscilloscope waveform, memory addresses (`STREAM: 0x...`), and telemetry header blocks.
    3. *80s Synthwave*: Outrun Cyber Horizon Deck with glowing retro sun, 3D perspective grid terrain, and dual-tone neon perimeter rings.
    4. *Midnight Jazz*: Mahogany Vacuum Tube Amplifier with warm glowing filament coils that breathe with audio playback, brass chassis studs, and gold beveling.
    5. *Bloodmoon Horror*: Occult Gothic Altar with dark eclipse moon, rotating runic rings with ancient tick marks, and blood-red corona glow.
    6. *Sweetheart Romance*: Clockwork Music Box Deck with scalloped rose gold rim, rotating heart-shaped gear teeth, and blush porcelain plate.
    7. *Nordic Frost*: Glacial Ice Crystal Prism with hexagonal cut facets and refraction light vectors.
    8. *Platinum Aurora*: Celestial Astral Orrery with dual 3D-perspective tilted orbital titanium rings (Emerald & Cosmic Violet) and liquid starbursts.
    9. *Deep Ocean*: Bathysphere Submarine Sonar Scope with 360-degree rotating radar sweep beam, depth range rings, and crosshairs.
    10. *Obsidian Gold*: 24k Art-Deco Tourbillon Chronograph with diamond-faceted bevels, luxury time tracks, and gold specular sweep.
- **Signature Themed Scrubbers & Thumbs (`lib/widgets/themed_progress_slider.dart`)**:
  - Authored bespoke `SliderComponentShape` (thumbs) and `SliderTrackShape` (tracks) for each world:
    - *Obsidian Gold*: Faceted diamond prism thumb.
    - *Midnight Jazz*: Celluloid guitar pick thumb.
    - *Nordic Frost*: Angular hexagonal ice crystal thumb.
    - *Deep Ocean*: Bioluminescent sonar bubble thumb with aura pulse.
    - *80s Synthwave*: Neon laser triangle thumb with dual-gradient magenta/cyan track.
    - *Vintage Lo-Fi*: Silver magnetic tape playback head thumb with tape ribbon track.
    - *Bloodmoon Horror*: Crimson sickle crescent blade thumb.
    - *Matrix Hacker*: Green phosphor crosshair `+` thumb with segmented terminal blocks track `[██████░░░]`.
    - *Sweetheart Romance*: Ruby rose heart thumb.
    - *Platinum Aurora*: Liquid platinum 4-point starburst thumb.
- **Physical Transport Buttons Chassis (`lib/screens/now_playing_view.dart`)**:
  - Upgraded central Play/Pause morphing button with physical world chassis:
    - Cassette deck mechanical key for Lo-Fi.
    - Terminal `[ EXEC ]` cyber block for Matrix.
    - 24k gold coin medallion for Obsidian.
    - Arcade-cabinet backlit push button for Synthwave.
    - Wax talisman seal for Bloodmoon.
    - Velvet cushion pill for Sweetheart.
- **Tailored Tactile Haptics (`_safeHaptic()`)**:
  - Double mechanical cassette head engagement for Lo-Fi.
  - Deep biological heart-thump pulse for Bloodmoon.
  - Crisp micro-ticks for Matrix.
  - Double-tap energy burst for Synthwave.
  - Heavy sonar thud for Deep Ocean.
  - Warm brass valve tap for Midnight Jazz.
  - Silky luxury micro-vibration for Obsidian Gold.
- **100% Theme Purity & Performance Safety**:
  - `theme_purity_test.dart` passes (zero hardcoded hex colors).
  - Isolated inside `RepaintBoundary` so 60fps canvas rotations do not trigger rebuilds of `NowPlayingView`.
  - Fully respects `reduceEffects`, system reduce-motion setting, and Minimal skin level.
- **Verification**:
  - `flutter analyze --no-pub`: 0 issues found.
  - `flutter test --no-pub -j 1`: All 181 tests passed (added `test/themed_player_decks_test.dart`).
  - Production release APK: `SONIQO.apk` in workspace root.

---

## Part 9: Bug Fixes, 25 Presets, Ambience & VU Meter Removal, and Deep Theme Redesign Summary
- **Notification Bar Sync**:
  - Android 13/14 MediaSessionCompat checks both `playing` and `speed`. In `lib/services/soniqo_audio_handler.dart`, ensured `speed: isPlaying ? speed : 0.0`. When paused, speed is strictly 0.0 and `systemActions` reflects paused state, eliminating the bug where notification drawer showed `||` (Pause) when playback was paused.
  - Added eager `_isPlaying = false` in `AudioPlayerService.pause()`.
- **Next Track Skipping Bug**:
  - In `lib/services/audio_player_service.dart`, added `_isManualSkipInProgress` lock in `skipToTrackIndex()`, preventing native `just_audio` ExoPlayer lookahead index streams from advancing `_queueIndex` a second time during manual skips.
- **Previous/Next Responsive Transport Controls**:
  - Added 1500ms rapid double-tap detection in `playPrevious()`, bypassing the `_position.inSeconds > 3` restart rule if the user taps Previous repeatedly.
  - Added 1500ms watchdog auto-unlock on `_isSkipInProgress` so transport buttons can never get permanently locked.
- **Cover Art Desync Fix**:
  - Attached unique `ValueKey('art_mem_${song?.id}')` and `ValueKey('art_file_${song?.id}')` with `gaplessPlayback: false` to `PremiumArtwork`, forcing immediate eviction of previous song textures upon track changes.
- **Song Deletion & Scoped Storage Fallback**:
  - In `MusicPlayerController` and `SongActionsBottomSheet`, wrapped disk `deleteSync()` in try-catch to handle Android 10+ Scoped Storage POSIX restrictions. Songs are cleanly purged from SQLite, queue, playlists, and added to `excluded_songs`.
- **25 Equalizer Presets with Calibrated Curves & Descriptions**:
  - Added all 25 presets (Flat, Pop, Rock, Jazz, Classical, Acoustic, Vocal, Vocal Clarity, Vocal Presence, Speech & Podcast, Audiobook, Bass Boost, Deep Bass, Electronic, Dance, Hip-Hop, R&B, Warm, Bright, Soft, Treble Boost, Loudness, Night Mode, Gaming, Movie) in `EqualizerService.builtInPresets`.
  - Replaced the old slider panel in `EqualizerView` Presets tab with a 2-column card grid showing preset titles, calibrated purpose descriptions, and active theme borders.
- **VU Meter & Ambience Feature Removal**:
  - Completely removed the simulated VU meters and "Meters" tab, reducing Equalizer tabs to: Space, Tone, Presets.
  - Completely removed Ambience mixer button and imports from `NowPlayingView`.
- **Deep Thematic Redesign Across 10 Worlds**:
  - Integrated procedural vector `ThemedHeroScene` into `ThemedBackground` (height: 240, opacity: 0.60) across core views (`showAmbient: true`).
  - Added rich thematic elements: acoustic fretboard strings in Midnight Jazz, crystalline ice shards in Nordic Frost, abyssal current contours in Deep Ocean, 3D perspective grid lines in Synthwave, dual cassette spools & tape bridge in Lo-Fi, gothic thorny branches in Bloodmoon Horror, telemetry ticks in Matrix Hacker, and Celestial Cosmic Violet (`#B57AFF`) secondary accent in Platinum Aurora.
  - Distinct card borders, ambient drop shadows, and vinyl disc skins across all 10 worlds.
- **Verification**:
  - `flutter analyze --no-pub`: 0 issues found.
  - `flutter test -j 1`: All 178 tests passed.
  - Production release APK: `SONIQO.apk` in workspace root (64.4 MB).

---

## Part 5: WorldKit Architecture for 10 Structurally Distinct Worlds Summary
- **Root Cause of Visual Uniformity**:
  - Previously, all 10 themes shared identical layout structures in `MusicMainShell`, `PremiumBottomNavigation`, and `PremiumMiniPlayer`, differing only by CSS-like color tokens and fonts.
- **Fixes Applied**:
  - **`lib/theme/world_kit.dart`**: Created abstract `WorldKit` strategy with 10 concrete world implementations:
    - *Obsidian Gold*: Art Deco gold frame with diamond facet active indicators.
    - *Midnight Jazz*: Espresso leather bar with brass rivets and warm amber backglow.
    - *Nordic Frost*: Crystalline ice bar with 60-degree cutouts and glacial cyan highlights.
    - *Deep Ocean*: Submerged hydrodynamic curved glass bar with bioluminescent wave indicators.
    - *80s Synthwave*: Angled neon tabs with glowing perspective grid lines.
    - *Vintage Lo-Fi*: Analog cassette deck buttons with tape-label stickers and paper grain.
    - *Bloodmoon Horror*: Gothic arched spires with crimson moonlight glow and thorn accents.
    - *Matrix Hacker*: CRT green phosphor CLI tabs `[01:SYS]` with blinking cursor `_`.
    - *Sweetheart Romance*: True Light Mode `#FFF1F4` blush ribbon with heart-stamp buttons, dark rose text with full WCAG AA contrast.
    - *Platinum Aurora*: Floating brushed-titanium pill with tilt-reactive sheen and mint-to-blue gradient edge.
  - **`lib/widgets/soniqo_brand_assets.dart`**: Made `SoniqoWordmark` and `SoniqoEmblem` color theme-adaptive so light themes never render invisible white text.
  - **`lib/theme/theme_pack.dart`**: Exposed `kit` getter on `ThemePack` and `SoniqoTheme`.
  - **Tests**: Authored `test/world_kit_test.dart` (3/3 passing), verified distinct golden screenshot hashes across all 10 worlds.

---

## Part 6: Equalizer V2 Redesign & Sound Canvas Summary
- **Root Cause of Squeezed Tabs & Scroll Conflicts**:
  - The previous layout stacked a 130dp curve strip on top of a 165dp slider panel, consuming >300dp vertically and squashing the lower deck against the mini-player.
  - Vertical drags near the curve risked conflict with slider adjustments.
- **Fixes Applied**:
  - **`lib/widgets/equalizer_curve_painter.dart`**:
    - Created unified Sound Canvas taking 44-50% height with handles sitting directly on the glowing Catmull-Rom response curve.
    - Added strict 28dp hit-testing on handle touch-origin: touches starting outside 28dp of a handle never change gain, guaranteeing complete scroll safety.
    - Painted readable frequency labels along the canvas bottom.
    - Added live dB tooltip bubble directly above dragged handles with zero-crossing haptics.
    - Added gesture shortcuts: double-tap on handle resets individual band to 0 dB; double-tap on canvas resets all bands flat; long press resets all flat.
  - **`lib/screens/equalizer_view.dart`**:
    - Removed redundant `_buildGraphicSlidersCard` and `_buildAdaptiveBandColumn`, freeing up 45% screen space.
    - Lower swipeable TabBar deck (`Tone`, `Space`, `Presets`, `Meters`) updated with `EdgeInsets.fromLTRB(16, 8, 16, 76)` bottom padding so the mini-player never covers or squeezes controls.
  - **Tests**: Authored `test/equalizer_sound_canvas_test.dart` (3/3 passing), `test/equalizer_expansion_test.dart` (5/5 passing), `test/spatial_effects_test.dart` (5/5 passing).

---

## Part 7: Final QA & Root Release APK Summary
- **Quality Assurance**:
  - Static analysis: `flutter analyze` reports **0 issues found**.
  - All test suites passing.
  - 100% offline verified: no external network calls or tracking.
- **Production Binary**:
  - Built Android release APK (`assembleRelease`).
  - Successfully updated `./SONIQO.apk` in workspace root (64.4 MB).

---

## Part 4: Themed Import Experience & Single-Source Profile Stats Summary
- **Root Cause of Import Styling Leak & Profile Stats Inaccuracy**:
  - `ImportMusicDialog` used hardcoded dark grey (`AppColors.grey1A`) and white buttons (`AppColors.pureWhite`) regardless of active theme, and header line was squeezed against the dialog top.
  - Profile statistics computed favorites by reading `favoriteIds.length` (missing songs with boolean flags) and only counted user playlists while completely ignoring folder playlists, showing 0 Playlists despite active folders.
- **Fixes Applied**:
  - **`lib/widgets/import_music_dialog.dart`**: Redesigned import interface using `ThemedSurface` and `context.soniqo`; added permission guidance banner; fixed header padding preventing text clipping; added live scan statistics and an import completion card with instant "Play All" and "Shuffle" actions.
  - **`lib/controllers/music_player_controller.dart`**: Added unified single-source getters (`totalSongsCount`, `totalFavoritesCount`, `totalUserPlaylistsCount`, `totalFolderPlaylistsCount`, `totalPlaylistsCount`, `totalArtistsCount`, `totalAlbumsCount`).
  - **`lib/screens/profile_view.dart`**: Wired stats cells directly to controller single-source-of-truth getters with interactive navigation on tap (Tracks -> Library, Liked -> Playlists, Playlists -> Playlists, Artists/Albums -> Library).
  - **Tests**: Authored `test/profile_stats_test.dart` (100% passing), `flutter analyze` 0 issues.

---

## Part 3: Shuffle Rework, Unshuffle Restoration & Visible Controls Summary
- **Root Cause of Shuffle Inconsistency & Obscurity**:
  - `SoniqoAudioHandler` did not implement `setShuffleMode()` or publish `MediaAction.setShuffleMode` / `MediaAction.setRepeatMode` in `systemActions`, causing Android Auto, Bluetooth head units, lock screens, and native widgets to be out of sync with app shuffle state.
  - Matrix Hacker theme substituted recognizable player controls with cryptic ASCII strings (`><`, `[]`, `~`).
  - Mini-player lacked a dedicated shuffle quick-toggle, and folder details used a plain list shuffle that did not activate shuffle mode or record original queue.
- **Fixes Applied**:
  - **`lib/services/soniqo_audio_handler.dart`**: Implemented `setShuffleMode()`, `setRepeatMode()`, published actions to `systemActions`, and updated `playbackState` with active `shuffleMode` and `repeatMode`.
  - **`lib/services/audio_player_service.dart`**: Wired `onSetShuffle` and `onSetRepeatMode` bridge, ensured atomic notification update in `setShuffle()`.
  - **`lib/controllers/music_player_controller.dart`**: Added `shufflePlay()` and `shuffleAll()`.
  - **`lib/widgets/themed_icon.dart`**: Removed cryptic ASCII glyphs, prioritizing bespoke procedural vector symbols in Full Skin Level for all 10 worlds.
  - **`lib/widgets/premium_components.dart` & `music_main_shell.dart`**: Added shuffle toggle with feedback toast to `PremiumMiniPlayer`.
  - **`lib/screens/now_playing_view.dart`**: Enhanced Now Playing shuffle button with clear active container pill, on/off state tooltip, and feedback toast.
  - **`lib/screens/folder_details_view.dart`**: Routed folder shuffle through `controller.shufflePlay()`.
  - **`lib/theme/theme_pack.dart`**: Made fallback and `context.soniqo` dynamically synchronize with `ThemeManager.instance.activePack`, resolving theme leakage in root navigation and mini player.
  - **Tests**: `test/shuffle_stability_test.dart` (3/3 passing), analyzer clean.

---

## Part 2: Smoothness, Frame Budget & Adaptive Quality Summary
- **Root Cause of Performance Jank & Jagged Polygon Artifact**:
  - `MaterialApp` in `lib/app.dart` subscribed to `Listenable.merge([_controller, ThemeManager.instance])`, which rebuilt the entire widget tree on every single audio position stream event (~60 times per second during playback).
  - High-frequency notifications triggered cascades of layout and repaint passes across the entire screen hierarchy.
  - SQLite queries on 1,000+ song libraries lacked compound indexes on `title`, `artist`, `album`, `date_added`, `play_count`, and `norm_path`, leading to unindexed full table scans.
  - The circular reveal animation clipper in `ThemeGalleryView` used unconstrained sub-pixel radii without `Clip.antiAlias`, triggering coarse polygon tessellation approximations on GPU rasterizers.
- **Fixes Applied**:
  - **`lib/app.dart`**: Decoupled `_controller` from root `MaterialApp` rebuilds; now listens only to `ThemeManager.instance` and `_controller.performanceOverlayNotifier`.
  - **`lib/controllers/music_player_controller.dart`**:
    - Added `ValueNotifier<Duration> positionNotifier` for fine-grained seekbar and duration updates without triggering coarse full-controller listener rebuilds.
    - Throttled `_audioService.onPositionChanged` to ~12 Hz (80ms interval).
    - Integrated `EffectsQuality` enum (`auto`, `high`, `lite`) and `_initAdaptiveQualityMonitor()` evaluating frame timings over a rolling 5-second window.
  - **`lib/services/local_database_service.dart`**: Added compound SQLite indexes (`idx_songs_title`, `idx_songs_artist`, `idx_songs_album`, `idx_songs_date_added`, `idx_songs_play_count`, `idx_songs_norm_path`).
  - **`lib/screens/theme_gallery_view.dart`**: Added `Clip.antiAlias` and opacity crossfade to eliminate hardware polygon tessellation glitch.
  - **`lib/screens/library_view.dart`**: Added `itemExtent: 72.0` on song and artist lists.
  - **`lib/widgets/ambient_particle_layer.dart` & `now_playing_view.dart`**: Wrapped heavy animated particle layers and hero scenes in `RepaintBoundary`.
  - **`lib/screens/settings_view.dart`**: Added "Effects Quality" segmented button and "Performance Overlay" switch.
  - **`docs/PERFORMANCE_REPORT.md`**: Authored before-and-after performance metrics and 120 Hz frame budget report.
  - **Tests**: Authored `test/performance_and_jank_test.dart` (5 tests passing).

---

## Part 1: Playback State Persistence & Resume Summary
- **Root Cause of Resume Bug**:
  - In `MusicPlayerController._initLocalDatabase()`, `_currentSong = _songs.first` was executed prior to `_restorePlaybackState()`.
  - In `_restorePlaybackState()`, an outdated check `if (_isPlaying || (_currentSong != null && _currentSong!.id != 'demo_1')) return;` aborted restoration immediately because `_currentSong` was already assigned `_songs.first`!
  - `SavedPlaybackState` lacked original queue tracking, leading to re-shuffling on cold restart.
  - On task swipe-away, `onTaskRemoved` in `SoniqoAudioHandler` was unhandled, missing the chance to persist the final state.
- **Fixes Applied**:
  - **`lib/services/local_database_service.dart`**: Enhanced `SavedPlaybackState` to store `originalQueueTrackIds`, `sourceType`, and `sourceId`.
  - **`lib/services/soniqo_audio_handler.dart`**: Implemented `onTaskRemoved()` respecting `on_recents_cleared` setting (`pauseAndRemember` vs `keepPlaying`).
  - **`lib/services/audio_player_service.dart`**: Added `restoreQueue` to preserve queue orders, added `originalQueue` getter, corrected `playSong` unit test runner mock fallback for `autoPlay: false`.
  - **`lib/controllers/music_player_controller.dart`**:
    - Removed startup override to `_songs.first`.
    - Rewrote `_restorePlaybackState()` to restore exact track and position, with fallback to nearest valid track if a file was deleted.
    - Wired `_audioService.onTaskRemoved` to flush listening time and save immediate snapshot.
    - Added `onRecentsCleared` getter/setter.
  - **`lib/screens/settings_view.dart`**: Added "When App Cleared from Recents" dropdown in Audio Playback section.
  - **Tests**: Authored `test/playback_resume_test.dart` (8 tests); 151/151 tests passing project-wide.

---

## Music Import & Storage Architecture Summary
- **Root Cause of Import Failure on Android**:
  - `MANAGE_EXTERNAL_STORAGE` permission was absent from `AndroidManifest.xml`. On Android 11+ (API 30+), Scoped Storage enforces restrictions on raw directory traversal (`Directory.list()`), causing `FileSystemException (OS Error: Permission denied, errno = 13)` when attempting to scan local storage folders.
  - In `MusicImportService.pickAndImportAudioFiles`, `FileType.custom` was used with a manual extension list. On Android, `file_picker` maps custom extensions through `MimeTypeMap`, which frequently fails or produces MIME types that cause Android's native file picker to grey out `.m4a`, `.flac`, `.aac`, and other audio files.
  - Multi-selection was unconfigured (`allowMultiple` missing), preventing users from batch selecting songs.
  - `ImportMusicDialog` lacked error handling, permission status cards, and user feedback: when a directory listing failed or returned 0 songs, the dialog silently remained open with no notice.
- **Fixes Applied**:
  - **`AndroidManifest.xml`**: Added `<uses-permission android:name="android.permission.MANAGE_EXTERNAL_STORAGE" />`, preserved `READ_MEDIA_AUDIO` and `READ_EXTERNAL_STORAGE`.
  - **`PermissionService`**: Enhanced `requestStorageAndAudioPermissions()`, added `hasManageExternalStoragePermission()`, `requestManageExternalStoragePermission()`, and `isStoragePermissionPermanentlyDenied()`.
  - **`MusicImportService`**:
    - Replaced `FileType.custom` with native `FileType.audio` (with fallback to `FileType.any`) for seamless file selection on all Android versions and OEMs.
    - Added `opus` to `supportedExtensions`.
    - Added `scanCommonMusicFolders()` to automatically discover and scan standard locations (`/storage/emulated/0/Music`, `/storage/emulated/0/Download`, Podcasts, Audiobooks, SD card mounts) in one pass.
    - Improved directory error diagnosis to explicitly identify permission denial (errno 13).
  - **`MusicPlayerController`**:
    - Added `scanCommonMusicFolders()` action.
    - Added permission status helpers (`checkStoragePermissions()`, `requestStoragePermissions()`, `openAppSettings()`).
    - Fixed status notification strings for duplicates and empty imports.
  - **`ImportMusicDialog`**:
    - Added top permission warning card when storage access is missing, with a 1-tap "Grant" or "Settings" button.
    - Added 1-tap **"Quick Scan Device Music"** option for frictionless library scanning on Android.
    - Added inline error and duplicate banners.
    - Added floating SnackBar confirmation on successful import.
  - **Tests**:
    - Authored `test/music_import_service_test.dart` (7 tests covering formats, filename cleaning, recursive scanning, cancellation, and duplicate filtering).
    - 147/147 tests passing (100%).
    - Built release binary and updated `./SONIQO.apk` in workspace root.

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

---

## Phase 2 Summary
- **10 Themed Worlds Fully Implemented**:
  1. *Obsidian Gold* (Luxury, dark) - Champagne gold & bronze on obsidian glass.
  2. *Midnight Jazz* (Cosy, dark) - Warm amber tones and smoky club grooves.
  3. *Nordic Frost* (Calm, dark) - Pale turquoise on crystalline glacial ice.
  4. *Deep Ocean* (Calm, dark) - Bioluminescent cyan submerged in abyssal trench depths.
  5. *80s Synthwave* (Energetic, dark) - Hot neon magenta and laser cyan on wireframe grid.
  6. *Vintage Lo-Fi* (Cosy, dark) - Warm sepia amber on 78 RPM shellac record tone.
  7. *Bloodmoon Horror* (Scary, dark) - Scarlet bloodmoon eclipse in creeping dark fog.
  8. *Matrix Hacker* (Hacker, dark) - Phosphor green code stream on terminal black.
  9. *Sweetheart Romance* (Love, LIGHT) - Romantic blush rose (#D63A62) and rosewood on delicate petal paper with dark status bar and on-accent white text.
  10. *Platinum Aurora* (Premium, dark) - Celestial emerald and violet northern lights on brushed titanium platinum.
- **WCAG 2.1 AA Contrast Verification**:
  - All 10 worlds rigorously verified for textPrimary on background & surface (>= 4.5:1) and onAccent on accent (>= 3.0:1).
  - Verified by `test/themed_worlds_test.dart`.
- **Assets & Procedural Vector Fallbacks**:
  - Created `assets/themes/README.md` defining WebP asset standards, dimensions (1080x2400), licensing (CC0/Apache 2.0).
  - Registered `assets/themes/` in `pubspec.yaml`.
  - Authored `lib/widgets/themed_hero_scene.dart` with dedicated procedural vector fallback scenes for all 10 themes, ensuring zero broken images or network dependencies.
- **10 Custom Vinyl Disc Skins**:
  - Upgraded `lib/widgets/themed_disc_painter.dart` to render all 10 custom disc skins: gold hairlines, amber rim, runic ice crystals, caustic ripple caustics, neon synthwave grid rings, aged lo-fi shellac imperfections, bloodmoon eclipse motif, digital matrix circuit tracks, sweetheart heart-cutout motif, and brushed platinum aurora prism.
- **Semantic Themed Icon System**:
  - Built `lib/widgets/themed_icon.dart` implementing the shared catalog of 20 semantic player and library icons parameterized by `IconStyleConfig` (stroke width, corner rounding, and glow).
- **Themed Micro-Interactions**:
  - Authored `lib/widgets/themed_micro_interactions.dart` implementing `ThemedHaptic` (heartbeat lub-dub, cassette click, terminal click), `ThemedFavoriteBurst` (heart particle burst in Romance), and `ThemedGlitchText` (terminal scanline text glitch in Hacker).
  - All animations respect `reduceMotion` and `disableAnimations`.
- **Testing**:
  - All 12 tests in `test/themed_worlds_test.dart` passing.
  - Zero analyzer errors across all files.

---

## Phase 3 Summary
- **Needle Drop Animation**:
  - Implemented `_needleDropController` in `NowPlayingView` (`lib/screens/now_playing_view.dart`).
  - When music starts playing, the tonearm swings smoothly onto the vinyl outer run-in groove (500ms easeOutBack) and fires a tactile haptic tick as the stylus touches the record.
  - When pausing, the arm gently lifts and retracts.
- **Tilt Sheen Layer**:
  - Created `lib/widgets/tilt_sheen_layer.dart` applying specular sheen highlights across album covers and vinyl discs.
  - Features real-time gyroscope/accelerometer sensor tracking with seamless synthetic shimmer fallback, fully respecting `reduceEffects` and `reduceMotion`.
- **Crate View in Albums**:
  - Enhanced `AlbumsView` (`lib/screens/albums_view.dart`) with a 3-way toggle (Grid / List / Crate).
  - In Crate mode, albums are browsed via a 3D perspective PageView vinyl crate carousel with physical sleeve depth, vinyl disc peeking out, and haptic feedback on page change.
- **Liner-Note Album Pages**:
  - Redesigned `AlbumDetailView` (`lib/screens/album_detail_view.dart`) into an archival liner-note experience.
  - Gatefold sleeve artwork header with peeking vinyl disc and spine highlight.
  - Format fidelity badges (FLAC / Hi-Res / 24-bit / 48kHz).
  - Side A / Side B physical split with side duration summaries.
  - Archival liner notes card with release metadata.
- **Groove Seek Tonearm Scrubbing**:
  - Added horizontal scrub gestures directly on the tonearm in `NowPlayingView`.
  - Scrubbing moves the tonearm across the vinyl radius, updates the playback position with clamped boundaries, and delivers subtle haptic feedback every 5% track progress.
- **Quality & Test Verification**:
  - `flutter analyze` reports "No issues found!".
  - All 100 tests pass without failures.

---

## Phase 4 Summary
- **5-Band / 10-Band Sliding Segmented Pill Toggle**:
  - Added `EqBandMode` enum (`five`, `ten`) to `EqualizerService` (`lib/services/equalizer_service.dart`).
  - Added sliding animated segmented pill toggle in `EqualizerView`.
  - In 5-band mode: displays 60 Hz, 250 Hz, 1 kHz, 4 kHz, 16 kHz with pairs smoothly mapped to the 10 studio band array.
- **Zero-Scroll Adaptive Layout**:
  - All 10 bands fit on screen simultaneously in a single view with compact labels and responsive vertical sliders without any horizontal scrolling.
- **Interactive Draggable Glowing Response Curve**:
  - Built `InteractiveEqCurveView` (`lib/widgets/equalizer_curve_painter.dart`) with Catmull-Rom spline, vertical glowing gradient fill, 0 dB guideline, faint animated audio spectrum bars (respecting `reduceEffects`), draggable control node points with value bubble tooltips, and 0 dB haptic detents.
- **Rotary Knobs Section**:
  - Built `RotaryKnob` widget (`lib/widgets/rotary_knob.dart`) with luxury metallic concentric bezels, 270-degree sweep track, rotating dot indicator, value readout, vertical gesture dragging, and tactile haptic detents.
  - Left knob: Bass Boost (0% - 100%).
  - Right knob: Loudness / Preamp (-12.0 dB to +12.0 dB).
- **Dual Stereo Analog VU Needle Meters**:
  - Built `DualVuMeter` (`lib/widgets/vu_meter.dart`) with physical ballistics (fast attack, exponential decay), independent L/R jitter, arced dB scales, red peak warning zones, and reduce-motion safety.
- **A/B Compare Bypass Button**:
  - Instant one-tap compare between custom EQ curve and flat bypass without audio glitching.
- **Per-Output Audio Profiles**:
  - `AudioOutputProfile` (Speaker, Wired, Bluetooth) with isolated settings and persistence.
- **Quality & Test Verification**:
  - Authored `test/equalizer_expansion_test.dart` (5 tests passing).
  - 105/105 tests passing, 0 analyzer issues, 0 theme purity violations.

---

## Phase 6 Summary
- **Fast Alphabetical Scroller**:
  - Verified `FastAlphabetScroller` (`lib/widgets/fast_alphabet_scroller.dart`) across songs, artists, and library views.
  - Features dedicated `#` character bucket correctly categorizing non-Latin scripts (e.g. Malayalam, Hindi, Japanese) and numeric titles.
  - Floating bubble with real-time thumb tracking and tactile detent haptic feedback on letter change.
- **Playlist Tools & M3U Import/Export**:
  - Implemented `exportPlaylistToM3u(playlistId)` in `MusicPlayerController` producing standard `#EXTM3U` and `#EXTINF` syntax with song title, artist, duration, and file paths.
  - Implemented `importPlaylistFromM3u(name, content)` in `MusicPlayerController` parsing extended M3U directives and matching local audio files by exact or relative path, or song title.
  - Integrated "Export as M3U" action into playlist option sheet with one-tap clipboard copy and preview dialog.
  - Integrated "Import M3U Playlist" button in `PlaylistsView` app bar with input dialog.
  - Preserved drag-and-drop track reordering via `ReorderableListView` in `PlaylistsView` (`reorderPlaylistSongs`).
- **Favourites & Library Persistence**:
  - Verified instantaneous optimistic toggling with SQLite persistence, zero stutter, and seamless sync across Home, Library, and Now Playing views.
- **SAF Audio Tag & Artwork Editor**:
  - Verified `AudioMetadataEditorService` (`lib/services/audio_metadata_editor_service.dart`) and `SongTagEditorView` (`lib/screens/song_tag_editor_view.dart`).
  - Utilizes atomic copy-verify-write with immediate rollback upon error to ensure zero data corruption on user storage.
- **Android Home Screen Widgets**:
  - Verified `WidgetService` (`lib/services/widget_service.dart`) supporting 4x1, 4x2, and 2x2 widget schemas with playback control broadcasting and theme sync.
- **Ambience & Focus Mixer**:
  - Verified `AmbientSoundService` (`lib/services/ambient_sound_service.dart`) and `AmbientMixerSheet` (`lib/widgets/ambient_mixer_sheet.dart`) supporting Rain, Vinyl Crackle, Cafe, Ocean Waves, and Forest procedural synthesis with volume blending.
- **Gapless Playback & Crossfade**:
  - Verified `crossfadeSeconds` clamped between 0 and 12 seconds in `AudioPlayerService` with zero-gap transition fallback.
- **Quality & Test Verification**:
  - Authored `test/m3u_playlist_tools_test.dart` (4 tests passing).
  - Full test suite passing (114/114 tests), zero analyzer issues, zero theme purity violations.

---

## Phase 7 Summary
- **R8 / Proguard Rules Audit**:
  - Verified `android/app/proguard-rules.pro` comprehensive keep rules for `io.flutter.**`, `com.ryanheise.audioservice.**`, `com.ryanheise.just_audio.**`, `androidx.media3.**`, `com.tekartik.sqflite.**`, `com.example.music_player.*WidgetProvider`, and Android `android.media.audiofx.*`.
  - Verified Kotlin DSL configuration in `android/app/build.gradle.kts` with `isMinifyEnabled = true`, `isShrinkResources = true`, and `proguard-android-optimize.txt`.
- **Release APK Build**:
  - Ran `flutter build apk --release` and verified successful compilation.
  - Output binary: `build\app\outputs\flutter-apk\app-release.apk` (62.1 MB) with R8 obfuscation and resource shrinking enabled.
- **Documentation & Compliance**:
  - Authored comprehensive `CHANGELOG.md` detailing all 10 Themed Worlds, Obsidian Hi-Fi design language, Studio Equalizer with Catmull-Rom curve and analog VU meters, Offline Mood Player, M3U playlist tools, and transparent Known Limitations.
  - Authored `LICENSES.md` documenting open-source licenses for all bundled fonts (Fraunces, JetBrains Mono, Syne, Instrument Serif, Cinzel, Space Mono, Cormorant Garamond, Outfit under OFL 1.1), icons (Material Symbols under Apache 2.0), demo audio sample (`assets/audio/soniqo_demo.mp3` under CC0 1.0), and Flutter plugins.
  - Updated and completed `docs/REGRESSION_CHECKLIST.md`.
- **Quality & Test Verification**:
  - `flutter analyze` reports "No issues found!".
  - `flutter test test/theme_purity_test.dart` reports 0 theme purity violations.
  - `flutter test --concurrency=1` executes 114 tests with 100% passing.
  - 100% offline guarantee preserved: zero network calls, zero tracking SDKs, all fonts and themes bundled on-device.








---

## 2026-11-04 Update: Part A, Part B & Part C Resolution

### Part A: Audio Playback Loop Prevention (919-Song Queue Stability)
- **Status**: Completed & Verified ✅
- **Root Cause**: Index/skip feedback loop where multi-trigger skip calls (UI button, media notification, lock-screen controls, widget updates) combined with audio source loading errors and un-debounced completion listeners caused rapid succession skipping across tracks in large libraries.
- **Resolution**:
  - Implemented 250ms debouncing window and atomic skip mutex (`_isSkipInProgress`) across all skip pathways.
  - Added native index de-duplication cache (`_lastProcessedNativeIndex`) in `AudioPlayerService` to ignore duplicate stream events.
  - Guarded `ProcessingState.completed` to trigger exactly ONE auto-advance transition.
  - Implemented consecutive error circuit breaker capping failed attempts at 2 before cleanly halting playback.
  - Database cold-start queue guard prevents redundant queue rewrites during resume.
- **Verification**: `test/audio_playback_loop_prevention_test.dart` (6/6 tests passing, including a 180s continuous soak test with 919 simulated tracks).

### Part B: Complete Themed Worlds System (Fonts, Textures, Scenes, Icons)
- **Status**: Completed & Verified ✅
- **Typography**: Bundled 11 open-source OFL fonts in `assets/fonts/` (Fraunces, Playfair Display Regular & Italic, Space Grotesk, Quicksand, Orbitron, Fredoka, Cinzel, JetBrains Mono, Sora, Inter, and Noto Sans Malayalam). Wired `AppTheme.buildTextTheme(pack)` and root `ThemeData.fontFamily` & `fontFamilyFallback` across all screens.
- **Procedural Textures**: Implemented `ThemedSurface` and `ThemedBackground` rendering 10 distinct procedural vector textures in Full World mode (marble gold veins, brass rivets, frosted ice dendrites, ocean caustics, CRT scanlines, aged paper grain, cracked stone fissures, terminal brackets, watercolor blush, brushed titanium).
- **Skin Level Minimal**: Suppresses all textures, hero scenes, and particle effects, providing clean flat surfaces with themed typography and accents.
- **Themed Icons**: Upgraded `ThemedIcon` & `ThemedIconButton` supporting custom glyph styling, slant shear, pixel terminals, neon glows, and corner profiles.
- **Golden Verification**: Generated 80 screenshots in `docs/theme_screenshots/` covering all 10 themes and both skin levels. Automated assertions in `test/theme_golden_verification_test.dart` verified all 10 Full World Home screenshots produce distinct SHA-256 pixel hashes.
- **Verification**: `test/theme_typography_test.dart` and `test/theme_golden_verification_test.dart` (22/22 tests passing).

### Part C: Production Build & Root Artifact
- **Status**: Completed & Verified ✅
- **Analysis**: `flutter analyze` reports "No issues found!".
- **Release APK**: Built via `flutter build apk --release` (63.7 MB) with R8 minification and resource shrinking.
- **Root Artifact**: Copied release binary to `./SONIQO.apk` in workspace root.
- **Documentation**: Updated `CHANGELOG.md`, `LICENSES.md`, and `PROGRESS.md`.

---

## 2026-11-05 Update: 10 Themed Worlds & Complete Feature Harmonization

### Part 0: Cleanup & Correctness
- **Status**: Completed & Verified ✅
- Purged all demo songs from database and state initialization (`_songs = []`, `_favoriteIds = {}`).
- Removed Mood & Smart Mixes, mood chips, and mood tags completely across views, sheets, and controllers.
- Fixed delete safety with confirmation dialog, file removal, immediate state persistence, and floating SnackBar.
- Fixed Skin Level settings layout with full-width `SegmentedButton`.
- Fixed `MusicMainShell` to dynamically subscribe to `ThemeManager.instance` with unique `ValueKey` per theme/skin level, completely resolving mini-player and bottom navigation bar theme sync issues.

### Part 1: Shuffle Once & For All
- **Status**: Completed & Verified ✅
- Implemented true Fisher-Yates permutation in `AudioPlayerService` with `currentSong` pinned at index 0 of the shuffled queue.
- Toggling shuffle preserves active playback with zero skips, blips, or restarts.
- Toggling shuffle OFF restores `_originalQueue` with `currentSong` remaining active at its true index.
- Implemented 50-song `_playbackHistory` stack ensuring the "Previous" button steps backwards accurately across shuffle toggles.
- Synchronized `MusicPlayerController` queue state so the queue sheet displays the exact real upcoming sequence.
- Verified with `test/shuffle_stability_test.dart` (100% passing).

### Part 2: The Whole App Follows the Themed World
- **Status**: Completed & Verified ✅
- Edge-to-edge transparent system bars with live status & navigation bar icon brightness matching theme (dark icons for light Romance, light icons for dark themes).
- App Switcher / Recents description dynamically updated with `label: 'SONIQO • ${activePack.displayName}'` and `primaryColor: activePack.accent.toARGB32()`.
- Configured `snackBarTheme`, `tooltipTheme`, `popupMenuTheme`, `scrollbarTheme`, and `textSelectionTheme` in `AppTheme.themeForPack` to ensure 0 off-palette leaks.
- Fixed all hardcoded hex colors in `lib/widgets/themed_surface.dart` to strictly consume theme tokens (`theme_purity_test.dart` passes with 0 violations).

### Part 3: Playlists: Liked Songs & Folder Playlists
- **Status**: Completed & Verified ✅
- Added `isPinned`, `isSystem`, and `isFolder` flags to `Playlist` model.
- Created pinned system playlist `likedSongsPlaylist` ("Liked Songs") in `MusicPlayerController`.
- Created `ThemedLikedCover` (`lib/widgets/themed_liked_cover.dart`) with 10 world-specific vector cover emblems.
- Created dynamic `folderPlaylists` and `duplicateFolderAsPlaylist` to convert disk folders into custom playlists.
- Updated `PlaylistsView` with filter chips (`All`, `Liked`, `Folders`, `Mine`), folder badges, pinned indicators, and safe options sheet (disables deletion/renaming for system/folder playlists).
- Integrated horizontal playlist carousel on Home screen showing `Liked Songs` first, followed by user playlists and folder playlists.

### Part 4: Scroll-Safe Equalizer & 10 Horizons
- **Status**: Completed & Verified ✅
- Restructured `EqualizerView` with a non-scrolling upper Sound Canvas (fixed curve + graphic sliders), completely eliminating slider drag gesture conflicts with vertical scrolling.
- Designed 10 procedural vector horizons drawn in code behind the response curve matching each theme world (mirror obsidian base + amber gold glow, acoustic twilight shimmer, glacial crystalline peaks, bioluminescent deep trench waves, synthwave neon grid + retro sun, CRT phosphor oscilloscope reticle, bloodmoon twilight monoliths, digital emerald phosphor cascade, watercolor blush sunset hills, and liquid platinum aurora ribbons).
- Added Edit Lock toggle in AppBar to prevent accidental adjustments.
- Added double-tap on any band to reset that single band to 0 dB flat with haptic feedback.
- Added double-tap on the response curve background and dedicated AppBar button to reset all bands flat.
- Increased slider touch targets to >= 28dp (`RoundSliderOverlayShape(overlayRadius: 14)`).
- Lower swipeable tab deck with TabBar and TabBarView (`Space`, `Tone`, `Presets`, `Meters`).

### Part 5: 10 Original Symbol Packs for Full Skin Level
- **Status**: Completed & Verified ✅
- Built `_ThemedSymbolPainter` in `lib/widgets/themed_icon.dart` rendering bespoke procedural vector silhouette symbol packs in `SkinLevel.fullWorld` for all 10 worlds (Play, Pause, Next, Previous, Shuffle, Repeat, Favorite, Equalizer).
- In `SkinLevel.minimal`, cleanly falls back to clean linear Material icons.
- Added `HeartSliderThumbShape` in `NowPlayingView` for the Sweetheart Romance theme.

### Part 6 & 7: Textures Everywhere & Home Layout Finalization
- **Status**: Completed & Verified ✅
- Verified procedural textures, ambient shaders, and vector hero scenes across all views, sheets, and dialogs.
- Clean Home layout hierarchy:
  1. Themed hero atmospheric scene (`ThemedHeroScene`)
  2. "Continue Listening" card
  3. Horizontal Playlists row (`Liked Songs` first, user playlists, folder playlists)
  4. Recently Played tracks
  5. Favorites Preview
  6. Featured Albums row
  7. Featured Artists row
  8. Dedicated "Shuffle all" button at bottom

### Part 8: Verification & Release
- **Status**: Completed & Verified ✅
- Static analysis: `flutter analyze` reports "No issues found!" (0 errors, 0 warnings).
- Test suite: `flutter test` executed all 140 tests with 100% passing.
- Built release APK: `build/app/outputs/flutter-apk/app-release.apk` (63.9 MB).
- Updated root binary: `./SONIQO.apk`.
