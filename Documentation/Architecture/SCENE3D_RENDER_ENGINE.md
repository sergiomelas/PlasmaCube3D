# PlasmaCube 3D — Zone 1 QtQuick3D Scene & Rendering Engine (`Src/`)

> **ISA-88 Document Control:** `DOC-ARCH-3D-003` • **Revision `1.0`** (`2026-12-23`)  
> **Parent Blueprint:** [`Documentation/Architecture/README.md`](README.md) (`DOC-ARCH-MASTER-001`)  
> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`) © 2026  
> **Upstream Base:** Derived from KDE Plasma 6 KWin `cube` effect (Copyright © 2022–2024 Vlad Zahorodnii)

---

## 1. Zone 1 QtQuick3D Scene Hierarchy

Every file inside `Src/` is 100% OS-agnostic declarative QML, JavaScript, and KConfigXT XML executed by KWin 6's embedded Qt 6 / QtQuick3D compositor engine.

```mermaid
flowchart TD
    MAIN["main.qml (KWinComponents.SceneEffect) — Meta+Shift+C, ScreenEdge, VirtualDesktopModel"]
    MAIN --> SV["ScreenView.qml (Per-Monitor View3D + PerspectiveCamera + Keyboard/Mouse + Rock Mode)"]

    SV --> ENV["SceneEnvironment — SkyBox (skydome_default.jpg or custom RFC-3986 bitmap, TonemapModeNone) OR Solid Color"]
    SV --> LIGHTS["Dual DirectionalLights — Subtle Slab Edge Illumination + Rock Mode Stage-Light Pulse"]
    SV --> CAM["CubeCameraController.qml — Orbit / Zoom / QuaternionAnimation / Left-Right Rotation"]
    SV --> CUBE["Cube.qml — 1-Desktop Slab / 2-Desktop Flush 180-deg Slab / 3+ Polygonal Prism"]
    SV --> HUD["rockMarqueeBar — Smooth Right-to-Left Scrolling Credits & Station HUD"]

    CUBE --> FACE["CubeFace.qml (1:1 Logical-Pixel Node per Virtual Desktop)"]
    FACE --> BASE["basePlane (#Rectangle at z = 0) — Shared desktopBaseTexture (DesktopBaseView.qml: Wallpaper + Projected Drop Shadows)"]
    FACE --> SSLAB["screenSlab (#Cube at z < 0) — Obsidian-Black Extruded Screen Depth (1..20 pt)"]
    FACE --> RBASE["rearBasePlane (#Rectangle, FrontFaceCulling) — Horizontally-Mirrored Rear Extrusion (when BlackBackFace = false)"]
    FACE --> REP["Repeater3D (KWinComponents.WindowFilterModel per desktop & screen)"]

    REP --> FW["FloatingWindow.qml (1:1 Node per Visible Window / Dock)"]
    FW --> FPLANE["frontPlane (#Rectangle at +Z) — Shared Live KWinComponents.WindowThumbnail (PrincipledMaterial NoLighting)"]
    FW --> WSLAB["windowSlab (#Cube behind frontPlane) — Inset 1.5 px Frame Geometry (Skipped on Docks)"]
    FW --> BPLANE["backPlane (#Rectangle, FrontFaceCulling) — Horizontally-Mirrored Rear Window Face (when BlackBackFace = false)"]
```

---

## 2. Virtual Desktop Geometry Modes (`Cube.qml` & `CubeFace.qml`)

Let `N = max(1, faceCount)` and `angleTick = 360° / N`:

| Desktops (`N`) | Geometry Mode | `faceDistance` Formula | Effective Face Opacity |
| :---: | :--- | :--- | :---: |
| **`N = 1`** | Single Centered 3D Slab | `0.0` (rotates cleanly around slab center) | Locked `100%` opaque |
| **`N = 2`** | Flush Back-to-Back `180°` Slab | `max(2.0, slabThickness × 0.5 + 0.5)` (each face extrudes `slabThickness × 0.5` inward so rear slabs meet seamlessly with zero seam or Z-fighting) | Locked `100%` opaque |
| **`N ≥ 3`** | Classic Polygonal Prism (No Caps) | `0.5 × faceSize.width / tan(angleTick × π / 360) + faceDisplacement` | Configurable `10%–100%` |

---

## 3. Coordinate Mapping, `+Z` Elevation & Thick 3D Slabs

### 3.1 Logical 2D → QtQuick3D 3D Transform
Each `CubeFace` is an **unscaled 1:1 logical-pixel `Node`** (`faceSize = targetScreen logical size`), eliminating non-uniform aspect-ratio distortion. For a window rectangle `(x, y, w, h)` in screen-local 2D coordinates (`+Y` downward):

- `posX = (x + w × 0.5) - faceSize.width × 0.5`
- `posY = faceSize.height × 0.5 - (y + h × 0.5)` *(flips `+Y` upward for QtQuick3D)*
- `scale = (max(1, w) / 100, max(1, h) / 100, 1)` *(built-in `#Rectangle` and `#Cube` primitives are `100 × 100` units)*

