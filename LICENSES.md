# Open-Source Licenses & Attribution

SONIQO is an offline local-music player for Android built with Flutter.
All software components, fonts, icons, and audio assets included or referenced in SONIQO comply with open-source and free distribution licensing standards (OFL, Apache 2.0, MIT, BSD, or CC0).

---

## 1. Typography & Fonts

### SIL Open Font License (OFL) 1.1
The following typeface families referenced by SONIQO's Themed Worlds are open-source and licensed under the **SIL Open Font License, Version 1.1**:

- **Fraunces**: Designed by Undercase Type (Phaedra Charles, Flavia Zimbardi). Copyright 2020 The Fraunces Project Authors. Licensed under OFL 1.1.
- **JetBrains Mono**: Designed by Philipp Nurullin, Konstantin Bulenkov. Copyright 2020 JetBrains s.r.o. Licensed under OFL 1.1 / Apache 2.0.
- **Syne**: Designed by Lucas Descroix, Bonjour Monde. Copyright 2020 The Syne Project Authors. Licensed under OFL 1.1.
- **Instrument Serif**: Designed by Rodrigo Fuenzalida, Jordan Bell. Copyright 2021 The Instrument Serif Authors. Licensed under OFL 1.1.
- **Cinzel**: Designed by Natanael Gama. Copyright 2012 Natanael Gama. Licensed under OFL 1.1.
- **Space Mono**: Designed by Colophon Foundry. Copyright 2016 Google Inc. Licensed under OFL 1.1.
- **Cormorant Garamond**: Designed by Christian Thalmann (Catharsis Fonts). Copyright 2015 Christian Thalmann. Licensed under OFL 1.1.
- **Outfit**: Designed by Brand New Type. Copyright 2021 Outfit Project Authors. Licensed under OFL 1.1.

*OFL Permission Notice*: Permission is hereby granted, free of charge, to any person obtaining a copy of the Font Software, to use, study, copy, merge, embed, modify, redistribute, and sell modified and unmodified copies of the Font Software, subject to the conditions of the OFL.

---

## 2. Iconography & Visual Assets

### Material Symbols & Icons
- **Copyright**: Google LLC.
- **License**: Apache License, Version 2.0.
- **Usage**: Semantic icons across SONIQO player, navigation bars, and settings controls.

### Procedural Vector Shaders & Canvas Artwork
- **Copyright**: 2026 SONIQO Project Contributors.
- **License**: Apache License, Version 2.0 / MIT.
- **Description**: 10 procedural vector hero scenes (`ThemedHeroScene`) and 10 custom vinyl disc skin shaders (`ThemedDiscPainter`) generated purely through Flutter's vector canvas math with zero raster external image dependencies.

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
