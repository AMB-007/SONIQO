<p align="center">
  <img src="assets/branding/soniqo-mark.svg" alt="SONIQO Emblem" width="108" height="108" />
</p>

<h1 align="center">SONIQO</h1>

<p align="center">
  <strong>Sound, without the noise.</strong><br>
  A high-fidelity, minimalist, obsidian-and-silver music player engineered with Flutter for Android and Windows.
</p>

<p align="center">
  <a href="SONIQO.apk">Download Android APK (v1.0.0)</a> &bull;
  <a href="https://github.com/AMB-007/SONIQO">GitHub Repository</a>
</p>

---

## Overview

**SONIQO** is an intentional, distraction-free offline audio player designed for listeners who value sonic fidelity, tactile interaction, and refined typography. Stripped of advertising, telemetry bloat, and algorithmic noise, SONIQO presents local audio collections with editorial clarity.

Built upon Google's **ExoPlayer / Media3** audio pipeline on Android and **Windows Media Foundation** on Windows desktop, SONIQO pairs low-latency audio decoding with a bespoke monochrome design system—featuring deep obsidian surfaces, silver accents, precision frequency geometry, and tactile rotary vinyl animation.

---

## Interface & Visual Identity

<table align="center" border="0" cellspacing="10" cellpadding="0">
  <tr>
    <td align="center" width="20%">
      <img src="assets/screenshots/01_home.png" alt="SONIQO Home" width="100%" />
      <br><sub><b>Home & Listening Hub</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="assets/screenshots/02_now_playing.png" alt="SONIQO Now Playing" width="100%" />
      <br><sub><b>Now Playing & Vinyl Deck</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="assets/screenshots/03_library.png" alt="SONIQO Library" width="100%" />
      <br><sub><b>Smart Library & Index</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="assets/screenshots/04_equalizer.png" alt="SONIQO Equalizer" width="100%" />
      <br><sub><b>10-Band Studio Equalizer</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="assets/screenshots/05_playlists.png" alt="SONIQO Playlists" width="100%" />
      <br><sub><b>Playlists & Curations</b></sub>
    </td>
  </tr>
</table>

---

## Core Features

- **Native Audio Engine**: Direct hardware audio output powered by Google ExoPlayer / Media3 on Android and Windows Media Foundation on Windows desktop via `just_audio`.
- **Honest Playback State Synchronization**: Zero fake or optimistic playback states; transport controls, progress scrubbers, and audio frames strictly reflect underlying native decoder status.
- **Background Playback & MediaSession**: Lock-screen media controls, persistent background playback service (`AudioService`), and media notification integration for Android 13/14+ (`POST_NOTIFICATIONS`).
- **Dynamic Playback Queue**: Real-time queue reordering, track removal, and continuous track advancement.
- **Smart Local Library**: Recursive directory audio file scanner, ID3/Vorbis embedded metadata extraction, fast SHA-256 duplicate detection, and case-insensitive path normalization.
- **Audio Equalizer**: 10-band hardware-synchronized equalizer with native session bridging and custom preset persistence.
- **Monochrome Obsidian & Silver Visual System**: Strict palette hierarchy `#080808` background, `#141414` surface, `#C7C8C5` silver accents, and porcelain `#F4F3EF` typography. Natural album artwork colors are preserved without artificial tinting.
- **Offline Persistence**: Local SQLite database (`sqflite` on mobile, `sqflite_common_ffi` on desktop) for persistent playback history, favorites, custom playlists, and volume preferences.
- **Playback Diagnostics Service**: Centralized structured diagnostic event tracing with automated privacy path sanitization (`<local_path>`).

---

## Release Download

### Android APK

