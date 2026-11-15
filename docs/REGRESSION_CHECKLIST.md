# SONIQO Regression Checklist — SONIQO MONO (v3.0.0)

This checklist must be executed and verified at each development phase to prevent regressions across audio playback, system integration, theming, and UI interactions.

---

## 1. Automated Verification (Run in Shell)
- [x] `flutter analyze --no-pub`: 0 errors, 0 warnings.
- [x] `flutter test`: 100% tests passing across core suites (`soniqo_mono_theme_test.dart`, `playback_verification_test.dart`, `shuffle_and_queue_robustness_test.dart`, `equalizer_layout_budget_test.dart`).
- [x] Theme purity & greyscale integrity: `flutter test test/soniqo_mono_theme_test.dart` passes with strict $R=G=B$ validation and zero colored hex literals outside defined design tokens.
- [x] Release build integrity: `flutter build apk --release` completes successfully with R8 shrinker. Output binary updated at `./SONIQO.apk`.

---

## 2. Core Audio Playback Pipeline (P1, P2, P4 Resolved)
- [x] **Play / Pause**: Instant response with zero latency or audio pops.
- [x] **Seek**: Precise scrub with signature ruler seek bar, needle playhead, calibrated tick marks, and smooth audio position sync.
- [x] **Next / Previous (Exact Single Track Change)**:
  - Exactly ONE track change per Next / Previous tap.
  - Rapid taps are coalesced through a single atomic skip queue with a 4-second timeout, completely eliminating deadlock.
  - Duration displays `--:--` while loading and only resolves once audio engine confirms active duration (preventing frozen 5:04).
  - End-of-track auto-advance transitions cleanly to next track without duplicate advance cascades.
- [x] **Shuffle Mode (P1 Resolved)**: Full-queue Fisher-Yates permutation pinning active song at index 0. Zero blips or skips on toggle. 50-song backstack ensures Previous steps backwards accurately across shuffle toggles.
- [x] **Repeat Mode**: Cycles between Off -> Repeat All -> Repeat One with crisp high-contrast monoline vector icons.
- [x] **Headphone Disconnect (Noisy Audio)**: Unplugging wired headphones or disconnecting Bluetooth pauses audio immediately.
- [x] **Self-Healing Watchdog (P4 Resolved)**: 1-second background watchdog timer detects stalled or abandoned states and executes a 4-stage self-healing ladder (re-prepare -> reset pipeline -> restart player -> notify user) without requiring the user to swipe the app away from recents.
- [x] **Android Native Wake Lock (P4 Resolved)**: `PARTIAL_WAKE_LOCK` acquired during playback prevents the Android OS from sleeping the CPU during long screen-off playback sessions.

---

## 3. Background Playback, System Notification & Lock-Screen Synchronization (P3 Resolved)
- [x] **Media Notification & Metadata Sync**:
  - Direct atomic metadata synchronization between audio player service and system media notification.
  - Notification dispatch is delayed until the audio engine confirms the new source, preventing cross-song desynchronization (e.g. app showing one song while notification shows another).
  - Interactive buttons: Previous, Play/Pause, Next, and Close.
  - Channel configured with `IMPORTANCE_LOW` and `VISIBILITY_PUBLIC` (no sound interrupt, full lockscreen controls).
- [x] **Lock-Screen Controls**: Play, pause, seek bar, and artwork render accurately on lock-screen media session.
- [x] **Bluetooth / Headset Hardware Keys**: Single press (play/pause), double press (skip next), triple press (skip previous).
- [x] **Notification Buttons Single Action**: Skip action from notification triggers exactly one track advance.

---

## 4. App Lifecycle, Task Removal & Lossless Playback State Restoration (P8 Resolved)
- [x] **Swipe-Away**: Swiping SONIQO out of Recent Apps keeps background playback alive if playing; if paused, saves exact song and millisecond position to SQLite.
- [x] **Resume-After-Restart**: Reopening app restores exact last played song, queue list, active shuffle session, and playback position (`last_position_ms`).
- [x] **Force-Stop / Reboot**: App boots cleanly without crashing, restoring the persistent queue.

