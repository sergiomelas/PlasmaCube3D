# PlasmaCube 3D V0.1.0 (Initial Flat-Windows Baseline — Upstream KDE Plasma 6 Cube Clone) Changelog

> [!NOTE]
> **Release Type:** Initial Baseline (`tag: V0.1.0`, `2026-12-06`)  
> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`)  
> **Upstream Base:** Cloned from KDE Plasma 6's official KWin `cube` effect (`/usr/share/kwin/effects/cube/`, Copyright © 2022–2024 Vlad Zahorodnii, `GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL`)

---

## 1. Baseline Architecture (2D Flattened Desktop Cube Faces)

`V0.1.0` captures the untouched KDE Plasma 6 declarative `cube` effect baseline prior to any 3D floating-window elevation, thick slabs, sky-sphere bitmap, or multi-OS packaging work:

- **Single-Texture Flat Faces (`CubeFace.qml` + `DesktopView.qml`):** Each virtual desktop face renders wallpaper, panels, and all open windows flattened into a single 2D `Item` projected onto one `#Rectangle` model (`z = 0`, zero `+Z` separation between stacked windows).
- **Classic 3+ Virtual Desktop Prism (`Cube.qml`, `main.qml`, `PlaceholderView.qml`):** Requires at least 3 virtual desktops (shows a placeholder prompt with fewer than 3 desktops) and arranges faces around a regular polygonal prism with configurable `CubeFaceDisplacement` and `DistanceFactor`.
- **Standard Camera & Backdrop (`ScreenView.qml`, `CubeCameraController.qml`, `constants.js`):** Provides mouse orbit, scroll zoom, keyboard left/right switching, solid color background, and basic upstream `SkyBox` URL support.
- **Repository Foundation (`COPYING`, `.gitignore`, `VERSION`):** Establishes GPL-2.0 / GPL-3.0 licensing, ignore rules, and Single Source of Truth `VERSION` (`Version=0.1.0`) for downstream `V0.1.1` 3D floating-window development.