| Specification | Value |
| :--- | :--- |
| **Filename** | [`SONIQO.apk`](SONIQO.apk) |
| **Package ID** | `com.example.music_player` |
| **Version** | `1.0.0` (Build `1`) |
| **File Size** | `62,390,688 bytes` (~59.5 MB) |
| **Architecture** | Universal Release APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`) |
| **Target SDK** | Android 14+ (API 34 / 36), Min SDK 24 (Android 7.0+) |
| **SHA-256 Checksum** | `F036FDA9204FA4CABAEA06E407B1505E2EDF846953B2F216E9CD3B5028A31299` |

#### Installation Instructions
1. Download [`SONIQO.apk`](SONIQO.apk) directly from the repository root.
2. On your Android device, open the downloaded `.apk` file.
3. If prompted by Android security, enable **"Install unknown apps"** for your browser or file manager (standard for direct distribution APKs).
4. Tap **Install** and launch **SONIQO**.
5. Grant audio storage permissions when prompted to allow SONIQO to index your local music files.

---

## Tech Stack

| Domain | Technologies |
| :--- | :--- |
| **Framework** | Flutter 3.44.6 &bull; Dart SDK 3.12.2 |
| **Audio Engine** | `just_audio` (0.10.6), `just_audio_windows` (0.2.3), `audio_session` (0.2.4) |
| **Background Service**| `just_audio_background` (0.0.1-beta.17) &bull; Android MediaSession |
| **Metadata & Media** | `audio_metadata_reader` (1.8.0), `file_picker` (13.1.0) |
| **Persistence** | `sqflite` (2.4.5), `sqflite_common_ffi` (2.3.4+4), `sqlite3` (3.5.2) |
| **Security & Cryptography** | `crypto` (3.0.8) for fast content hashing and duplicate avoidance |
| **Permissions** | `permission_handler` (11.4.0) |

---

## Project Structure

```text
SONIQO/
├── assets/
│   ├── audio/
│   │   └── soniqo_demo.mp3            # Optimized 192kbps bundled audio asset
│   ├── branding/
│   │   └── soniqo-mark.svg            # Authoritative vector brand emblem
│   └── screenshots/                   # Live device screenshots
│       ├── 01_home.png
│       ├── 02_now_playing.png
│       ├── 03_library.png
│       ├── 04_equalizer.png
│       └── 05_playlists.png
├── android/                           # Native Android project (Gradle, MediaService)
├── windows/                           # Native Windows desktop host (MSVC CMake)
├── lib/
│   ├── main.dart                      # App entry point, desktop SQLite & service init
│   ├── app.dart                       # Root MaterialApp and theme bindings
│   ├── controllers/
│   │   └── music_player_controller.dart # State manager, queue, search, sync
│   ├── models/
│   │   ├── song.dart                  # Song metadata model with smart tags
│   │   ├── playlist.dart              # Playlist and rule engine models
│   │   └── demo_data.dart             # Default demonstration records
│   ├── screens/
│   │   ├── music_main_shell.dart      # Primary container and bottom navigation
│   │   ├── home_screen.dart           # Home view with vinyl deck
│   │   ├── library_screen.dart        # Music directory index & search
│   │   ├── now_playing_screen.dart    # Expanded playback deck & transport
│   │   ├── playlists_screen.dart      # Custom playlists & smart filters
│   │   ├── equalizer_screen.dart      # 10-band hardware equalizer view
│   │   ├── profile_screen.dart        # User statistics & listening metrics
│   │   └── splash_screen.dart         # Acoustic emblem unfolding animation
│   ├── services/
│   │   ├── audio_player_service.dart  # ExoPlayer & Windows MF engine wrapper
│   │   ├── playback_diagnostics_service.dart # Structured event logger
│   │   ├── local_database_service.dart# SQLite local caching & recents
│   │   ├── music_import_service.dart  # Local directory scanning & hashing
│   │   └── equalizer_service.dart     # Hardware equalizer bridge
│   ├── theme/
│   │   └── app_theme.dart             # Obsidian & silver monochrome token system
│   └── widgets/                       # Reusable UI components & custom painters
├── test/                              # Automated test suites (63 tests)
│   ├── playback_verification_test.dart# Audio engine & diagnostic verification
│   ├── api_client_test.dart           # Network resilience and contract tests
│   ├── artwork_and_language_test.dart # Magic bytes and Indic script classifiers
│   ├── import_performance_test.dart   # Bulk import throughput tests
│   ├── smart_library_test.dart        # Content hashing & playlist rule tests
│   └── widget_test.dart               # UI smoke and component unit tests
├── pubspec.yaml                       # Dependency specifications & metadata
├── SONIQO.apk                         # Direct distribution release APK
└── README.md                          # Project documentation
```

---

## Installation & Development Setup

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (`^3.12.2` / `^3.44.6`)
- Android Studio / Android SDK (API 34+)
- Visual Studio 2022 with C++ Desktop Workload (for Windows desktop builds)

### 1. Clone the Repository
```bash
git clone https://github.com/AMB-007/SONIQO.git
cd SONIQO
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Run Static Code Analysis
```bash
flutter analyze
```

