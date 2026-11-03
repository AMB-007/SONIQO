# SONIQO Changelog

All notable changes to the SONIQO Offline Local-Music Player are documented in this file.

---

## [2.0.0] - 2026-11-02

### 🌟 9 Themed Worlds Engine
- **Luxury Data-Driven Theme System**: Built `ThemedWorld` token system with background, surface, surfaceRaised, accent, accentDeep, textPrimary, textSecondary, and border color palettes.
- **Strict WCAG AA Contrast**: Enforced automated mathematical luminance contrast checks ensuring all body copy and on-accent foreground text meet or exceed 4.5:1 / 3.0:1 contrast ratios.
- **Nine Distinct Worlds**:
  1. **Obsidian Gold** (Default / Luxury): Deep black with warm gold accents.
  2. **Midnight Jazz** (Cosy): Espresso brown with amber glow.
  3. **Nordic Frost** (Calm): Arctic cyan and frosted slate.
  4. **Deep Ocean** (Calm): Abyssal teal and ocean aqua.
  5. **80s Synthwave** (Energetic): Electric magenta with cyan highlights.
  6. **Vintage Lo-Fi** (Cosy): Sepia shellac with warm honey tones.
  7. **Bloodmoon Horror** (Scary): Obsidian red with crimson highlights.
  8. **Matrix Hacker** (Hacker): Terminal green phosphor and monospaced typography.
  9. **Sweetheart Romance** (Love): Velvet rose and champagne rose-gold.
- **Parameterized Vinyl Turntable Skins**: Built `ThemedDiscPainter` supporting 9 custom disc skins with smooth hardware-accelerated playback rotation and zero per-frame allocation.
- **Ambient Particle Layers**: Low-overhead atmospheric canvas shaders (capped at 32 particles) for each world (drifting dust, smoke, snowflakes, caustics, perspective grid, film specks, moon fog, digital rain, floating petals). Automatically pauses when the screen turns off, when the app enters the background, or when "Reduce effects" is active.
- **Theme Gallery & Night Schedule**: Live mini-UI carousel cards with real-time preview, category filters, and an optional automatic night switch to Midnight Jazz after 9:00 PM.
- **Dynamic Launcher Icons**: Switch the Android home-screen icon dynamically per theme using `<activity-alias>` entries and a native Kotlin platform channel.

---

### 🎵 Gapless Playback Pipeline
- **ExoPlayer Lookahead Queuing**: Implemented native gapless track scheduling via `ConcatenatingAudioSource` / ExoPlayer playlist queueing with zero inter-track silence.
- **Clean Inter-Track Spacing**: Added configurable 200ms spacing when gapless mode is disabled.
- **Corrupt File Resilience**: Gracefully skips unreadable, missing, or corrupted audio files without freezing playback or crashing the audio service.
- **Settings Toggle**: Added persisted "Gapless Playback" toggle in the Settings screen.

---

### 🏷️ Built-in Audio Tag & Artwork Editor
- **Pure Dart Binary Parser & Writer**: Complete ID3v2.3 (syncsafe integer decoding, standard text identification frames, APIC album art frames) and FLAC Vorbis Comments + Picture blocks implementation.
- **Safe Copy-Verify-Write Staging Pipeline**: Stages all audio metadata writes into an isolated temporary file, validates binary integrity and magic bytes (`ID3` / `fLaC`), performs an atomic file swap, and rolls back with zero data loss on failure.
- **Single & Multi-Track Batch Editing**: Edit Title, Artist, Album, Year, Track Number, and Genre across individual songs or simultaneously across entire albums/folders.
- **Artwork Management**: Embed custom album art directly into audio files with in-memory validation and removal capabilities.
- **Library Integration**: Accessible from song tile popups, album detail views, and folder browser action sheets.

---

### 📱 Android Home-Screen Widgets
- **4x1 Compact Pill Player**: Title, artist, previous, play/pause, and next controls.
- **4x2 Turntable Player**: Expanded display featuring a rotating vinyl record, album art, track details, and full playback controls.
- **2x2 Album Cube**: Minimalist square layout displaying high-resolution cover art, gradient scrim, track metadata, and a quick play/pause button.
- **Dynamic World Theming**: Synchronizes theme background and accent colors directly to the widgets via `AppWidgetManager`.
- **Broadcast Action Receiver**: Dedicated `WidgetActionReceiver` handles lock-screen and home-screen tap interactions seamlessly.

