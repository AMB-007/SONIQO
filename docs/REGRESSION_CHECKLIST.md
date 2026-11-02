# SONIQO Regression Checklist

This checklist must be executed and verified at each development phase to prevent regressions across audio playback, system integration, theming, and UI interactions.

---

## 1. Automated Verification (Run in Shell)
- [ ] `flutter analyze`: 0 errors, 0 warnings.
- [ ] `flutter test`: 100% tests passing across all test files:
  - `test/widget_test.dart`
  - `test/smart_library_test.dart`
  - `test/artwork_and_language_test.dart`
  - `test/api_client_test.dart`
  - `test/import_performance_test.dart`
- [ ] Release build integrity: `flutter build apk --release` completes successfully with R8 shrinker.

---

## 2. Core Audio Playback Pipeline
- [ ] **Play / Pause**: Instant response with zero latency or audio pops.
- [ ] **Seek**: Precise scrub with time indicator update and smooth audio position sync.
- [ ] **Next / Previous**: Skip forwards and backwards across active queue context.
- [ ] **Shuffle Mode**: Toggling shuffle plays songs in non-repeating randomized order without losing queue history.
- [ ] **Repeat Mode**: Cycles between Off -> Repeat All -> Repeat One. When on Repeat One, current song loops seamlessly.
- [ ] **Headphone Disconnect (Noisy Audio)**: Unplugging wired headphones or disconnecting Bluetooth pauses audio immediately.

---

## 3. Background Playback, Lock-Screen & System Controls
- [ ] **Media Notification**:
  - Displays correct track title, artist name, and high-resolution album artwork.
  - Interactive buttons: Previous, Play/Pause, Next, and Close.
  - Channel `com.soniqo.playback.audio_v4` configured with `IMPORTANCE_LOW` and `VISIBILITY_PUBLIC` (no sound interrupt, full lockscreen controls).
- [ ] **Lock-Screen Controls**: Play, pause, seek bar, and artwork render accurately on lock-screen media session.
- [ ] **Bluetooth / Headset Hardware Keys**: Single press (play/pause), double press (skip next), triple press (skip previous).

---

## 4. App Lifecycle & State Restoration
- [ ] **Swipe-Away**: Swiping SONIQO out of Recent Apps keeps background playback alive if playing; if paused, saves exact position to SQLite.
- [ ] **Resume-After-Restart**: Reopening app restores last played song, queue list, and playback position (`last_position_ms`).
- [ ] **Force-Stop / Reboot**: App boots cleanly without crashing, restoring the persistent queue.

---

## 5. Equalizer & Audio Processing
- [ ] **5-Band & 10-Band Modes**: Center frequencies correctly scaled; frequency gains adjust playback timbre in real time.
- [ ] **Presets**: Rock, Pop, Jazz, Electronic, Classical, Dance, Flat, and Vocal apply appropriate gain profiles.
- [ ] **Custom Presets**: Create, save, and delete custom user EQ profiles.
- [ ] **Bypass Switch**: Toggling bypass instantly routes clean audio without gain adjustments.
- [ ] **Session Persistence**: Active EQ state and selected preset persist across app reboots.

---

## 6. Library, Favourites & Playlists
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
- [ ] **Fast Alphabetical Scroller**:
  - Draggable vertical A–Z rail on right edge of Songs and Artists lists.
  - Draggable letter bubble floats smoothly next to touch point.
  - Haptic feedback tick (`HapticFeedback.selectionClick()`) fires on each letter boundary.
  - Malayalam and non-Latin titles cluster cleanly under `#` at the end.
  - Hides gracefully during multi-select or search.

---

## 7. Sleep Timer & Diagnostics
- [ ] **Duration Presets**: 15m, 30m, 45m, 60m, and End of Track options.
- [ ] **Smooth Fade-out**: Volume gracefully dips before pausing at countdown completion.
- [ ] **Cancellation**: Canceling sleep timer restores normal playback behavior.

---

## 8. Accessibility & Responsiveness
- [ ] **System Font Scaling**: UI text remains readable and layouts don't overflow at 1.3x and 1.5x font scale.
- [ ] **Screen Rotation**: Layout smoothly adapts between portrait and landscape modes without audio interruption.
- [ ] **Reduce Motion / Reduce Effects**: Particle layers and high-frequency animations pause when user enables Reduce Effects or system Reduce Motion.

---

## 9. 100% Offline Integrity
- [ ] App operates completely with Wi-Fi and Mobile Data disabled.
- [ ] Zero unbundled network dependencies or external font/image requests.
- [ ] Album artwork caching operates purely locally (`ArtworkCacheService`).

