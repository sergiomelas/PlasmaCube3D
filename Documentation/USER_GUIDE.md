# PlasmaCube 3D — User Guide

> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`) © 2026  
> **KWin Effect ID:** `cube3dwindows` • **Target:** KDE Plasma 6 / KWin 6 (Linux & FreeBSD)  
> **Architecture Docs:** [`Documentation/Architecture/README.md`](Architecture/README.md) • **Repository Root:** [`README.md`](../README.md)

---

## 1. Installation

### Linux — Debian / Ubuntu / KDE Neon (`.deb`)
```bash
sudo apt install ./build/linux/kwin-effect-cube3dwindows_0.1.2_amd64.deb
```
- Installs the QML/QtQuick3D effect to `/usr/share/kwin-wayland/effects/cube3dwindows/` and the native Settings KCM plugin to `/usr/lib/<multiarch>/qt6/plugins/kwin/effects/configs/kwin_cube3dwindows_config.so`.
- Uninstall cleanly at any time with `sudo apt remove kwin-effect-cube3dwindows`.

### Linux — Fedora / openSUSE (`.rpm`)
```bash
sudo dnf install ./build/linux/kwin-effect-cube3dwindows-0.1.2-1.x86_64.rpm      # Fedora
sudo zypper install ./build/linux/kwin-effect-cube3dwindows-0.1.2-1.x86_64.rpm   # openSUSE
```

### FreeBSD 14.x / 15.x & GhostBSD (`.pkg`)
```sh
sudo pkg add -f ./build/bsd/kwin-effect-cube3dwindows-0.1.2.pkg
```
- Installs the effect to `/usr/local/share/kwin-wayland/effects/cube3dwindows/` (with a `kwin_x11` compatibility symlink at `/usr/local/share/kwin/effects/cube3dwindows`) and the native Settings KCM plugin to `/usr/local/lib/qt6/plugins/kwin/effects/configs/kwin_cube3dwindows_config.so`.
- Uninstall with `sudo pkg delete kwin-effect-cube3dwindows`.

> [!NOTE]
> **Upgrading in an Active Plasma Session:** KWin 6 caches already-compiled QML files in RAM for the duration of the session. After upgrading a package while Plasma is running, **Log Out and Log Back In** if you had already opened PlasmaCube 3D during that session. Also ensure no stale user-space copy exists in `~/.local/share/kwin/effects/cube3dwindows/` (`kpackagetool6 --type KWin/Effect --remove cube3dwindows`).

---

## 2. Enabling & Controls

1. Open **System Settings → Window Management → Desktop Effects**.
2. Enable **PlasmaCube 3D (3D Windows)** (you may optionally disable KDE's stock **Cube** effect).
3. Click the **Configure** icon next to **PlasmaCube 3D** to customize all 3D parameters.

### Default Keyboard & Mouse Controls
- **Toggle Cube:** `Meta+Shift+C` *(customizable in System Settings → Shortcuts → KWin → Toggle PlasmaCube 3D (3D Windows))*
- **Orbit Camera:** Left-click and drag in any direction
- **Zoom In / Out:** Mouse scroll wheel
- **Next / Previous Desktop:** `←` / `→` arrow keys
- **Switch to Focused Face / Window:** Click any cube face or floating 3D window, or press `Enter` / `Space`
- **Cancel & Return:** `Esc`

---

## 3. Virtual Desktop Geometry Modes (1, 2 & 3+ Desktops)

Unlike the classic KDE Cube (which requires at least 3 virtual desktops), PlasmaCube 3D adapts automatically to any desktop count configured in **System Settings → Window Management → Virtual Desktops**:

- **1 Virtual Desktop:** Displays your desktop as a centered, freely rotatable thick 3D slab with floating 3D windows. Face opacity is automatically locked to `100%` opaque.
- **2 Virtual Desktops:** Displays Desktop 1 and Desktop 2 flush back-to-back (`180°` flip) on one unified thick 3D slab with face opacity automatically locked to `100%` opaque.
- **3 or More Virtual Desktops:** Displays a classic 3D prism/cube (triangle, square, pentagon, hexagon, etc.) with configurable face displacement (`0–500 px`), configurable face opacity (`10%–100%`), and clean open top/bottom edges.

---

## 4. Configuration Reference (System Settings)

All numeric controls provide both a **precision SpinBox** and a **live Slider** synced bidirectionally.

### 3D Window Elevation & Slabs
- **Window Z-spacing (per layer) (`0–200 px`):** Distance between consecutive stacked windows along `+Z`.
- **Maximum stack elevation (`40–800 px`):** Soft ceiling that automatically compresses spacing when many windows are open on one face.
- **Panel / Dock elevation (`0–200 px`):** Dedicated `+Z` height for Plasma panels and docks (such as WayPlank).
- **3D screen & window thickness (`1–20 pt`):** Extrusion depth of the thick 3D parallelepiped slabs on both desktop faces and floating windows.
- **Solid black rear face on 3D slabs:** When checked, slabs have a solid obsidian-black back; when unchecked, the back displays the horizontally-mirrored extruded content of the desktop/window (including in 1-desktop mode).
- **Float panels and docks above normal windows:** Keeps panels/docks elevated above normal and maximized windows.
- **Smoothly animate Z-elevation on cube open/close:** Smoothly lifts windows off the desktop on open and lands them flush on close.
- **Clip overhanging windows to cube face edges:** When checked, windows dragged past screen edges clip cleanly to the cube face; when **unchecked**, overhanging windows extend freely out past the screen edges as solid floating 3D slabs.

### Appearance & Shadows
- **Cube face opacity (`10–100%`):** Adjusts desktop plane translucency on 3+ virtual desktops (automatically locked to `100%` on 1–2 desktops).
- **Project window drop shadows onto desktop face & Shadow opacity (`0–100%`):** Renders soft animated shadows onto the `z = 0` desktop surface beneath lifted windows.

### Infinite Sky Sphere (Bitmap)
- **Background mode:** Choose **Infinite Sky Sphere (Bitmap)** or **Solid Color**.
- **Sky sphere bitmap path + `Browse...`:** Pick any PNG, JPG, WebP, HDR, or EXR equirectangular/panoramic image using the inline **`Browse...`** chooser, type a path or `file://` URL manually, or drag-and-drop a file from Dolphin. Leave empty to use the bundled seamless 360° skydome (`skydome_default.jpg`).
  - *Tip (Thumbnails in File Chooser):* If the KDE file dialog shows generic image icons instead of previews, click the **Show Preview (`🖼`)** button in the dialog's top toolbar (or press **`F12`**) — KDE remembers this preference automatically.
