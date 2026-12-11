# PlasmaCube 3D V0.1.1 (Initial Alpha — 3D Floating Windows, Shadows, Dock Elevation & Infinite Sky-Sphere) Changelog

> [!NOTE]
> **Release Type:** Initial Alpha (`tag: V0.1.1`, `2026-12-11`)  
> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`)  
> **Upstream Base:** Derived from KDE Plasma 6's official KWin `cube` effect (Copyright © 2022–2024 Vlad Zahorodnii, `GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL`)

---

## 1. Core 3D Floating Windows Architecture (`Src/`)

- **Standalone KWin 6 Declarative Effect (`Id: cube3dwindows`):** Cloned KDE Plasma 6's stock QML `cube` effect into a self-contained pure QML + QtQuick3D effect that coexists cleanly alongside the stock `cube` effect without modifying upstream system files.
- **Layered `+Z` Floating Windows (`FloatingWindow.qml`, `CubeFace.qml`):**
  - Separated each cube face into an unscaled `1:1` logical-pixel `CubeFace` node with a `z = 0` wallpaper base plane (`DesktopBaseView.qml`) and live `Repeater3D` child `Model { source: "#Rectangle" }` planes for every visible window.
  - Added per-face normalized `stackingOrder` elevation (`WindowElevationStep`, `MaxTotalElevation` compression), `PrincipledMaterial` unlit live `KWinComponents.WindowThumbnail` textures, depth-bias sorting, HiDPI `bufferGeometry` support for CSD shadows, and optional `ClipOverhangingWindows` edge clipping.
- **Dedicated Panel & Dock Elevation:** Added `DockElevation` and `FloatDocksAboveWindows` so Plasma panels and docks (such as WayPlank) elevate cleanly along `+Z`.
- **Projected Base-Plane Shadows (`DesktopBaseView.qml`):** Rendered animated `Kirigami.ShadowedRectangle` drop shadows onto the `z = 0` desktop plane underneath lifted windows (`ShowWindowShadows`, `ShadowOpacity`) with dynamic blur/offset scaling.
- **Smooth Enter / Exit Animation:** Smoothly animated `elevationProgress` (`0 → 1` on open, `1 → 0` on close, configurable via `AnimateElevation`).

---

## 2. Infinite 360° Sky-Sphere Backdrop & Settings UI

- **360° Sky-Sphere (`ScreenView.qml`):** Mapped custom PNG/JPG/WebP/HDR/EXR bitmaps onto an infinite `SceneEnvironment.SkyBox` with `TonemapModeNone`, RFC-3986 path encoding (supporting spaces and brackets), bundled seamless starfield fallback (`skydome_default.jpg`), and live `SkySphereBlur`, `SkySphereRotation`, and `SkySphereBrightness` controls.
- **System Settings Integration (`main.xml`, `config.ui`):** Exposed all 3D elevation, dock, shadow, opacity, sky-sphere, and camera settings through KConfigXT XML and Qt Designer UI, plus default activation shortcut `Meta+Shift+C`.

---

## 3. Initial Linux Build & Packaging Pipeline

- **`builders/linux/BuildBin.sh`:** Implemented the 4-Gate automated Quality Firewall (Gate 1 `metadata.json`/`VERSION` parity, Gate 2 XML + `main.xml` ↔ `config.ui` parity, Gate 3 live Qt 6 `QQmlEngine` compilation across all QML files, Gate 4 portability/hygiene scan) and `.kpackage` assembly.
- **`builders/linux/BuildDeb.sh`:** Generated `build/linux/kwin-effect-cube3dwindows_0.1.1_all.deb` installing under `/usr/share/kwin-wayland/effects/cube3dwindows/` with `postinst`/`prerm` D-Bus reload hooks.
