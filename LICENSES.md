# Open-Source Licenses & Attribution

SONIQO is an offline local-music player for Android built with Flutter.
All software components, fonts, icons, and audio assets included or referenced in SONIQO comply with open-source and free distribution licensing standards (OFL, Apache 2.0, MIT, BSD, or CC0).

---

## 1. Typography & Bundled Fonts (`assets/fonts/`)

All typefaces used in SONIQO MONO are bundled locally within `assets/fonts/`, declared in `pubspec.yaml`, and licensed under the **SIL Open Font License, Version 1.1**:

1. **Fraunces** (`Fraunces-Regular.ttf`, `Fraunces-Bold.ttf`):
   - *Designers*: Undercase Type (Phaedra Charles, Flavia Zimbardi).
   - *Copyright*: 2020 The Fraunces Project Authors.
   - *Role*: SONIQO MONO display serif for screen titles and Now Playing track titles.
   - *License*: OFL 1.1.

2. **Inter** (`Inter-Regular.ttf`, `Inter-Medium.ttf`, `Inter-Bold.ttf`):
   - *Designer*: Rasmus Andersson.
   - *Copyright*: 2016-2024 The Inter Project Authors.
   - *Role*: Clean neutral grotesk for all UI text, headings, and controls.
   - *License*: OFL 1.1.

3. **JetBrains Mono** (`JetBrainsMono-Regular.ttf`):
   - *Designers*: Philipp Nurullin, Konstantin Bulenkov.
   - *Copyright*: 2020 JetBrains s.r.o.
   - *Role*: Monospaced font with tabular numerals for all durations, positions, counts, dB values, and section labels.
   - *License*: OFL 1.1 / Apache 2.0.

4. **Noto Sans Malayalam** (`NotoSansMalayalam-Regular.ttf`):
   - *Designers*: Google LLC.
   - *Copyright*: 2022 Google LLC.
   - *Role*: Comprehensive regional script fallback for Indic & Malayalam track titles and artist names.
   - *License*: OFL 1.1.

*OFL Permission Notice*: Permission is hereby granted, free of charge, to any person obtaining a copy of the Font Software, to use, study, copy, merge, embed, modify, redistribute, and sell modified and unmodified copies of the Font Software, subject to the conditions of the OFL.

---

## 2. Iconography & Visual Assets

### Material Symbols & Icons
- **Copyright**: Google LLC.
- **License**: Apache License, Version 2.0.
- **Usage**: Semantic icons across SONIQO player, navigation bars, and settings controls.

### Procedural Vector Shaders, Surfaces & Canvas Textures
- **Copyright**: 2026 SONIQO Project Contributors.
- **License**: Apache License, Version 2.0 / MIT.
- **Description**: 10 procedural vector hero scenes (`ThemedHeroScene`), 10 procedural surface background textures (`ThemedSurface` and `ThemedBackground`: marble gold veins, brass rivets, ice crystals, caustics, CRT scanlines, paper grain, stone fissures, terminal brackets, watercolor wash, brushed metal), and 10 custom vinyl disc skin shaders (`ThemedDiscPainter`) generated purely through Flutter's vector canvas math with zero raster external image dependencies.

---

## 3. Bundled Audio Assets

### Bundled Hi-Fi Demo Sample (`assets/audio/soniqo_demo.mp3`)
- **License**: Creative Commons CC0 1.0 Universal (Public Domain Dedication).
- **Attribution**: Offline acoustic demonstration track included for initial playback diagnostics and audio pipeline verification.
- **Summary**: No copyright reserved; dedicated to the public domain worldwide.

---

## 4. Open-Source Software Packages & Libraries

### Flutter Framework & Engine
- **Copyright**: The Flutter Authors.
- **License**: BSD 3-Clause License.

### Audio Pipeline
- **`just_audio` / `just_audio_windows`**: Copyright Ryan Heise. Licensed under the MIT License.
- **`audio_service`**: Copyright Ryan Heise. Licensed under the MIT License.
- **`audio_session`**: Copyright Ryan Heise. Licensed under the MIT License.
- **`audio_metadata_reader`**: Copyright Loïc Sharma. Licensed under the MIT License.

### Local Database & File System
- **`sqflite` / `sqflite_common_ffi`**: Copyright Alexandre Roux (Tekartik). Licensed under the MIT License.
- **`path_provider`**: Copyright The Chromium Authors / Flutter Authors. Licensed under the BSD 3-Clause License.
- **`file_picker`**: Copyright Miguel Ruivo. Licensed under the MIT License.
- **`permission_handler`**: Copyright Baseflow. Licensed under the MIT License.

---

## 5. Offline Privacy & Transparency Guarantee

SONIQO is engineered with a strict 100% offline commitment:
- **Zero Network Calls**: The application contains no background telemetry, analytics, ad networks, tracking SDKs, or cloud synchronization endpoints.
- **Local Data Only**: All user configurations, play counts, favorites, equalizers, custom presets, and mood tags remain strictly on device storage in local SQLite databases (`soniqo_library.db`).
- **Storage Safety**: The Audio Tag & Artwork Editor utilizes an atomic copy-verify-write staging pipeline ensuring that physical files on user storage are never corrupted.
