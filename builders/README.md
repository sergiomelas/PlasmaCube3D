# PlasmaCube 3D — Multi-OS Build & Packaging System (`builders/`)

> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`) © 2026  
> **Precompiled Outputs:** [`build/README.md`](../build/README.md) • **Project Overview:** [`README.md`](../README.md)

---

## 1. Why `builders/{kde,linux,bsd}/` → `build/{kde,linux,bsd}/`? (Architectural Rationale)

PlasmaCube 3D ships two cleanly separated components under `Src/`:
1. **`Src/effect/` (100% OS-Agnostic QML + QtQuick3D + KConfigXT XML + 9-language i18n):** Runs directly inside KWin 6's embedded Qt 6 / QML engine on both Linux and FreeBSD.
2. **`Src/kcm/` (Lightweight Native Qt6/KF6 C++ Settings KCM — `kwin_cube3dwindows_config.so`):** Provides the native System Settings page with an inline `Browse...` file chooser (`QFileDialog::getOpenFileName`), Dolphin drag-and-drop, and visual color swatch chooser (`QColorDialog`).

Isolating build scripts into three symmetric folders mirrors the 3-Zone architecture 1:1 with zero duplicated validation or packaging code:

```text
Src/effect/ + po/ (Zone 1: Pure QML + QtQuick3D + XML + 9-language .mo)
  └── builders/kde/    →  build/kde/    (cube3dwindows_<ver>.kpackage — universal, 0 C++ deps)

