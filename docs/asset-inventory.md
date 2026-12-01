# Siyar Al-Sahaba — Asset Inventory (Phase 00)

**Date**: 2026-09-18  
**Phase**: 00 — Project Audit  
**Author**: Antigravity  
**Status**: Complete

---

## 1. Summary of Assets

The current web implementation is strictly dependency-free and asset-light. It uses zero bitmap images (PNG/JPEG/WebP) and zero audio/video files. All visual aesthetics are achieved through typography, procedural SVG vector patterns, CSS gradients, and Unicode geometric glyphs.

| Asset Category | Count | Storage Format | Delivery Mechanism | Offline Ready? |
| :--- | :---: | :--- | :--- | :---: |
| **Fonts** | 3 families | WOFF2 / TTF via Google Fonts CDN | Network request (`fonts.googleapis.com`) | ❌ Needs local bundle for Flutter |
| **Procedural SVGs** | 3 patterns | Data-URI / Inline XML | Embedded in CSS and HTML | ✅ Yes |
| **Icons & Symbols** | 3 glyphs + 1 SVG | SVG path + Unicode chars | Inline HTML / CSS | ✅ Yes |
| **Images / Photos** | 0 | None | N/A | N/A |
| **Audio Narrations**| 0 | None | N/A | N/A |

---

## 2. Typography & Fonts

The application relies on three Arabic typefaces hosted via Google Fonts:

```html
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Aref+Ruqaa:wght@400;700&family=Amiri:ital,wght@0,400;0,700;1,400&family=Amiri+Quran&display=swap" rel="stylesheet">
```

### 2.1 Font Family Details

#### 1. Aref Ruqaa
- **Weights Used**: 400 (Regular), 700 (Bold)
- **Role in App**: Display typography (`--font-display`). Used for main titles (`.hero-title`), headings (`h1`, `h2`, `h3`), section kickers (`.kicker`), and companion names.
- **Style**: Ruq'ah script calligraphy, giving an authentic historical heading style.
- **License**: SIL Open Font License 1.1 (Free for commercial and personal use).
- **Flutter Migration Plan**: Download `.ttf` files from Google Fonts and bundle in `assets/fonts/aref_ruqaa/`.

#### 2. Amiri
- **Weights Used**: 400 (Regular), 700 (Bold), 400 Italic
- **Role in App**: Body text (`--font-body`). Used for biography prose, teasers, references, timeline summaries, and interface labels.
- **Style**: Classical Naskh typeface based on the typography of the Bulaq Press (Amiri Press) in Cairo.
- **License**: SIL Open Font License 1.1.
- **Flutter Migration Plan**: Download `.ttf` files and bundle in `assets/fonts/amiri/`.

#### 3. Amiri Quran
- **Weights Used**: 400 (Regular)
- **Role in App**: Quranic typography (`--font-quran`). Used for the Basmala (`.basmala`) and Quranic ayahs throughout the hero and quotes sections.
- **Style**: Specialized classical Naskh optimized for Quranic orthography and calligraphic ligatures.
- **License**: SIL Open Font License 1.1.
- **Flutter Migration Plan**: Download `.ttf` file and bundle in `assets/fonts/amiri_quran/`.

---

## 3. Vector & Procedural Graphics

### 3.1 Background Islamic Geometric Lattice
- **Location**: `css/style.css` (line 28 on `body`)
- **Format**: Data URI SVG (96×96 px tile)
- **Code**:
  ```svg
  <svg xmlns='http://www.w3.org/2000/svg' width='96' height='96' viewBox='0 0 96 96'>
    <g fill='none' stroke='#b08a3e' stroke-opacity='.14' stroke-width='1'>
      <rect x='33' y='33' width='30' height='30'/>
      <rect x='33' y='33' width='30' height='30' transform='rotate(45 48 48)'/>
      <circle cx='48' cy='48' r='6'/>
    </g>
  </svg>
  ```
- **Visual Effect**: Seamless octagram (8-pointed Islamic star) wallpaper pattern in subtle gold line-work.
- **Flutter Plan**: Implement as a `CustomPainter` or repeatable SVG asset for background decoration.

### 3.2 Parchment Texture Noise Filter
- **Location**: `css/style.css` (line 46 on `.grain`)
- **Format**: Data URI SVG (220×220 px tile) with SVG filter
- **Code**:
  ```svg
  <svg xmlns='http://www.w3.org/2000/svg' width='220' height='220'>
    <filter id='n'>
      <feTurbulence type='fractalNoise' baseFrequency='.85' numOctaves='2'/>
    </filter>
    <rect width='220' height='220' filter='url(#n)'/>
  </svg>
  ```
- **Visual Effect**: Fixed viewport overlay with `mix-blend-mode: multiply` at 9% opacity, simulating ancient manuscript parchment texture.
- **Flutter Plan**: Use a curated seamless parchment grain PNG asset or shader to reproduce the authentic paper texture on mobile.

### 3.3 Application Favicon / Logo Icon
- **Location**: `index.html` (line 8)
- **Format**: Data URI SVG (64×64 px)
- **Code**:
  ```svg
  <svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 64'>
    <rect width='64' height='64' rx='12' fill='#241708'/>
    <g fill='none' stroke='#d4af5f' stroke-width='2.5'>
      <rect x='18' y='18' width='28' height='28'/>
      <rect x='18' y='18' width='28' height='28' transform='rotate(45 32 32)'/>
    </g>
  </svg>
  ```
- **Visual Effect**: Deep night background (`#241708`) with rounded corners and double concentric gold rotating squares forming an 8-pointed star.
- **Flutter Plan**: Base application icon (App Icon) for Android, iOS, and Web.

### 3.4 Search Icon
- **Location**: `index.html` (line 95)
- **Format**: Inline SVG 24×24, stroke `#5c4830`, stroke-width 2.

---

## 4. Unicode Glyph Inventory

The design leverages traditional Islamic and manuscript typographic glyphs directly in text:
- **`۞` (U+06DE)**: *Rub El Hizb* (Arabic Start of Rub El Hizb). Used as brand icon, section divider gem, and floating glyphs.
- **`✦` (U+2726)**: *Black Four Pointed Star*. Used as a micro-accent in buttons and ambient background.
- **`↓` (U+2193)**: *Downwards Arrow*. Used on the "Expand full biography" button.
- **`« »` (U+00AB, U+00BB)**: Arabic quotation marks (Guillemets).
- **`﴿ ﴾` (U+FD3F, U+FD3E)**: Ornate Quranic parentheses for aya citations.
- **`ﷺ` (U+FDFA)**: Sallallahu Alayhi Wasallam ligature.
- **`رضي الله عنه` / `رضي الله عنهم`**: Honorific invocations.

---

## 5. Media Requirements for Future Phases

While the current static site has no external raster images or audio, the target product vision includes:
1. **Audio Narrations (Optional/Planned)**: Audio files for reading biographies or key quotes.
2. **Offline Font Packaging**: Bundling the OFL fonts into the Flutter app binary to eliminate CDN network latency and enable 100% offline usage.
3. **App Launcher Icons**: Converting the SVG geometric star logo into complete Android (`mipmap-hdpi`, `xhdpi`, `xxhdpi`, `xxxhdpi`) and iOS (`AppIcon.appiconset`) icon sets.