### 3.2 Per-Face Normalized Stacking & Compression (`CubeFace.qml`)
- `recomputeElevations()` is coalesced via a single-shot `0 ms` `Timer` (Cat B flood debouncing) so bursts of window opens/restacks run one `O(N log N)` pass per frame.
- Normal windows are sorted ascending by `stackingOrder`; when `normals.length × step > maxTotalElevation`, `effectiveStep = maxTotalElevation / normals.length` compresses layers smoothly within ceiling bounds.
- Docks/panels (`win.dock`) elevate by `dockElevation` starting either above `topNormalZ` (`FloatDocksAboveWindows = true`) or above `z = 0` (`false`).

### 3.3 Thick 3D Slabs & Zero-Cost Mirrored Rear Extrusion (`FloatingWindow.qml` & `CubeFace.qml`)
- **Front Plane:** Uses `bufferGeometry` unioned with `frameGeometry` so client-side decoration (CSD) shadows and dock margins are never clipped, textured via unlit `PrincipledMaterial` (`alphaMode: Blend`, negative `depthBias` proportional to `stackRank`).
- **Backing `#Cube` Slab & Dock Alpha-Slice Extrusion:** Normal windows use a solid `#Cube` slab inset by `1.5 px` on `frameGeometry` so rounded corners stay crisp; depth `actualSlabDepth = min(slabThickness × elevationProgress, max(0, currentZ - 1.5))` prevents piercing `z = 0`. Transparent docks/panels (`win.dock`, e.g. WayPlank and Plasma floating panels — `FAT 0.1.2 §4.3`) replace the solid box with `2..8` alpha-masked multi-slice planes reusing `windowTexture` plus a `BlackBackFace`-aware rear plane, giving real 3D thickness while keeping transparent dock margins 100% invisible.
- **Horizontally-Mirrored Rear Extrusion (`BlackBackFace = false`):** Reuses the **exact same live `Texture`** on `backPlane` / `rearBasePlane` at `0°` rotation with `Material.FrontFaceCulling`, so viewing a slab from behind displays every pixel aligned 1:1 along the Z extrusion axis with zero extra offscreen render passes.
- **Overhanging Windows (`ClipOverhangingWindows`):** When `true`, `clipX/clipY/clipRight/clipBottom` clamp both texture and slab to `[0, faceSize]`. When `false`, overhanging windows extend freely past all four face edges as full 3D floating slabs while base-plane shadows remain clipped to `DesktopBaseView`.

---

## 4. Sky-Sphere Backdrop & Hidden `ROCK` Mode (`ScreenView.qml`)

- **Infinite 360° Sky-Sphere:** Uses `SceneEnvironment.SkyBox` with `tonemapMode: SceneEnvironment.TonemapModeNone` (preventing HDR blowout on standard sRGB wallpapers). Local paths and `file://` URLs are normalized via `resolveImageUrl()` / `encodeLocalPathToFileUrl()` (RFC-3986 percent-encoding spaces, `#`, `%`, `?`, `[`, `]`), while an asynchronous `skyImageProbe` automatically falls back to bundled `skydome_default.jpg` on missing or unreadable files.
- **Hidden `ROCK` Easter Egg:** Typing `ROCK` while the cube is open toggles `rockModeActive`:
  - Dynamically instantiates `QtMultimedia` (`MediaPlayer` + `AudioOutput`) via `Qt.createQmlObject()` so systems without `QtMultimedia` degrade gracefully to visual-only Rock Mode with zero QML import errors.
  - Streams **SomaFM — Metal Detector** and **Radio Paradise — Rock Mix** (`[N]` next station, `[M]` mute) with mirror failover.
  - Drives a multi-band `+Z` equalizer wave (`rockWaveZ` phase-offset by `normCenterX` and `stackRank`), cycling stage-light slab reflections, and a seamless dual-copy scrolling marquee crediting both **Sergio Melas** and **Vlad Zahorodnii**.

---

## 5. Teardown & Concurrency Safety Invariants (5-Pillar Cat A / B / C)

- **Null/Destroyed Window Guards:** Every binding in `FloatingWindow.qml` and `DesktopBaseView.qml` guards `win !== null && !win.desktopWindow && !win.minimized && win.hidden !== true`; `WindowThumbnail` is mounted inside a `Loader` gated by `isFloatingVisible`.
- **Clean Easter Egg Teardown:** `stopRockMode()` stops `rockPlayer`, destroys the dynamic `QtMultimedia` item, resets `secretKeyBuffer`, and stops `secretBufferResetTimer` whenever the user types `ROCK` again, presses `Esc`, switches desktop, or when `effect.activated` transitions to `false`.
- **Zero Blocking Disk I/O in Render Loops:** `FrameAnimation` updates only scalar `rockTime += frameTime`; elevation recomputation is coalesced via `recomputeTimer`.
