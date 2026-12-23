# PlasmaCube 3D — Desktop Cube (3D Windows) for KDE Plasma 6

![PlasmaCube 3D Banner](PlasmaCube3D%20-%20GitHub.png)

**Author / Maintainer:** Sergio Melas (`sergiomelas@gmail.com`)  
**Repository:** https://github.com/sergiomelas/PlasmaCube3D  
**KDE Store:** https://store.kde.org/p/2385651 *(install directly via System Settings → Desktop Effects → **Get New…**)*  
**KWin Effect ID:** `cube3dwindows`  
**Stack:** Pure QML + QtQuick3D effect (`Src/effect/`) + lightweight Qt6/KF6 C++ Settings KCM plugin (`Src/kcm/`)  
**Platforms:** KDE Plasma 6 / KWin 6 on **Linux** (`.deb`, `.rpm`, `.kpackage`) and **FreeBSD** (`.pkg`, `.kpackage`)  
**Upstream Base:** Derived from KDE Plasma 6's official KWin `cube` effect (Copyright © 2022–2024 Vlad Zahorodnii, `GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL`)  
**Documentation:** [User Guide](Documentation/USER_GUIDE.md) • [ISA-88 Architecture](Documentation/Architecture/README.md) • [C++ KCM HAL Spec](Documentation/Architecture/HAL_KCM_NATIVE_HELPER.md) • [Build System](builders/README.md) • [Prebuilt Packages](build/README.md) • [ISA-88 FAT](FAT/2026-12-23%20FAT%200.1.2.txt) • [Bug Register](FAT/PLASMACUBE3D_LIFETIME_BUG_REGISTER.md) • [Changelogs](Changelogs/CHANGELOG_v0.1.2.md)

---

## Screenshots

![PlasmaCube 3D — 3D Floating Windows Cube over Infinite 360° Sky-Sphere](Screenshots/1.png)

<details>
<summary><b>Click to view Thick 3D Window &amp; Screen Slabs (angled 3D extrusion &amp; WayPlank dock elevation)</b></summary>

<br>

*Angled view showcasing thick 3D window slabs with lit extruded edges floating above translucent cube faces, paired with elevated WayPlank docks and infinite sky-sphere panorama.*

![PlasmaCube 3D — Thick 3D Window Slabs](Screenshots/2.png)

</details>

<details>
<summary><b>Click to view Overhanging 3D Floating Windows (unclipped windows protruding beyond cube face edges)</b></summary>

<br>

*With `Clip overhanging windows to cube face edges` unchecked, windows dragged partially off-screen extend freely into 3D space as full thick floating slabs.*

![PlasmaCube 3D — Overhanging 3D Floating Windows](Screenshots/3.png)

</details>

---

## Key Features

- **True 3D Floating Windows (`+Z` Layers) & Thick 3D Slabs:** Every visible window and desktop screen is rendered as a thick 3D parallelepiped (`#Cube` backing slab with subtly lit extruded edges, configurable via a unified `1–20 pt` spinbox + slider) paired with a crisp unlit `KWinComponents.WindowThumbnail` front plane elevated along `+Z` by per-face normalized `stackingOrder`. Choose between a **solid obsidian-black rear face** or **horizontally-mirrored extruded rear content** on both screens (including 1-desktop mode) and floating windows.
- **Dedicated Panel / Dock Elevation:** Panels and docks (such as Plasma panels and WayPlank) have dedicated Z-elevation with an option to always float above normal/maximized windows.
- **Projected Base-Plane Shadows (`z = 0`):** Soft drop shadows projected directly onto the desktop face underneath lifted windows, animated smoothly with Z-elevation and zero Z-fighting.
- **Infinite 360° Sky-Sphere Backdrop:** Supports any custom PNG, JPG, WebP, HDR, or EXR bitmap mapped onto an infinite sphere (`SceneEnvironment.SkyBox` with `TonemapModeNone`), with configurable blur, rotation, brightness, a bundled seamless 360° skydome fallback (`skydome_default.jpg`), and an inline **Browse…** file chooser button right inside System Settings (alongside manual path/URL entry and Dolphin drag-and-drop).
- **1, 2 & 3+ Virtual Desktops Supported:**
  - **1 Desktop:** Rotatable 3D desktop slab with configurable obsidian-black or horizontally-mirrored rear face.
  - **2 Desktops:** Back-to-back opaque 3D slab (`180°` flip) with face opacity automatically locked to `100%` opaque.
  - **3+ Desktops:** Classic 3D prism/cube with configurable face opacity (`10%–100%`).