---

### ☕ Procedural Ambient Sound Mixer
- **100% Offline Procedural Soundscapes**: Real-time mathematical synthesis producing standard 16-bit PCM RIFF WAV audio in memory:
  - **Rain**: Pink noise with randomized droplet transients.
  - **Campfire**: Low-pass crackle with high-energy ember pops.
  - **Coffee Shop**: Filtered murmur and warm acoustic ambiance.
  - **Ocean Waves**: Modulated infrasonic tidal wash.
- **Binaural Focus Tone Generator**: Dual pure sine wave generators with configurable carrier frequency (100 Hz – 500 Hz) and binaural beat offset (1 Hz – 30 Hz for Delta, Theta, Alpha, and Beta states).
- **Concurrent Dual Audio Engine**: Independent volume mixing sliders allowing ambient soundscapes and binaural focus tones to play smoothly underneath active music playback.
- **Soundscape Presets**: One-tap access to curated soundscapes ("Rainy Night", "Cosy Cafe", "Ocean Calm", "Deep Focus") directly from Now Playing.

---

### 🎧 3D Virtual Soundstage & Room Reverb
- **Hardware DSP Acceleration**: Direct integration with Android's native `android.media.audiofx.Virtualizer` and `android.media.audiofx.EnvironmentalReverb` APIs.
- **Acoustic Presets**: Studio, Jazz Cellar, Concert Hall, and Arena profiles with custom strength adjustment (0% – 100%).
- **Transparent Hardware Detection**: Queries `AudioEffect.queryEffects()` to detect device DSP capabilities. If hardware virtualization is unsupported, displays an honest, non-intrusive status notice rather than faking effects.

---

### 🎚️ Experimental Volume Crossfade
- **Smooth Track Transitions**: Audio position listener calculates the fade-out trigger point before track completion and smoothly ramps down master volume before ramping in the next track.
- **Configurable Slider**: Settings control from 0s (disabled) to 12s with persisted user preferences.
- **Honest Hardware Disclosure**: Explicitly discloses that hardware DSP equalizers transition on the primary track boundary.

---

### ⚡ Polish, Performance & Reliability
- **Fast Alphabetical Scroller**: Added right-side A-Z scrubbing rail with an animated preview bubble, haptic detents, and a dedicated `#` section for Malayalam and non-Latin titles.
- **Listened-Time Counter Fix**: Separated initial playback startup from track completion to prevent double-counting.
- **Playlist Persistence & Reordering**: Full support for playlist creation, renaming, and drag-and-drop song reordering backed by SQLite.
- **R8 / ProGuard Optimization**: Comprehensive keep rules for `audio_service`, `just_audio`, `media3`, `sqflite`, home-screen widget providers, and Android `AudioEffect` classes. Release APK built cleanly with code shrinking and resource optimization enabled.
- **100% Offline**: Zero external network calls, zero tracking, bundled offline assets, and full local privacy.

---

## Known Limitations

1. **Android Scoped Storage / Storage Access Framework (SAF)**:
   - On Android 11 (API 30) and newer, Android restricts direct POSIX write access to media files owned by other applications on external storage without `MANAGE_EXTERNAL_STORAGE` or explicit SAF URI document access.
   - When editing audio tags on read-only external files, SONIQO's safe staging pipeline will detect the write restriction and gracefully fall back to updating the app's local database metadata, leaving the original physical file unharmed.

2. **Hardware AudioFX Virtualizer & Environmental Reverb Availability**:
   - Android's 3D Virtual Soundstage and Environmental Reverb depend strictly on the presence of a hardware digital signal processor (DSP) provided by the device OEM.
   - On Android emulators, generic Android-x86 builds, or select budget devices where the OEM did not include Virtualizer DSP libraries, `AudioEffect.queryEffects()` will report these effects as unavailable. SONIQO will display an informative hardware limitation notice in the Equalizer screen rather than simulating inaccurate software filtering.

3. **Dynamic Launcher Icon Refresh**:
   - The optional "Change app icon with theme" feature toggles `<activity-alias>` entries via Android's `PackageManager.setComponentEnabledSetting(..., DONT_KILL_APP)`.
   - On certain custom Android vendor skins (such as Xiaomi MIUI/HyperOS, Samsung One UI, or Huawei EMUI), the system launcher may take several seconds to refresh the icon grid or may require a launcher restart to display the new icon.

