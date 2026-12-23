# PlasmaCube 3D V0.1.2 (Thick 3D Slabs, 1/2/3+ Desktops, Unified Settings UI, Inline Browse KCM, ROCK Easter Egg & Linux/FreeBSD Native Packaging) Detailed Technical Changelog

> [!NOTE]
> **ISA-88 Qualification Status:** `V0.1.2` — **LINUX 100.0% QUALIFIED (`28/28`) / FREEBSD OPEN FOR BARE-METAL (`0/28`)** ([`FAT/2026-12-23 FAT 0.1.2.txt`](../FAT/2026-12-23%20FAT%200.1.2.txt), `56` numbered tests + `2` crash gates across **Linux KDE Plasma 6** and **FreeBSD 15.x KDE Plasma 6** — `12 [ok]`, `16 [ko->ok]`, `0 [ko]`, `0 [ko->test]`, `28 [  ]` FreeBSD bare-metal community verification)  
> **Release Tag:** `V0.1.2` (`2026-12-23`) | **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`)

---

## 1. Branding, Visual Assets & 100% English Localization

- **Project Rebranding:** Renamed display name to **PlasmaCube 3D** (`Id: cube3dwindows`, repository `https://github.com/sergiomelas/PlasmaCube3D`) with two high-resolution project banners (`PlasmaCube3D - GitHub.png` and `PlasmaCube3D - Social.png`).
- **100% English Codebase & WayPlank-Style GPL Headers:** Standardized all source files, comments, UI labels, builders, and documentation to English, applying WayPlank-style GPL headers (`Sergio Melas` only on brand-new files; `Sergio Melas` followed by upstream KDE author `Vlad Zahorodnii` with exact original `2022`/`2023`/`2024` years on derived files).

---

## 2. 1, 2 & 3+ Virtual Desktop Geometry Modes (`Cube.qml`, `CubeFace.qml`, `main.qml`)

- **Removed Minimum 3-Desktop Restriction:** Enabled PlasmaCube 3D on **1**, **2**, and **3+** virtual desktops:
  - **1 Desktop:** Renders a single centered rotatable 3D desktop slab with face opacity automatically locked to `100%` opaque.
  - **2 Desktops:** Renders a flush back-to-back `180°` two-sided 3D slab with zero gap/Z-fighting and face opacity automatically locked to `100%` opaque.
  - **3+ Desktops:** Preserves the classic polygonal prism geometry with configurable `CubeFaceDisplacement` (`0–500 px`), `FaceOpacity` (`10–100%`), and no top/bottom caps.
- **Extended Vertical Camera Orbit (`CubeCameraController.qml`) & Default Skydome:** Expanded vertical pitch range from stock `-30°..+30°` to `-80°..+80°` (equator = `0°`, staying clear of `±90°` pole gimbal lock) and refreshed the bundled default 360° skydome (`skydome_default.jpg`) to a seamless cloud panorama.

---

## 3. Thick 3D Screen & Window Slabs (`CubeFace.qml`, `FloatingWindow.qml`)

- **3D Parallelepiped Extrusion (`SlabThickness` `1–20 pt`):** Added solid `#Cube` backing slabs behind every desktop screen and non-dock floating window with subtly lit directional edges (`#0e1117`, `FragmentLighting`), `1.5 px` frame-geometry inset to preserve crisp rounded corners, and automatic depth clamping against `z = 0`. Transparent docks/panels (e.g. WayPlank) cleanly bypass the opaque backing box.
- **Configurable Rear Face (`BlackBackFace`):** Toggle between a **solid obsidian-black rear face** and **horizontally-mirrored extruded rear content** (`FrontFaceCulling` sharing the live `Texture` 1:1 along Z) on both desktop screens (including 1-desktop mode) and floating windows.

---

## 4. 4-Tab Settings UI, Native Qt6/KF6 KCM Plugin & 9-Language i18n (`Src/kcm/`, `po/`, `config.ui`, `main.xml`)

- **4-Tab `QTabWidget` Layout & Unified SpinBox + Slider Controls:** Organized all settings into 4 clean tabs (`3D Windows & Slabs`, `Appearance & Shadows`, `Background & Sky Sphere`, `Cube Geometry & Camera`) with 11 bidirectional `QSpinBox` + `QSlider` rows, stacked `Solid Color` vs. `Infinite Sky Sphere` pages, and `<= 2` desktop face-opacity locking.
- **Native KCM Settings Plugin (`Src/kcm/cube3dwindows_config.cpp` → `kwin_cube3dwindows_config.so`):**
  - Bridges System Settings to `Src/effect/contents/config/main.xml` and `config.ui` via `KConfigLoader` + `QUiLoader` + `KLocalizedTranslator`, adding an inline **`Browse...`** file chooser (`QFileDialog`), real Dolphin `text/uri-list` drag-and-drop, a pure visual `QColorDialog` color swatch button, and live `reconfigureEffect("cube3dwindows")` over session D-Bus.
  - Standalone `.kpackage` archives automatically route Settings to KWin's built-in `kcm_kwin4_genericscripted` with C++-only buttons hidden (`visible=false` in `config.ui`), ready for KDE Store *"Get New..."* and distro-agnostic user-space installs.