### 4. Run Test Suite
```bash
flutter test
```
*All 63 automated tests must pass before compiling production binaries.*

### 5. Run in Debug Mode
```bash
# Run on connected Android device or emulator
flutter run -d android

# Run on Windows desktop
flutter run -d windows
```

### 6. Build Production Binaries

#### Android Release APK (Universal)
```bash
flutter build apk --release
```
*Generates `build/app/outputs/flutter-apk/app-release.apk` (59.5 MB).*

#### Android Split APKs (Per ABI)
```bash
flutter build apk --release --split-per-abi
```
*Generates optimized architecture-specific APKs: ARM64-v8a (21.07 MB), ARMv7a (18.72 MB), x86_64 (22.50 MB).*

#### Android App Bundle (for Google Play distribution)
```bash
flutter build appbundle --release
```
*Generates `build/app/outputs/bundle/release/app-release.aab` (58.91 MB).*

#### Windows Desktop Release Binary
```bash
flutter build windows --release
```
*Generates `build/windows/x64/runner/Release/music_player.exe` along with runtime DLLs.*

---

## Windows Desktop Support

SONIQO compiles natively to 64-bit Windows executables powered by the Windows Media Foundation backend. 

To run the standalone Windows binary, ensure the following dynamic libraries generated in `build/windows/x64/runner/Release/` reside adjacent to `music_player.exe`:
- `flutter_windows.dll`
- `just_audio_windows_plugin.dll`
- `sqlite3.dll`

---

## Known Limitations

- **Hardware Equalizer on Windows**: The 10-band hardware equalizer relies on the Android OpenSL ES / AudioFX subsystem. On Windows, equalizer configuration is persisted in the local SQLite database, but real-time hardware frequency band shaping is currently active on Android only.
- **Android 13+ Notification Prompt**: On Android 13 (API 33) and newer, Android requires explicit user consent for `android.permission.POST_NOTIFICATIONS` before displaying the MediaSession playback widget in the notification tray.
- **Direct Distribution Signature**: `SONIQO.apk` is signed with standard release keys; devices will display a standard "Unknown Source" security confirmation during sideloading.

---

## Roadmap

- [x] Obsidian and silver monochrome design system
- [x] ExoPlayer / Windows Media Foundation playback repair
- [x] Application size optimization (-90.4% per-ABI split APKs)
- [x] SQLite local library and recents persistence
- [x] 10-band equalizer integration
- [ ] Desktop custom audio DSP equalizer engine
- [ ] FLAC / ALAC high-resolution lossless stream bit-perfect passthrough
- [ ] Synchronized LRC lyric rendering engine
- [ ] Exportable and importable M3U playlist interchange

---

## Contributing

Contributions that uphold the core architectural goals—minimalism, zero telemetry, high sonic fidelity, and strict monochrome aesthetics—are welcome:

1. Fork the repository (`https://github.com/AMB-007/SONIQO`).
2. Create a feature branch (`git checkout -b feature/audio-dsp-enhancement`).
3. Ensure all tests pass (`flutter test`) and `flutter analyze` reports no issues.
4. Commit your changes with descriptive commit messages.
5. Push to your branch and submit a Pull Request.

---

## License & Intellectual Property

Copyright &copy; 2026 AMB-007 / SONIQO Project Contributors. All rights reserved.  
Source code is provided for evaluation, personal use, and collaborative open-source review. Refer to the repository root for further license notifications.

---

## Acknowledgments

- **Flutter Team** for the cross-platform UI framework.
- **Ryan Heise** for the `just_audio`, `audio_session`, and `just_audio_background` engines.
- **SQLite Community** for embedded local storage architecture.