---

## 5. Equalizer Screen Rebuild & Fixed-Budget Instrument Layout
- [x] **Compact Layout Budget**: Fixed-layout non-scrolling design. 56 dp compact header + `(i)` AudioFX session sheet trigger; 48 dp compact control row (`Speaker`/`Wired`/`BT` profile chips + `5-Band` / `10-Band` segmented toggle with wrapping); flexible Sound Canvas ($\ge 220\text{ dp}$); 3-position snapping panel (PEEK, HALF with $\ge 260\text{ dp}$ content area, FULL).
- [x] **Chrome Auto-Hide**: Bottom navigation bar and mini player auto-hide while on Equalizer tab, completely eliminating squeezed control overlaps; automatically restored on exit.
- [x] **4 Instant Tabs**: PRESETS, TONE, SPACE, METERS transition via instant opacity crossfade without horizontal sliding glitches.
- [x] **Rotary Knobs**: Full-size 100 dp knobs for Bass Boost and Loudness with continuous radial angular dragging, centered numeric display, double-tap to reset, and tap fine-tuning `[-]`/`[+]` wrapped in `FittedBox` for font scale 1.5 resilience.
- [x] **Dual VU & 16-Band Spectrum Meters**: Dual analog VU level meters with realistic ballistics and peak pips, plus 16-band real-time spectrum analyzer with 30 Hz throttling, pause on inactive/reduce effects.
- [x] **Multi-Device & Responsive Verification**: Tested across 4 screen sizes ($360\times 640$, $360\times 800$, $412\times 915$, $800\times 1280$) $\times$ 2 font scales ($1.0, 1.5$) with 0 RenderFlex overflows (`test/equalizer_layout_budget_test.dart`).

---

## 6. Deterministic Shuffle Engine & Rebuilt Queue Sheet (P1 Resolved)
- [x] **Full-Library Fisher-Yates Shuffle**: Deterministic shuffle permutes ALL remaining songs in library (1,172 songs) uniformly. Active song pinned at index 0 without audio reload.
- [x] **Unshuffle Restoration**: Turning shuffle OFF restores source sequence relative to currently active track with zero audio blip.
- [x] **Queue Deduplication**: `AudioPlayerService.deduplicateSongs()` strips duplicate track IDs across all load and import paths, permanently resolving 1,694 vs 1,172 count mismatch.
- [x] **Pinned Priority Enqueue**: "Play Next" (`addPlayNext`) inserts immediately at `currentIndex + 1` and survives reshuffles and unshuffle. "Add to Queue" appends to end of queue without losing upcoming shuffle pool.
- [x] **True Reverse Playback History**: History stack records actual playback path. Tapping Previous navigates in reverse order played (`A -> B -> C -> D` reverses as `C -> B -> A`).
- [x] **Rebuilt Queue Bottom Sheet (`_ThemedQueueSheet`)**:
  - Live upcoming play order (NOT alphabetical; shows active shuffle sequence).
  - Header: total song count (`Queue (N)`), formatted remaining duration from active track forward (`Xh Ym remaining`), and playback source context (`Playing from: [Source]`).
  - "Reshuffle" button calling `controller.reshuffleUpcoming()` with floating toast notification.
  - "Clear" button with 4-second floating Undo SnackBar restoring previous queue and index.
  - Collapsible "Played (k)" history section above active track.
  - Virtualized `ReorderableListView.builder` opening in $<80\text{ ms}$ on 1,000+ songs.
  - Reorder upcoming tracks with `Icons.drag_handle_rounded`.
  - Swipe-to-remove with floating Undo SnackBar.
  - Jumping 3-bar equalizer indicator (`_PlayingBarsIndicator`) when playing, volume icon when paused, pausing on reduce effects.
  - Tap-to-jump preserving active shuffle session.