- **Sky sphere blur (`0–100%`), rotation (`-180°` to `+180°`), brightness (`20–300%`):** Fine-tune the infinite backdrop live.

### Cube Geometry & Camera
- **Cube face displacement (`0–500 px`):** Pushes 3+ prism faces outward from the center axis.
- **Camera distance factor (`100–500%`):** Controls initial camera zoom distance when the cube opens.
- **Invert horizontal / vertical mouse drag:** Flips camera orbit directions.

---

## 5. Hidden Easter Egg — `ROCK` Mode

While PlasmaCube 3D is open, type **`ROCK`** on your keyboard:
- Floating windows dance along the `+Z` axis in a multi-band equalizer wave while slab edges pulse with stage lighting.
- Streams free, commercial-free rock radio (**SomaFM — Metal Detector** and **Radio Paradise — Rock Mix**) if `QtMultimedia` and internet access are available (otherwise runs cleanly in visual-only mode).
- **Controls while active:** **`[N]`** switches stations, **`[M]`** toggles mute, and typing **`ROCK`** again or pressing **`Esc`** exits cleanly.

---

## 6. Taking Screenshots of the Live Cube & Diagnostics

### Capturing Screenshots Without Closing the Cube
Use Spectacle in **delayed background mode** so it captures full-screen via KWin's ScreenShot2 API without stealing focus or closing the cube:
```bash
spectacle -f -b -d 5000 -o ~/cube-screenshot.png
```
Run the command, press **`Meta+Shift+C`**, orbit the cube to your desired angle, and hold still until the 5-second timer captures the image.

### Live KWin Reload & Logs
```bash
# Reload effect without logout (note: full QML cache refresh after upgrade requires logout/login)
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect cube3dwindows
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect cube3dwindows

# Linux Wayland live logs
journalctl --user -u plasma-kwin_wayland -f
```
On FreeBSD, inspect `~/.local/share/sddm/wayland-session.log` or the terminal running `startplasma-wayland`.