- **Smooth Enter/Exit Z-Animation:** Windows smoothly lift off the desktop on activation and land back flush on close.
- **Multi-Monitor, HiDPI & Overhang Clipping:** 1:1 logical-pixel `CubeFace` node with automatic HiDPI rasterization, `bufferGeometry` support for CSD/dock shadows, and optional clipping to face edges.
- **Monolithic Multi-Language Support (9 Languages):** Native KDE `contents/locale/` translations (`en`, `zh_CN`, `it`, `es`, `fr`, `ca`, `de`, `uk`, `ru`) compiled from a single Python source of truth ([`po/generate_translations.py`](po/generate_translations.py)) into both the standalone `.kpackage` (via KWin's `KLocalizedTranslator`) and `.deb`/`.rpm`/`.pkg` with zero `/usr/share/locale/` clutter.
- **Native System Settings Integration:** Full 4-tab configuration UI in *System Settings → Window Management → Desktop Effects* powered by the bundled `kwin_cube3dwindows_config.so` KCM plugin (`Src/kcm/` + `Src/effect/contents/config/main.xml` + `Src/effect/contents/ui/config.ui`) with unified SpinBox + Slider controls, live visual color swatch picker, Dolphin drag-and-drop, and inline `Browse...` file chooser.

---

## Repository Layout

```text
.
├── Src/
│   ├── effect/                  # KWin/Effect QML + QtQuick3D + KConfigXT sources (Id: cube3dwindows)
│   │   ├── metadata.json
│   │   └── contents/
│   │       ├── config/main.xml
│   │       └── ui/{main,ScreenView,Cube,CubeFace,DesktopBaseView,FloatingWindow,
│   │               CubeCameraController,PlaceholderView}.qml
│   │              config.ui, constants.js, skydome_default.jpg
│   └── kcm/                     # Native Qt6/KF6 Settings KCM plugin (Browse... + visual color chooser)
│       ├── CMakeLists.txt
│       └── cube3dwindows_config.cpp
├── builders/
│   ├── README.md                # Multi-OS build infrastructure, compile deps & 4 Quality Gates
│   ├── kde/
│   │   └── BuildKPackage.sh     # POSIX /bin/sh 4-Gate Firewall + universal KDE Store .kpackage (0 C++ deps)
│   ├── linux/
│   │   ├── BuildBin.sh          # Native Linux Qt6/KF6 KCM library (kwin_cube3dwindows_config.so)
│   │   ├── BuildDeb.sh          # Debian/Ubuntu .deb package (arch-native)
│   │   └── BuildRpm.sh          # Fedora/openSUSE .rpm package (arch-native)
│   └── bsd/
│       ├── BuildBsd.sh          # POSIX /bin/sh native FreeBSD Qt6/KF6 KCM library (.so)
│       └── BuildPkg.sh          # Native FreeBSD pkg(8) .pkg package
├── build/
│   ├── README.md                # Prebuilt KDE / Linux / FreeBSD deliverables guide
│   ├── kde/                     # Universal OS-agnostic .kpackage (KDE Store / Linux / FreeBSD)
│   ├── linux/                   # kwin_cube3dwindows_config.so, .deb, .rpm (with native Linux KCM .so)
│   └── bsd/                     # kwin_cube3dwindows_config.so, .pkg (with native FreeBSD KCM .so)
├── Documentation/
│   ├── Architecture/            # ISA-88 Architecture specs & Mermaid diagrams
│   │   ├── README.md            # Master 3-Zone Architecture Overview
│   │   ├── HAL_KCM_NATIVE_HELPER.md  # Sole C++ HAL helper (Src/kcm/) spec
│   │   └── SCENE3D_RENDER_ENGINE.md  # Zone 1 QtQuick3D scene engine spec
│   └── USER_GUIDE.md            # Complete end-user handbook
├── po/                          # Single-source monolithic translations (9 languages: generate_translations.py + .po/.pot)
├── FAT/
│   ├── Test Files/Localization/switch_lang.sh  # Hot-launch Settings KCM in any supported locale
│   ├── 2026-12-06 FAT 0.1.0.txt # Frozen V0.1.0 baseline FAT (100% Linux)
│   ├── 2026-12-11 FAT 0.1.1.txt # Frozen V0.1.1 alpha FAT (100% Linux)
│   ├── 2026-12-23 FAT 0.1.2.txt # Active V0.1.2 ISA-88 Multi-OS FAT protocol
│   ├── Template/FAT Template.txt
│   └── PLASMACUBE3D_LIFETIME_BUG_REGISTER.md
├── Changelogs/
│   ├── CHANGELOG_v0.1.0.md
│   ├── CHANGELOG_v0.1.1.md
│   └── CHANGELOG_v0.1.2.md
├── Screenshots/                 # Showcase screenshots (1.png, 2.png, 3.png)
├── VERSION                      # Single Source of Truth release version
├── COPYING                      # GPL-2.0 / GPL-3.0 license
└── README.md                    # This document
```

---

## Runtime Requirements

End users installing prebuilt `.deb`, `.rpm`, or `.pkg` packages do **not** need compilers or `-dev` headers — only standard KDE Plasma 6 runtime libraries (already present on any Plasma 6 desktop):

- **KDE Plasma 6 / KWin 6:** `kwin-common` + `kwin-wayland`/`kwin-x11` (Linux) or `plasma6-kwin` (FreeBSD)
- **QtQuick3D QML module:** `qml6-module-qtquick3d` (Debian/Ubuntu), `qt6-qtquick3d` (Fedora/openSUSE), or `qt6-quick3d` (FreeBSD)
- **Qt6 / KF6 KCM runtime libraries:** `libkf6kcmutils6`, `libkf6configcore6`, `libkf6configgui6`, `libkf6coreaddons6`, `libkf6i18n6`, `libqt6uitools6` (Debian/Ubuntu) or `kf6-kcmutils`, `kf6-kconfig`, `kf6-kcoreaddons`, `kf6-ki18n`, `qt6-tools` (FreeBSD)
- **Optional (Easter egg audio):** `qml6-module-qtmultimedia` (Debian/Ubuntu) / `qt6-multimedia` (FreeBSD)
- **Virtual Desktops:** 1, 2, 3, or more virtual desktops configured in *System Settings → Window Management → Virtual Desktops*

---

## Compile-Time Dependencies (Building From Source)

Development headers (`-dev` / `-devel`) and build tools are required **only** when compiling `kwin_cube3dwindows_config.so` and building packages yourself (they are **not** runtime package dependencies):

### Debian / Ubuntu / KDE Neon
```bash
sudo apt install \
  build-essential cmake python3 gettext libxml2-utils dpkg-dev \
  libkf6kcmutils-dev libkf6config-dev libkf6coreaddons-dev libkf6i18n-dev qt6-tools-dev
# Optional: full Qt 6 QQmlEngine compile check (Gate 3) and RPM builder
sudo apt install python3-pyqt6.qtqml rpm
```

### Fedora
```bash
sudo dnf install \
  gcc-c++ cmake python3 libxml2 rpm-build \
  kf6-kcmutils-devel kf6-kconfig-devel kf6-kcoreaddons-devel qt6-qttools-devel qt6-qtbase-devel
```

### openSUSE Tumbleweed / Slowroll
```bash
sudo zypper install \
  gcc-c++ cmake python3 libxml2-tools rpm-build \
  kf6-kcmutils-devel kf6-kconfig-devel kf6-kcoreaddons-devel qt6-tools-devel qt6-base-devel
```

### FreeBSD 14.x / 15.x / GhostBSD
FreeBSD's base `c++` (`clang++`) and standard Qt6/KF6 ports already include headers and `/usr/local/libexec/qt6/moc` — `cmake` is optional (if absent, `builders/bsd/BuildBsd.sh` compiles directly with `moc` + `c++`):
```sh
sudo pkg install \
  python3 plasma6-kwin qt6-quick3d qt6-tools \
  kf6-kcmutils kf6-kconfig kf6-kcoreaddons
# Optional: cmake (used automatically if installed) and libxml2 (xmllint)
sudo pkg install cmake libxml2
```

---

## 1. Building Packages

Run builders sequentially from the repository root (see [`builders/README.md`](builders/README.md) for full details):

```bash
# Universal — Standalone KDE Store .kpackage (Linux & FreeBSD, zero C++ compiler needed)
/bin/sh ./builders/kde/BuildKPackage.sh

# Linux — Debian/Ubuntu (.deb + Linux KCM .so + universal .kpackage)
./builders/linux/BuildDeb.sh

# Linux — Fedora/openSUSE (.rpm)
./builders/linux/BuildRpm.sh

# FreeBSD — Native pkg(8) archive (.pkg + FreeBSD KCM .so + universal .kpackage)
/bin/sh ./builders/bsd/BuildPkg.sh
```

---

## 2. Installation

### Linux — Debian / Ubuntu (`.deb`)

```bash
sudo apt install ./build/linux/kwin-effect-cube3dwindows_*_amd64.deb
```

Installs the QML effect to `/usr/share/kwin-wayland/effects/cube3dwindows/`, the native Settings KCM plugin to `/usr/lib/<multiarch>/qt6/plugins/kwin/effects/configs/kwin_cube3dwindows_config.so`, and automatically reloads the effect in active KWin sessions.

Remove:
```bash
sudo apt remove kwin-effect-cube3dwindows
```

### Linux — Fedora / openSUSE (`.rpm`)

```bash
sudo dnf install ./build/linux/kwin-effect-cube3dwindows-*.x86_64.rpm      # Fedora
sudo zypper install ./build/linux/kwin-effect-cube3dwindows-*.x86_64.rpm   # openSUSE
```

### FreeBSD / GhostBSD (`.pkg`)

```sh
sudo pkg add -f ./build/bsd/kwin-effect-cube3dwindows-*.pkg
```

Installs the QML effect to `/usr/local/share/kwin-wayland/effects/cube3dwindows/` (with a compatibility symlink at `/usr/local/share/kwin/effects/cube3dwindows` for `kwin_x11`), the native Settings KCM plugin to `/usr/local/lib/qt6/plugins/kwin/effects/configs/kwin_cube3dwindows_config.so`, and automatically reloads the effect in the active KWin session if present.

> [!NOTE]
> **FreeBSD Bare-Metal Community Testing Welcome:** Native `.pkg` packaging, `/usr/local/share/kwin-wayland/effects/` installation, D-Bus live reload, and the native Qt6/KF6 C++ Settings KCM were verified in a FreeBSD 15.1 VMware VM (Plasma 6.7.5). Live 3D OpenGL rendering (`QuickSceneEffect` / QtQuick3D) on FreeBSD `kwin_wayland` requires a DRM render node (`/dev/dri/renderD128`) provided by `drm-kmod` or `nvidia-drm-kmod` on bare-metal GPUs (FreeBSD ships no `vmwgfx` DRM driver and KWin 6.8's software `RenderDevice` requires Linux-only `/dev/udmabuf`, so VMware guests fall back to `QPainter`). FreeBSD Session 2 in [FAT 0.1.2](FAT/2026-12-23%20FAT%200.1.2.txt) is intentionally kept open for bare-metal verification — if you run KDE Plasma 6 on bare-metal FreeBSD with Intel, AMD, or NVIDIA graphics, please test and share your results via [GitHub Issues](https://github.com/sergiomelas/PlasmaCube3D/issues).

### KDE Store & Standalone `.kpackage` Installation (Linux & FreeBSD — No `sudo`)

PlasmaCube 3D is published on the **KDE Store** ([store.kde.org/p/2385651](https://store.kde.org/p/2385651)): open **System Settings → Window Management → Desktop Effects → Get New…**, search for **`PlasmaCube`**, and click **Install**.

The standalone `.kpackage` archive (`cube3dwindows_*.kpackage`) installs cleanly into `~/.local/share/kwin/effects/cube3dwindows/` with **zero compiled binaries required** — it automatically routes System Settings through KWin 6's built-in `kcm_kwin4_genericscripted` loader (hiding the C++-only `Browse...` / color-chooser buttons while keeping all 4 tabs, all 9 languages, sliders, spinboxes, hex color input, and manual / Dolphin *Copy Location* sky-sphere path entry 100% functional). For the native inline `Browse...` file chooser, Dolphin drag-and-drop, and visual color swatch chooser, install the system `.deb`, `.rpm`, or `.pkg` package above.

```bash
# Install standalone .kpackage (recommended for user-space / Arch / NixOS / Gentoo / SteamOS / FreeBSD)
kpackagetool6 --type KWin/Effect --install ./build/kde/cube3dwindows_*.kpackage

# Upgrade after a new release
kpackagetool6 --type KWin/Effect --upgrade ./build/kde/cube3dwindows_*.kpackage

# Remove user-space copy
kpackagetool6 --type KWin/Effect --remove cube3dwindows
```

*(Note: A user-space install in `~/.local/share/kwin/effects/cube3dwindows/` overrides system-wide `.deb`/`.rpm`/`.pkg` QML files. Remove the user-space copy when testing system packages.)*

---

## 3. Activation, Controls & Live Reload

### Enable in System Settings
1. Open **System Settings → Window Management → Desktop Effects**.
2. Optionally disable the stock **Cube** effect (`cube`).
3. Enable **PlasmaCube 3D (3D Windows)** (`cube3dwindows`) and click its configure icon to adjust Z-elevation, slab thickness, dock/WayPlank height, shadows, face opacity, rear-face mode, and pick a custom 360° sky-sphere bitmap via the **Browse…** button.

### Live Reload in KWin
```bash
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect cube3dwindows
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect cube3dwindows
```
*(Note: KWin 6 caches already-loaded QML files in RAM for the duration of the compositor session; after upgrading an already-opened effect, log out and back in to ensure fresh QML compilation.)*

### Default Controls
- **Toggle effect:** `Meta+Shift+C` (customizable in *System Settings → Shortcuts → KWin → Toggle PlasmaCube 3D (3D Windows)*)
- **Orbit / Zoom:** Mouse drag + scroll wheel
- **Switch desktop:** `←` / `→` arrow keys, click any face/window, or `Enter` / `Space`
- **Cancel:** `Esc`

---

## 4. Live QML Diagnostics

- **Linux (Wayland):**
  ```bash
  journalctl --user -u plasma-kwin_wayland -f
  ```
- **FreeBSD:** inspect `~/.local/share/sddm/wayland-session.log` or the terminal running `startplasma-wayland`.