Src/kcm/ (Zone 3: Native Qt6/KF6 C++ Settings Plugin) + build/kde/*.kpackage
  ├── builders/linux/  →  build/linux/  (kwin_cube3dwindows_config.so, .deb, .rpm)
  └── builders/bsd/    →  build/bsd/    (kwin_cube3dwindows_config.so, .pkg)
```

1. **Single-Source 4-Gate Firewall & Universal `.kpackage` (`builders/kde/BuildKPackage.sh`):** One pure POSIX `/bin/sh` script runs on both Linux and FreeBSD, compiles `po/` translations, enforces all 4 Quality Gates, produces `build/kde/cube3dwindows_<ver>.kpackage`, and cleans up `build/locale/` and all temporary staging on exit (`trap EXIT`).
2. **Zero ELF Binary Collision (`Linux .so` vs. `FreeBSD .so`):** `builders/linux/BuildBin.sh` and `builders/bsd/BuildBsd.sh` compile **only** their respective native `kwin_cube3dwindows_config.so`.
3. **Clean Package Composition (`BuildDeb.sh`, `BuildRpm.sh`, `BuildPkg.sh`):** Each native packager invokes `builders/kde/BuildKPackage.sh` + its OS library builder, unpacks the validated `.kpackage` into a `mktemp -d` staging tree, restores `Src/effect/metadata.json` (native KCM module) alongside `kwin_cube3dwindows_config.so`, and deletes all scratch directories on exit. Always run builders **sequentially**, never concurrently.

---

## 2. Builder Script Matrix

Run all builders from the **repository root**:

| Directory | Script | Build Host | Output Deliverables | Role |
| :--- | :--- | :--- | :--- | :--- |
| **`builders/kde/`** | [`BuildKPackage.sh`](kde/BuildKPackage.sh) | Linux or FreeBSD (POSIX `/bin/sh`) | `build/kde/cube3dwindows_<ver>.kpackage` | Single-source 9-language i18n compiler, 4-Gate Quality Firewall, and universal KDE Store `.kpackage` builder (zero C++ deps; auto-cleans `build/locale/`). |
| **`builders/linux/`** | [`BuildBin.sh`](linux/BuildBin.sh) | Linux (Native) | `build/linux/kwin_cube3dwindows_config.so` | Compiles only the native Linux Qt6/KF6 Settings KCM plugin via CMake (`-Wall -Wextra`). |
| **`builders/linux/`** | [`BuildDeb.sh`](linux/BuildDeb.sh) | Linux (Native) | `build/linux/kwin-effect-cube3dwindows_<ver>_<arch>.deb` | Calls `BuildKPackage.sh` + `BuildBin.sh` and packages a Debian/Ubuntu `.deb` with KWin effect files, KCM `.so`, and live D-Bus reload hooks. |
| **`builders/linux/`** | [`BuildRpm.sh`](linux/BuildRpm.sh) | Linux (Native) | `build/linux/kwin-effect-cube3dwindows-<ver>-1.<arch>.rpm` | Calls `BuildKPackage.sh` + `BuildBin.sh` and packages a Fedora / openSUSE / RHEL `.rpm` inside a space-safe `mktemp -d` `_topdir`. |
| **`builders/bsd/`** | [`BuildBsd.sh`](bsd/BuildBsd.sh) | FreeBSD (Native POSIX `/bin/sh`) | `build/bsd/kwin_cube3dwindows_config.so` | Compiles only the native FreeBSD Qt6/KF6 Settings KCM plugin (`cmake` or direct `moc` + `c++`). |
| **`builders/bsd/`** | [`BuildPkg.sh`](bsd/BuildPkg.sh) | FreeBSD (Native `pkg create`) | `build/bsd/kwin-effect-cube3dwindows-<ver>.pkg` | Calls `BuildKPackage.sh` + `BuildBsd.sh`, queries installed FreeBSD port versions via `pkg query`, and builds a native `pkg(8)` archive installing under `/usr/local/`. |

---

## 3. Compile-Time Dependencies (Build Host Only)

- **Universal `.kpackage` only (`builders/kde/BuildKPackage.sh` — Zero C++ / `-dev` deps):**
  Requires only `python3` and `gettext` (`msgfmt`, for `po/generate_translations.py`), plus optional `libxml2-utils` (`xmllint`) and `python3-pyqt6.qtqml` (`Gate 3`).
- **Native KCM `.so` + System Packages (`builders/linux/`, `builders/bsd/`):**
  Development headers are required **only** on the build host to compile `kwin_cube3dwindows_config.so` — they are **not** added to runtime package `Depends:` / `Requires:`.

- **Debian / Ubuntu:**
  ```bash
  sudo apt install build-essential cmake python3 gettext libxml2-utils dpkg-dev \
    libkf6kcmutils-dev libkf6config-dev libkf6coreaddons-dev libkf6i18n-dev qt6-tools-dev
  # Optional: Qt 6 QML compile gate + RPM packaging
  sudo apt install python3-pyqt6.qtqml rpm
  ```
- **Fedora:**
  ```bash
  sudo dnf install gcc-c++ cmake python3 gettext libxml2 rpm-build \
    kf6-kcmutils-devel kf6-kconfig-devel kf6-kcoreaddons-devel kf6-ki18n-devel qt6-qttools-devel qt6-qtbase-devel
  ```
- **openSUSE:**
  ```bash
  sudo zypper install gcc-c++ cmake python3 gettext-tools libxml2-tools rpm-build \
    kf6-kcmutils-devel kf6-kconfig-devel kf6-kcoreaddons-devel kf6-ki18n-devel qt6-tools-devel qt6-base-devel
  ```
- **FreeBSD 14.x / 15.x / GhostBSD:**
  ```sh
  sudo pkg install python3 gettext-tools plasma6-kwin qt6-quick3d qt6-tools \
    kf6-kcmutils kf6-kconfig kf6-kcoreaddons kf6-ki18n
  # Optional: cmake libxml2 (BuildBsd.sh works out-of-the-box with base c++ and qt6/moc even without cmake)
  ```

---

## 4. Quick Build Commands (Run from Repository Root)

```bash
# Universal — Standalone KDE Store .kpackage (Linux or FreeBSD, zero C++ compiler required)
/bin/sh ./builders/kde/BuildKPackage.sh

# Linux — Debian/Ubuntu (.deb), then Fedora/openSUSE (.rpm) sequentially
./builders/linux/BuildDeb.sh
./builders/linux/BuildRpm.sh

# FreeBSD — Run natively on FreeBSD 14.x / 15.x / GhostBSD
/bin/sh ./builders/bsd/BuildPkg.sh
```

---

## 5. Automated 4-Gate Quality Firewall Enforced on Every Build

1. **Gate 1 — Metadata & `VERSION` Single Source of Truth:** Validates `Src/effect/metadata.json` JSON syntax, `KPackageStructure = KWin/Effect`, `X-Plasma-API = declarativescript`, `X-KDE-ConfigModule = kwin_cube3dwindows_config`, `KPlugin.Id = cube3dwindows`, and strict `Version == VERSION` parity.
2. **Gate 2 — XML Schema & KConfigXT ↔ `config.ui` Parity:** Validates `main.xml` and `config.ui` via `xmllint` (when installed) and asserts every `kcfg_<Key>` widget in `config.ui` maps to a declared `<entry>` in `main.xml` (`0` mismatches).
3. **Gate 3 — Qt 6 `QQmlEngine` Compile Gate:** Compiles every `.qml` file in `Src/effect/contents/ui/` via Qt 6 `QQmlComponent` (or falls back to `qmllint6` / structural balance check when PyQt6 is absent).
4. **Gate 4 — Portability & Hygiene Gate:** Verifies `0` hardcoded `/home/` paths and `0` Linux-only `/proc/` or `/sys/` leaks inside `Src/effect/` and `Src/kcm/`.
5. **KCM C++ Compile Gate (`-Wall -Wextra`):** Compiles `Src/kcm/cube3dwindows_config.cpp` cleanly with `0` warnings and `0` errors into `build/{linux,bsd}/kwin_cube3dwindows_config.so`.