- **Single-Source 9-Language Localization (`po/generate_translations.py`):** Compiles `po/{zh_CN,it,es,fr,ca,de,uk,ru}.po` (+ native English) into `contents/locale/<lang>/LC_MESSAGES/kwin_effect_cube3dwindows.mo`, localized `metadata.json`, and `i18n.js` — shared 1:1 across `.kpackage`, `.deb`, `.rpm`, and `.pkg` with zero `/usr/share/locale/` clutter. Added `FAT/Test Files/Localization/switch_lang.sh` for live multi-language verification.

---

## 5. Hidden Easter Egg — Rock Mode (`ScreenView.qml`, `FloatingWindow.qml`)

- **Trigger & Clean Teardown:** Typing `ROCK` while the cube is open activates Rock Mode (exiting cleanly on `ROCK`, `Esc`, or closing the cube with full audio and timer teardown).
- **Live Free Rock Streams:** Dynamically loads `QtMultimedia` (`MediaPlayer` + `AudioOutput`) streaming **SomaFM — Metal Detector** and **Radio Paradise — Rock Mix** (`[N]` switch station, `[M]` mute), with graceful visual-only fallback when offline or if `QtMultimedia` is not installed.
- **Audio-Synced 3D Visuals & Credits Marquee:** Drives multi-band `+Z` window equalizer waves, cycling stage-light slab edge reflections, and a smooth right-to-left scrolling marquee crediting both **Sergio Melas** and **Vlad Zahorodnii** (KDE Plasma 6 official Desktop Cube).

---

## 6. Multi-OS Build Infrastructure (`builders/{kde,linux,bsd}/` → `build/{kde,linux,bsd}/`)

- **Universal KDE Store KPackage (`builders/kde/` → `build/kde/`):**
  - `builders/kde/BuildKPackage.sh` (100% pure POSIX `/bin/sh`) compiles 9-language translations, enforces all 4 automated Quality Gates, builds the single universal `build/kde/cube3dwindows_0.1.2.kpackage` (zero C++ deps), and cleans up `build/locale/` and temporary staging on exit.
- **Linux Native Builds (`builders/linux/` → `build/linux/`):**
  - `builders/linux/BuildBin.sh` compiles only `build/linux/kwin_cube3dwindows_config.so` via CMake (`-Wall -Wextra`, zero `extra-cmake-modules` required).
  - `builders/linux/BuildDeb.sh` calls `BuildKPackage.sh` + `BuildBin.sh` to build `build/linux/kwin-effect-cube3dwindows_0.1.2_amd64.deb` (runtime libraries only; zero `-dev` runtime dependencies) with `postinst`/`prerm` live D-Bus reload.
  - `builders/linux/BuildRpm.sh` calls `BuildKPackage.sh` + `BuildBin.sh` to build `build/linux/kwin-effect-cube3dwindows-0.1.2-1.x86_64.rpm` inside a space-free `mktemp -d` `_topdir`.
- **FreeBSD Native Builds (`builders/bsd/` → `build/bsd/`, 100% Pure POSIX `/bin/sh`):**
  - `builders/bsd/BuildBsd.sh` compiles only `build/bsd/kwin_cube3dwindows_config.so` natively via `cmake` (if present) or direct `/usr/local/libexec/qt6/moc` + `c++` fallback.
  - `builders/bsd/BuildPkg.sh` calls `BuildKPackage.sh` + `BuildBsd.sh` to build native `FreeBSD:15:amd64` `build/bsd/kwin-effect-cube3dwindows-0.1.2.pkg` via `pkg create` binding local `plasma6-kwin`, `qt6-quick3d`, `kf6-kcmutils`, `kf6-kconfig`, `kf6-kcoreaddons`, `kf6-ki18n`, and `qt6-tools` versions.
- **Documentation & Qualification Suite:** Added WayPlank-style [`builders/README.md`](../builders/README.md), [`build/README.md`](../build/README.md), compile-time dependency guides in [`README.md`](../README.md), ISA-88 [`FAT/`](../FAT/) protocol + lifetime bug register, and [`Changelogs/`](.).