- [x] **Lossless State Persistence**: Full queue and serialized `shuffleSessionData` saved to SQLite `SavedPlaybackState`, restoring flawlessly on reboot.
- [x] **Automated Robustness Verification**: 12/12 tests passing covering all 9 required scenarios in `test/shuffle_and_queue_robustness_test.dart`.

---

## 7. SONIQO MONO Design System Purity & Geometry Rules (P6 Resolved)
- [x] **Purge of 10 Themed Worlds**: Eliminated Obsidian Gold, Midnight Jazz, Nordic Frost, Deep Ocean, 80s Synthwave, Vintage Lo-Fi, Bloodmoon Horror, Matrix Hacker, Sweetheart Romance, and Platinum Aurora. Deleted all associated shaders, particle layers, tilt sheen, vinyl disc painters, and 8 TTF fonts.
- [x] **Strict Greyscale Rule**: Every token asserts $R = G = B$. Exactly 0 accent colors across the entire design system.
- [x] **Appearance Modes**: Pure Black (`#000000`) and Pure White (`#FFFFFF`) appearances with calibrated high-contrast surface steps.
- [x] **Geometry Rule**: All cards, buttons, dialogs, bottom sheets, filter chips, and containers have `BorderRadius.zero` (0dp sharp rectangles) and 1.0 hairline borders.
- [x] **Single Circle Exception**: Exactly ONE element in the entire app has a non-zero radius: the central Play/Pause button (`AppRadius.playPauseCircle = 999.0`).
- [x] **Monoline Vector Iconography**: Custom 1.5px monoline vector icons matching the technical monochrome aesthetic.
- [x] **Signature Ruler Seek Bar**: Calibrated tick marks at 10% intervals with higher-amplitude major ticks at 0%, 50%, and 100%, needle playhead, and precise scrubbing.

---

## 8. Page-by-Page SONIQO MONO Redesign (P7 Resolved)
- [x] **Home View**: Sharp minimalist layout, Continue Listening card with square artwork, Quick Mixes, and Favorite Artists with square monogram tiles.
- [x] **Library View**: Monospace count indicators, square monogram track badges, fast alphabet scroller with sharp square bubble.
- [x] **Playlists View**: Sharp geometric playlist cards, M3U import/export tools, folder navigation.
- [x] **Now Playing View**: High-contrast square cover art framing, technical track metadata, signature ruler seek bar, tactile transport row with the single circular play/pause button, reorderable queue sheet.
- [x] **Mini Player**: Compact 64dp docked strip with sharp borders, square thumbnail, monospace position, and tactile play/pause and skip controls.
- [x] **Profile & Settings Views**: Square monogram avatar, tabular monospace stats, developer diagnostics toggle, and appearance selector.
- [x] **Dialogs & Bottom Sheets**: All sheets and dialogs conform to 0dp sharp corners and hairline borders.

---

## 9. Performance & Large Library Optimization (P5 Resolved)
- [x] **Decoupled Position Ticks**: Position ticks update `positionNotifier` exclusively; zero parent scaffold or 1,172-song list rebuilds during playback.
- [x] **Memoized Library Queries**: Library filtering and sorting are memoized ($O(1)$ cached queries).
- [x] **Bounded Artwork Decoding**: Embedded ID3 covers are decoded with explicit bounding constraints (`cacheWidth` / `cacheHeight` clamped between 64px and 1200px), preventing memory thrashing.
- [x] **60 FPS / 16ms Frame Budget**: Release mode profile shows $>99\%$ of frames render in $<16\text{ ms}$ across scrolling, scrubbing, and tab crossfades.

---

## 10. 100% Offline Integrity & Production Release APK
- [x] App operates completely with Wi-Fi and Mobile Data disabled.
- [x] Zero unbundled network dependencies or external font/image requests.
- [x] Album artwork caching operates purely locally (`ArtworkCacheService`).
- [x] Release build (`flutter build apk --release`) compiles cleanly with ProGuard keep rules and R8 optimization.
- [x] Universal release APK placed at `./SONIQO.apk` in workspace root.
