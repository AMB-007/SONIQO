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

## 5. Equalizer, Studio Curves & Analog VU Meters
- [ ] **5-Band & 10-Band Modes**: Center frequencies correctly scaled; frequency gains adjust playback timbre in real time. Sliding segmented pill switches cleanly between modes.
- [ ] **Zero-Scroll Layout**: All 10 bands fit on screen simultaneously without horizontal scrolling.
- [ ] **Interactive Draggable Curve**: Catmull-Rom spline visualization with vertical glow; control nodes allow smooth vertical dragging with floating dB readout and 0 dB haptic detents.
- [ ] **Rotary Knobs**: Concentric metallic knobs for Bass Boost (0–100%) and Loudness (-12 dB to +12 dB) with 270-degree sweep and tactile ticks.
- [ ] **Dual Stereo VU Meters**: Realistic needle ballistics (fast attack, exponential decay) with calibrated dB scale and peak warning zones.
- [ ] **Instant A/B Compare**: One-tap bypass button toggles flat response for immediate comparison without audio pops.
- [ ] **Per-Output Audio Profiles**: Independent persistent profiles for Speaker, Wired, and Bluetooth outputs.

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
