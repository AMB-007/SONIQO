# SONIQO Themed Worlds Asset Guide & Specifications

This directory contains optional static hero backgrounds and emblem artwork for the 10 SONIQO Themed Worlds.

## Strict Offline Architecture
SONIQO is a 100% offline application. It never downloads images, fonts, or assets over a network. Every theme functions completely out-of-the-box with **procedural vector fallbacks** implemented in `lib/widgets/themed_hero_scene.dart`. Even if no WebP files are bundled in this directory, the app renders full fidelity gradients, vector disc skins, particle shaders, and typography.

## Asset Specifications

| Property | Requirement |
|---|---|
| **Resolution** | 1080 × 2400 px (9:20 aspect ratio) |
| **Format** | WebP (quality 82–86) or optimized PNG |
| **Color Space** | sRGB (8-bit per channel) |
| **Maximum File Size** | < 180 KB per file |
| **License** | CC0 (Public Domain), MIT, or Apache 2.0. No copyrighted or proprietary imagery. |

## File Naming Convention

Each of the 10 worlds can optionally define:
1. `<theme_id>_hero.webp`: Full-bleed vertical atmospheric scene.
2. `<theme_id>_disc_center.webp`: Circular album-centre emblem overlay (512 × 512 px).

### Registry of Themed Worlds

1. **Obsidian Gold** (`obsidian_gold`)
   - Mood: Champagne gold (#D4AF6A) & bronze on obsidian glass (#09090A).
   - Disc Center: Gold radial foil with engraved concentric grooves.
2. **Midnight Jazz** (`midnight_jazz`)
   - Mood: Amber glow (#E28743) and smoky club lounge (#0E0A08).
   - Disc Center: Amber-edged vintage acoustic record label.
3. **Nordic Frost** (`nordic_frost`)
   - Mood: Crystalline turquoise (#64DFDF) on deep sub-zero ice (#070B0E).
   - Disc Center: Frosted runic compass and glacier rings.
4. **Deep Ocean** (`deep_ocean`)
   - Mood: Bioluminescent cyan (#00D4E8) on abyssal trench depths (#04090F).
   - Disc Center: Concentric caustic sea-glass rings.
5. **80s Synthwave** (`synthwave_80s`)
   - Mood: Hot neon magenta (#FF2E93) and laser cyan (#00F0FF) on wireframe grid (#0B0614).
   - Disc Center: Outrun perspective sun and wireframe horizon.
6. **Vintage Lo-Fi** (`vintage_lofi`)
   - Mood: Warm sepia amber (#D97706) on shellac 78 RPM record tone (#1A100B).
   - Disc Center: Aged paper label with tape-counter typography.
7. **Bloodmoon Horror** (`bloodmoon_horror`)
   - Mood: Scarlet bloodmoon (#FF1F3D) in creeping dark fog (#0A0506).
   - Disc Center: Bloodmoon eclipse silhouette with radial micro-cracks.
8. **Matrix Hacker** (`matrix_hacker`)
   - Mood: Phosphor green (#00FF66) digital code stream on terminal black (#000A04).
   - Disc Center: Hexagonal matrix ring with circular code telemetry.
9. **Sweetheart Romance** (`sweetheart_romance`)
   - Mood: Romantic blush rose (#D63A62) and rosewood on delicate petal paper (#FFF1F4, Light mode).
   - Disc Center: Rose-gold heart cutout vinyl label.
10. **Platinum Aurora** (`platinum_aurora`)
    - Mood: Celestial emerald (#2DD4BF) and violet (#A78BFA) northern lights on titanium platinum (#060B11).
    - Disc Center: Brushed platinum concentric disc with auroral prism refraction.

## Licensing & Attribution
All procedural assets and shaders are original implementations designed for SONIQO. Any raster textures placed here must be noted with license documentation in `LICENSES.md`.

