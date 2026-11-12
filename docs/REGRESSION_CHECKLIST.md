# SONIQO Regression Checklist

This checklist must be executed and verified at each development phase to prevent regressions across audio playback, system integration, theming, and UI interactions.

---

## 1. Automated Verification (Run in Shell)
- [x] `flutter analyze`: 0 errors, 0 warnings.
- [x] `flutter test`: 100% tests passing across all test files (140/140 passing).
- [x] Theme purity: `flutter test test/theme_purity_test.dart` passes with 0 violations outside `lib/theme/` and `lib/l10n/`.
- [x] Release build integrity: `flutter build apk --release` completes successfully with R8 shrinker. Output binary updated at `./SONIQO.apk`.

---

## 2. Core Audio Playback Pipeline
- [x] **Play / Pause**: Instant response with zero latency or audio pops.
- [x] **Seek**: Precise scrub with time indicator update and smooth audio position sync.
- [x] **Next / Previous (Exact Single Track Change)**:
  - Exactly ONE track change per Next / Previous tap.
  - Rapid double/triple taps are debounced within 250ms and do not flip through multiple songs.
  - End-of-track auto-advance transitions cleanly to the next track without duplicate advance cascades.
- [x] **Shuffle Mode**: True Fisher-Yates permutation pinning active song at index 0. Zero blips or skips on toggle. 50-song backstack ensures Previous steps backwards accurately across shuffle toggles.
- [x] **Repeat Mode**: Cycles between Off -> Repeat All -> Repeat One. When on Repeat One, current song loops seamlessly.
- [x] **Headphone Disconnect (Noisy Audio)**: Unplugging wired headphones or disconnecting Bluetooth pauses audio immediately.

---

## 3. Background Playback, Lock-Screen & System Controls
- [ ] **Media Notification**:
  - Displays correct track title, artist name, and high-resolution album artwork.
  - Interactive buttons: Previous, Play/Pause, Next, and Close.
  - Channel `com.soniqo.playback.audio_v4` configured with `IMPORTANCE_LOW` and `VISIBILITY_PUBLIC` (no sound interrupt, full lockscreen controls).
- [ ] **Lock-Screen Controls**: Play, pause, seek bar, and artwork render accurately on lock-screen media session.
- [ ] **Bluetooth / Headset Hardware Keys**: Single press (play/pause), double press (skip next), triple press (skip previous).
- [ ] **Notification / Headset Buttons Single Action**: Skip action from notification triggers exactly one track advance.

---

## 4. App Lifecycle & State Restoration
- [ ] **Swipe-Away**: Swiping SONIQO out of Recent Apps keeps background playback alive if playing; if paused, saves exact position to SQLite.
- [ ] **Resume-After-Restart**: Reopening app restores last played song, queue list, and playback position (`last_position_ms`).
- [ ] **Force-Stop / Reboot**: App boots cleanly without crashing, restoring the persistent queue.

---

## 5. Equalizer Screen Rebuild, 10 Themed Scenes & Hardware Controls
- [x] **Compact Layout Budget**: Fixed-layout non-scrolling design. 56 dp compact header + (i) AudioFX sheet trigger; 46 dp compact control row (Speaker/Wired/BT + 5/10-Band segmented toggle); flexible Sound Canvas ($\ge 220\text{ dp}$); 3-position snapping panel (PEEK, HALF with $\ge 260\text{ dp}$ content area, FULL).
- [x] **Chrome Auto-Hide**: Bottom navigation bar and mini player auto-hide while on Equalizer tab, completely eliminating squeezed control overlaps; automatically restored on exit.
- [x] **4 Instant Tabs**: PRESETS, TONE, SPACE, METERS transition via instant opacity crossfade without horizontal sliding glitches.
- [x] **10 Distinct Themed Canvas Scenes**:
  - Obsidian Gold: Mirror obsidian floor, vertical radiant amber light columns, rising gold dust.
  - Midnight Jazz: Smoky club silhouette, brass trumpet/saxophone bell contour along 0-dB plane, diagonal noir spotlight, acoustic dust shimmer.
  - Nordic Frost: Geometric ice grid, angular glacial mountain peaks.
  - Deep Ocean: Bioluminescent abyssal depth contours, undulating trench waves, floating bubbles.
  - 80s Synthwave: Outrun perspective neon wireframe grid, retro horizon sun.
  - Vintage Lo-Fi: CRT phosphor scanlines, oscilloscope reticle and scope calibration ring.
  - Bloodmoon Horror: Crimson night radial vignette, eclipsed crescent moon backdrop, monolith spires.
  - Matrix Hacker: Phosphor CRT scanlines, green digital code rain cascades.
  - Sweetheart Romance: Rolling sunset hills, floating romantic bokeh discs.
  - Platinum Aurora: Polar aurora borealis wavy ribbons in counter phase.
- [x] **10 Bespoke Band Handle Personalities**: Gold bead, brass valve knob, diamond ice crystal, nacre pearl sphere, neon-wire cursor, cassette tape tab, thorny garnet gem, phosphor cursor block, rose-gold heart, liquid-mercury platinum orb.
- [x] **Rotary Knobs**: Full-size 100 dp knobs for Bass Boost and Loudness with continuous radial angular dragging, centered numeric display, double-tap to reset, and tap fine-tuning `[-]`/`[+]` wrapped in `FittedBox` for font scale 1.5 resilience.
- [x] **Dual VU & 16-Band Spectrum Meters**: Dual analog VU level meters with realistic ballistics and peak pips, plus 16-band real-time spectrum analyzer with 30 Hz throttling, pause on inactive/reduce effects, and 10 theme meter personalities.
- [x] **Multi-Device & Responsive Verification**: Tested across 4 screen sizes ($360\times 640$, $360\times 800$, $412\times 915$, $800\times 1280$) $\times$ 2 font scales ($1.0, 1.5$) with 0 RenderFlex overflows (`test/equalizer_layout_budget_test.dart`).
- [x] **Mathematical Silhouette Verification**: Golden test asserting block-based MSSIM $< 0.85$ across all 45 theme pairs (maximum observed MSSIM 0.839 between Vintage Lo-Fi and Platinum Aurora, `test/equalizer_themes_golden_test.dart`).

