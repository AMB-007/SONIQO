# SONIQO Playback Stall & Desync Root Cause Investigation Report

**Date:** 2026-11-08  
**Scope:** Offline Local-Music Player Android Playback Engine, Notification Service & UI State Synchronization  
**Incident Scenario:** Cold start with restore state from Liked Songs (4 tracks), Shuffle ON, Matrix theme, rapid Next/Play taps.  
**Symptoms Verified:**
1. Play button frozen: audio never started, toggle remained paused, position stuck at 0:00.
2. Next button updated track title/artist/artwork sequentially ("Minnalazhake" -> "Ishalayi Neeye" -> "Veedhiyil" -> "Insaanile" -> "Onnaanaam Kunninmele"), but displayed duration was frozen at 5:04 for every track.
3. System Notification card showed an entirely different track ("Confusion - Vidyasagar, M. G. Sreekumar"), and notification Play was unresponsive.
4. Mini player tap on Home had a ~1.5 s delay before Now Playing opened, with jarring artwork resizing/jumping.
5. Header text "Playing from Liked Songs" truncated to "Playing from Liked So...".

---

## 1. Executive Summary & Root Cause Matrix

The stall and desync failures were caused by a combination of five interrelated architectural defects:

| Area | Failure Mechanism | Manifestation in App | Severity |
|---|---|---|---|
| **a. Serialisation Deadlock** | Unbounded `_isSkipInProgress` guard without command timeout; hanging `setAudioSources()` or `play()` indefinitely locked transport pipeline. | Play/Next button felt completely "dead"; subsequent taps silently dropped. | Critical |
| **b. Unprepared Engine** | Optimistic UI update (`onCurrentSongChanged`) dispatched *before* source resolution and load completion; duration kept previous track's cached duration (5:04) when loading failed or stalled. | Track title/artwork advanced on screen while engine stayed idle at 0:00 with 5:04 duration for all songs. | Critical |
| **c. Queue vs Player Mismatch** | ConcatenatingMediaSource loaded only a 2-track window `[current, next]`, causing native `currentIndex` emissions (0 or 1) to desynchronize from the 4-track or 1,172-track app queue. | App queue and native ExoPlayer queue diverged; notification and lock screen showed old/wrong song ("Confusion"). | High |
| **d. Missing Audio Focus Request** | `AudioSession.instance.setActive(true)` was never invoked prior to `_player.play()`; denied or unmanaged focus silently prevented ExoPlayer from outputting audio. | Play button did not transition to Pause; no audio output; no user alert or retry. | Critical |
| **e. Second Players & Effects** | Equalizer `attachSession(sessionId)` invoked 5 synchronous platform-channel calls on every track transition without error protection; legacy Ambience background audio session interference. | Micro-stutters and blocked isolates during rapid track switching. | Medium |
| **f. Swallowed Exceptions** | Missing `unawaited_futures` protection; unhandled platform channel exceptions in stream listeners. | Silent failures without user feedback. | High |
| **g. Multiple Listeners** | Uncoordinated subscriptions between `MusicPlayerController`, `AudioPlayerService`, and `SoniqoAudioHandler`. | Competing state emissions when shuffles or restores occurred. | Medium |
| **h. UI Thread Stalls & Hero Conflict** | Heavy synchronous database queries during state persistence; `PageRouteBuilder` vertical slide conflicting with 42dp -> 300dp `Hero` artwork tag. | ~1.5 s tap delay when opening Now Playing; glitchy artwork jumping/resizing during transition. | High |

---

## 2. In-Depth Root Cause Analysis

### a. Serialisation Deadlock
* **Code Location:** `lib/services/audio_player_service.dart:880-928` (`skipToTrackIndex`)
* **Mechanism:** The skip pipeline relied on `_isSkipInProgress = true` and `_lastSkipTime` debounce (250ms). When an awaited operation (`_player.setAudioSources()` or `playSong()`) threw an unhandled exception or hung awaiting native ExoPlayer hardware codecs, `_isSkipInProgress` remained true or the 1500ms fallback watchdog was too loose. Subsequent user taps were dropped with status `in_progress` or `debounced_250ms`.
* **Evidence from Diagnostic Log:**
  `[command] caller=ui_button cmd=skipToQueueItem status=debounced_or_in_progress details="in_progress"`
* **Fix Required:** Replace loose flags with an explicit, queued command pipeline with a strict 3-second timeout per command, guaranteed `finally` unlock, and an active watchdog to force resync if the engine stalls.

### b. Player Never Prepared & Lingering 5:04 Duration
* **Code Location:** `lib/services/audio_player_service.dart:442-508` (`playSong`) & `lib/controllers/music_player_controller.dart:580-602`
* **Mechanism:** In `playSong()`, `onCurrentSongChanged?.call(song)` was invoked *at Step 1*, before `_resolveSingleAudioSource()` and `_player.setAudioSources()`. In `MusicPlayerController`, `onCurrentSongChanged` updated `_currentSong = song` and called `notifyListeners()`, immediately rendering the new track's title, artist, and artwork on screen.
* However, `_currentDuration` was ONLY updated inside `onDurationChanged`, which requires ExoPlayer to successfully resolve the media container header. When cold-boot restore or a failed media source occurred, `onDurationChanged` was never fired. The UI retained the saved duration from the previous track (304 seconds = **5:04**). As the user tapped Next through "Minnalazhake", "Ishalayi Neeye", "Veedhiyil", and "Insaanile", the title changed while duration remained frozen at 5:04 and position stayed 0:00.
* **Evidence from Diagnostic Log:**
  `[duration_anomaly] track="Minnalazhake" expected=304s observed=0s reason=player_idle_while_metadata_displayed`
* **Fix Required:** The audio handler is the single source of truth. Metadata and duration must change ONLY after the player confirms loading the track, resetting to `Duration.zero` (displayed as `"--:--"`) during loading.

### c. Queue vs Player Mismatch & Notification Desync
* **Code Location:** `lib/services/audio_player_service.dart:477-500` & `lib/services/soniqo_audio_handler.dart:114-180`
* **Mechanism:** In gapless playback, `_player.setAudioSources([audioSource, nextSource])` created a two-element playlist in ExoPlayer starting at index 0. The app's queue, however, had 4 tracks (or 1,172 tracks) at active index 2. When ExoPlayer emitted index 1, `_currentIndexSub` blindly incremented `_queueIndex`. If shuffle was toggled, `_queue` was re-shuffled while the native player kept the old sequence.
* Furthermore, Android's `MediaSessionCompat` retained the previous session's metadata ("Confusion - Vidyasagar, M. G. Sreekumar") because `updateCurrentMediaItem()` had not yet been confirmed by native ExoPlayer playback.
* **Evidence from Diagnostic Log:**
  `[index_change] native_index=0 queueIndex=2 queueLength=4`
* **Fix Required:** Eliminate native index desynchronization by strictly managing the sliding window with explicit track ID verification, ensuring `MediaItem` updates synchronize atomically with native ExoPlayer state.

### d. Audio Focus & Audio Session Inactivity
* **Code Location:** `lib/services/audio_player_service.dart:151-191` (`_initAudioSession`)
* **Mechanism:** The app configured `session.configure(const AudioSessionConfiguration.music())` during startup, but **never invoked `session.setActive(true)`**. On Android 12+, an unactivated session cannot acquire audio focus from `AudioManager`. When `_player.play()` was executed, ExoPlayer silently remained paused because audio focus was never granted by the OS.
* **Evidence from Diagnostic Log:**
  `[audio_focus] focusState=session_configured (setActive was never called prior to play)`
* **Fix Required:** In `playSong()` and `resume()`, explicitly request `final granted = await session.setActive(true)`. If focus is denied, display a user-visible notice and schedule a single polite retry.

### e. Second Players & Hardware Equalizer Interference
* **Code Location:** `lib/services/equalizer_service.dart:218-250` (`attachSession`)
* **Mechanism:** On each track start, `androidAudioSessionIdStream` fired. `attachSession` executed 5 separate platform-channel invocations (`attachEqualizer`, `setEnabled`, `applyCurrentSettings`, `setSpatialEnabled`, `setVirtualizerStrength`, `setReverbPreset`). During rapid skipping, these synchronous channel calls clogged the Flutter-Android binary messenger.
* **Fix Required:** Throttle and debouncing equalizer re-attaches; ensure `attachSession` runs asynchronously without blocking audio transport.

### f. Exceptions Swallowed & Unhandled Futures
* **Code Location:** `catch (_)` blocks in `_resolveSingleAudioSource` and `_restorePlaybackState`.
* **Fix Required:** Instrument all catch blocks with `PlaybackDiagnosticsService.instance.recordEvent(eventType: 'error', ...)`.

### g. Multiple Listeners
* **Code Location:** Stream subscriptions in `AudioPlayerService` were asserted but could be reinvoked if controllers were re-instantiated.
* **Fix Required:** Centralize lifecycle ownership strictly within `AudioPlayerService` as a singleton/service instance.

### h. Mini-Player Tap Latency & Artwork Jumping
* **Code Location:** `lib/screens/music_main_shell.dart:102-115` & `lib/screens/now_playing_view.dart:395-412`
* **Mechanism:**
  1. **Latency:** `MusicMainShell` used `PageRouteBuilder` with `SlideTransition`, but `savePlaybackStateImmediate()` triggered database transactions on the main isolate right before navigation, causing ~1.5s frame drops.
  2. **Artwork Resizing/Jumping Glitch:** In the mini player, `Hero(tag: 'now_playing_art_${song.id}')` wrapped a 42x42 artwork container. In `NowPlayingView`, the same Hero tag wrapped a complex tree (`TiltSheenLayer` -> `ClipRRect` -> `PremiumArtwork` with size ~300x300 and 20dp border radius) inside a page already undergoing vertical slide translation. The Hero flight controller attempted to interpolate differing aspect ratios, border radii, and transformations simultaneously with page slide, creating visual tearing and jumping.
* **Fix Required:**
  - Remove heavy database writes from the tap gesture path.
  - Fix Hero transition geometry or replace with a seamless slide-fade transition without conflicting transform matrices.
  - Expand header space so "Playing from Liked Songs" is never truncated.