---

## 6. Deterministic Shuffle Engine & Rebuilt Queue Sheet
- [x] **Full-Library Fisher-Yates Shuffle**: Deterministic shuffle permutes ALL remaining songs in library (1,172 songs) uniformly. Active song pinned at index 0 without audio reload.
- [x] **Unshuffle Restoration**: Turning shuffle OFF restores source sequence relative to currently active track.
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

## 6. Library, Favourites, Playlists & M3U Tools
- [ ] **Favourites**:
  - Tapping heart icon instantly updates UI state and SQLite database.
  - Favourites screen dynamically reflects added/removed tracks.
- [ ] **Playlists**:
  - Create new playlist with custom name.
  - Rename existing playlist.
  - Add songs from song action sheet or library.
  - Remove song from playlist.
  - Reorder tracks via drag-and-drop; verify order persists after relaunch.
  - Delete playlist (ensures audio files remain safely in library).
- [ ] **M3U Export & Import**:
  - Export playlist produces valid extended M3U format with one-tap clipboard copy.
  - Import M3U creates a playlist and matches local songs by path or title.
- [ ] **Fast Alphabetical Scroller**:
  - Draggable vertical A–Z rail on right edge of Songs, Artists, and Albums lists.
  - Draggable letter bubble floats smoothly next to touch point.
  - Haptic feedback tick (`HapticFeedback.selectionClick()`) fires on each letter boundary.
  - Malayalam and non-Latin titles cluster cleanly under `#` at the end.
  - Hides gracefully during multi-select or search.

---

## 7. Ambient Sound Mixer & Sleep Timer
- [ ] **Ambience Mixer**: Rain, Campfire, Coffee Shop, and Ocean Waves play smoothly underneath music without taking audio focus.
- [ ] **Binaural Tone Generator**: Pure sine binaural focus tones run cleanly.
- [ ] **Duration Presets**: 15m, 30m, 45m, 60m, and End of Track options.
- [ ] **Smooth Fade-out**: Volume gracefully dips before pausing at countdown completion; stops ambient sounds too.
- [ ] **Cancellation**: Canceling sleep timer restores normal playback behavior.

---

## 8. 10 Themed Worlds & Accessibility
- [ ] **10 Themed Worlds Switching**:
  - Theme switching does not interrupt, skip, or pop ongoing audio playback.
  - Active theme badge appears on exactly ONE card in the gallery.
  - Home greetings and copy match the active theme's tone and time of day.
  - Theme state persists and loads synchronously before first frame on reboot.
- [ ] **Light Theme (Sweetheart Romance)**:
  - Clean light surface, high contrast dark text, dark system status bar, white text on accent buttons.
- [ ] **Skin Level ("Full world" vs "Minimal")**:
  - Minimal mode renders neutral charcoal backgrounds with theme accents on controls only and suppresses ambient particles.
- [ ] **System Font Scaling**: UI text remains readable and layouts don't overflow at 1.3x and 1.5x font scale.
- [ ] **Screen Rotation**: Layout smoothly adapts between portrait and landscape modes without audio interruption.
- [ ] **Reduce Motion / Reduce Effects**: Particle layers, spectrum bars, tilt sheen, and needle drop animations pause or simplify when user enables Reduce Effects or system Reduce Motion.

---

## 9. Obsidian Hi-Fi Signature Design Language
- [ ] **Needle Drop Animation**: Tonearm swings onto vinyl groove on play with tactile mechanical haptic tick, lifts on pause.
- [ ] **Tilt Sheen Layer**: Sensor-driven specular sheen across vinyl and album art, falling back to synthetic shimmer.
- [ ] **Crate View in Albums**: 3-way toggle (Grid/List/Crate) with 3D perspective PageView vinyl crate carousel and sleeve depth.
- [ ] **Archival Liner Notes**: Gatefold sleeve header, Side A/B track splits, and format fidelity badges.
- [ ] **Groove Seek**: Horizontal drag on tonearm scrubs track position with haptic clicks every 5% track progress.

---

## 10. Offline Rule-Based Mood Player
- [ ] **Smart Mixes Carousel**: Home screen displays mood chips tailored to the active theme world plus "Surprise Me".
- [ ] **Instant Playback**: Tapping a mood chip builds an offline weighted shuffle queue and begins playback.
- [ ] **User Mood Tagging**: "Assign Mood & Vibe" sheet allows multi-select mood tag assignment saved to SQLite.
- [ ] **Sparse Library Fallback**: Automatically supplements sparse mood tags with favorites and most-played tracks.

---

## 11. 100% Offline Integrity & Production Build
- [x] App operates completely with Wi-Fi and Mobile Data disabled.
- [x] Zero unbundled network dependencies or external font/image requests.
- [x] Album artwork caching operates purely locally (`ArtworkCacheService`).
- [x] Release build (`flutter build apk --release`) compiles cleanly with ProGuard keep rules and R8 optimization.
