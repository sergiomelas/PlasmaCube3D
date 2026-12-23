# PlasmaCube 3D — Master System Architecture Overview

> **Canonical Top-Level Engineering Blueprint for PlasmaCube 3D (`cube3dwindows`)**  
> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`) © 2026  
> **Upstream Base:** KDE Plasma 6 KWin `cube` effect (Copyright © 2022–2024 Vlad Zahorodnii, `GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL`)  
> **ISA-88 Document Control & MOC:** `DOC-ARCH-MASTER-001` • **Revision `1.2`** (`2026-12-28` • **`V0.1.2` LINUX 100.0% QUALIFIED (`28/28`) / FREEBSD OPEN FOR BARE-METAL (`0/28`)** — `56` numbered tests + `2` crash gates: `12 [ok]`, `16 [ko->ok]`, `0 [ko]`, `0 [ko->test]`, `28 [  ]`)  
> **Target Platforms:** **KDE Plasma 6 / KWin 6** on **Linux** (`.deb`, `.rpm`, `.kpackage`) and **FreeBSD 14.x/15.x** (`.pkg`, `.kpackage`)  
> **Quick Links:** [Repository Root `README.md`](../../README.md) • [User Guide (`USER_GUIDE.md`)](../USER_GUIDE.md) • [Build System (`builders/README.md`)](../../builders/README.md) • [Prebuilt Deliverables (`build/README.md`)](../../build/README.md) • [Lifetime Bug Register](../../FAT/PLASMACUBE3D_LIFETIME_BUG_REGISTER.md)

---

## Table of Contents

1. [ISA-88 Management of Change (MOC) Governance & Zero-Hack Mandate](#1-isa-88-management-of-change-moc-governance--zero-hack-mandate)
2. [3-Zone Architecture Vision & KWin 6 Platform Boundary](#2-3-zone-architecture-vision--kwin-6-platform-boundary)
   - [2.1 Why Only One Tiny C++ HAL Helper Exists (`Src/kcm/`)](#21-why-only-one-tiny-c-hal-helper-exists-srckcm)
   - [2.2 Master 3-Zone Architecture Scheme](#22-master-3-zone-architecture-scheme)
3. [Navigation Map of the Architecture Specification Suite](#3-navigation-map-of-the-architecture-specification-suite)
4. [Canonical Repository Layout & Single Source of Truth Invariants](#4-canonical-repository-layout--single-source-of-truth-invariants)
5. [Automated 4-Gate Quality Firewall & Native C++ KCM Compile Gate](#5-automated-4-gate-quality-firewall--native-c-kcm-compile-gate)

---

## 1. ISA-88 Management of Change (MOC) Governance & Zero-Hack Mandate

All architectural, functional, and packaging changes in PlasmaCube 3D follow a formal **ISA-88 Management of Change (MOC)** and **Spec-First Pair-Programming** lifecycle:

| Control Attribute | Normative Specification |
| :--- | :--- |
| **Document ID & Revision** | **`DOC-ARCH-MASTER-001` (`Rev 1.0` — 2026-12-23)** • Approval Authority: **Sergio Melas** (Maintainer) |
| **Platform Scope** | Strictly **KDE Plasma 6 / KWin 6** on **Linux** and **FreeBSD** (`0` Windows, `0` GNOME/Mutter, `0` wlroots/Labwc code). |
| **Mandatory Execution Flow** | **1. Spec Audit** → **2. Change Plan** → **3. Maintainer Approval** → **4. Layered Implementation** → **5. Sequential Multi-OS Build + 4-Gate Firewall (`Gate 1`)** → **6. Exclusive Human Live Qualification (`Gate 2` in `FAT/*.txt`)** → **7. Atomic Closeout & Docs Sync**. |
| **Zero-Hack Mandate** | Always use documented Qt 6 / QtQuick3D / KWin 6 / KF6 APIs (`KWinComponents.*`, `KConfigLoader`, `QUiLoader`, `KCModule`, `QFileDialog`, `QStandardPaths`, session D-Bus `org.kde.kwin.Effects`). Never shell out to ad-hoc picker scripts, hardcode `/home/` paths, or read `/proc/` or `/sys/` from `Src/`. |
| **ISA-88 FAT Invalidation Rule** | Touching code backing an `[ok]` test point immediately resets `[ok] -> [  ]`; touching code backing `[ko->ok]` or `[ko->imp]` resets to `[ko->test]` while preserving the milestone's `ko->` defect trail. |

### Document Revision History

| Revision | Date | Author | Summary |
| :---: | :---: | :--- | :--- |
| **`0.1`** | `2026-12-06` | Sergio Melas | `V0.1.0` initial flat-windows upstream KDE Plasma 6 `cube` baseline (`CHANGELOG_v0.1.0.md`). |
| **`0.2`** | `2026-12-11` | Sergio Melas | `V0.1.1` first 3D floating windows alpha, base shadows, dock elevation, and infinite sky-sphere (`CHANGELOG_v0.1.1.md`). |
| **`1.0`** | `2026-12-23` | Sergio Melas | `V0.1.2` ISA-88 Master Architecture Suite: formalized the 3-Zone boundary around KWin 6's declarative engine and the sole native C++ HAL helper (`kcm/cube3dwindows_config.cpp` → `kwin_cube3dwindows_config.so`) across Linux and FreeBSD (`CHANGELOG_v0.1.2.md`). |

---

## 2. 3-Zone Architecture Vision & KWin 6 Platform Boundary

Unlike standalone C/Vala desktop daemons that must wrap Wayland protocols, IPC buses, and kernel telemetry in separate OS drivers, **PlasmaCube 3D runs directly inside KWin 6's embedded Qt 6 / QtQuick3D / QML compositor engine**. KWin 6 itself provides the compositor and windowing HAL across both Linux and FreeBSD.

Consequently, PlasmaCube 3D is partitioned cleanly into three minimal, non-overlapping zones:

1. **Zone 1 — 100% OS-Agnostic Declarative 3D Core & Config Schema (`Src/effect/`):**
   - Pure QML + QtQuick3D + JS + KConfigXT XML (`main.qml`, `ScreenView.qml`, `Cube.qml`, `CubeFace.qml`, `DesktopBaseView.qml`, `FloatingWindow.qml`, `CubeCameraController.qml`, `PlaceholderView.qml`, `constants.js`, `main.xml`, `config.ui`, `skydome_default.jpg`, `metadata.json`).
   - Contains **zero** OS conditionals, **zero** `/proc/` or `/sys/` reads, and **zero** hardcoded user paths. The exact same bytes execute on Linux and FreeBSD.
2. **Zone 2 — Platform Contract Boundary (KWin 6 Declarative / KConfigXT / `KCModule` ABI):**
   - **Compositor QML API:** `org.kde.kwin 3.0` (`SceneEffect`, `SceneView`, `WindowModel`, `WindowFilterModel`, `VirtualDesktopModel`, `WindowThumbnail`, `ShortcutHandler`, `ScreenEdgeHandler`).
   - **Configuration Schema Contract:** KConfigXT `kwinrc` group `[Effect-cube3dwindows]` ↔ `Src/effect/contents/config/main.xml` ↔ `kcfg_*` widget names in `Src/effect/contents/ui/config.ui`.
   - **Live Control Bus:** Session D-Bus `org.kde.KWin /Effects org.kde.kwin.Effects.{reconfigureEffect, unloadEffect, loadEffect}`.
   - **Settings Host Plugin ABI:** KF6 `KPluginFactory` / `KCModule` (`X-KDE-ConfigModule: kwin_cube3dwindows_config`; standalone `.kpackage` routes to built-in `kcm_kwin4_genericscripted`).
3. **Zone 3 — Native OS Platform Helper & Multi-OS Packaging (`Src/kcm/` + `builders/{linux,bsd}/`):**
   - **Sole C++ HAL Helper (`Src/kcm/cube3dwindows_config.cpp` → `kwin_cube3dwindows_config.so`):** Lightweight native Qt6/KF6 `KCModule` shared library that bridges KWin's System Settings host to `Src/effect/contents/config/main.xml` + `Src/effect/contents/ui/config.ui`, resolves OS-specific install prefixes via `QStandardPaths`, wires the inline `Browse...` button (`QFileDialog`) and visual color swatch (`QColorDialog`), locks face opacity on `<= 2` desktops, and dispatches live `reconfigureEffect("cube3dwindows")` over session D-Bus.
   - **Zone 3A — Linux Backend (`builders/linux/` → `build/linux/`):** CMake + `g++` + `dpkg-deb` / `rpmbuild` targeting `/usr/share/kwin-wayland/effects/cube3dwindows/` and `/usr/lib/{multiarch}/qt6/plugins/kwin/effects/configs/` (`.deb`) or `%{_libdir}/qt6/plugins/kwin/effects/configs/` (`.rpm`).
   - **Zone 3B — FreeBSD Backend (`builders/bsd/` → `build/bsd/`):** Pure POSIX `/bin/sh` + `cmake` (or direct `/usr/local/libexec/qt6/moc` + `clang++`) + native `pkg create` targeting `/usr/local/share/kwin-wayland/effects/cube3dwindows/` (plus compatibility symlink at `/usr/local/share/kwin/effects/cube3dwindows`) and `/usr/local/lib/qt6/plugins/kwin/effects/configs/`.

### 2.1 Why Only One Tiny C++ HAL Helper Exists (`Src/kcm/`)

KDE Plasma 6's generic scripted KCM loader (`kcm_kwin4_genericscripted.so`) only instantiates static `QUiLoader` widgets — it cannot attach C++ slots to a `QPushButton` to launch a native file dialog or color picker, and Debian/Ubuntu packages `kio6widgets.so` / `kwidgetsaddons6widgets.so` in `-dev` packages rather than end-user runtimes. A single minimal `KCModule` plugin (`Src/kcm/cube3dwindows_config.cpp`) provides first-class `Browse...` and visual color chooser support using exclusively stock KDE Plasma 6 runtime libraries (`0` `-dev` runtime dependencies), while standalone `.kpackage` builds cleanly hide the C++-only buttons and run under `kcm_kwin4_genericscripted`.

### 2.2 Master 3-Zone Architecture Scheme

```mermaid
flowchart TD
    subgraph ZONE1 ["ZONE 1: 100% OS-Agnostic Declarative Core & Schema (Src/effect/)"]
        direction LR
        QML_SCENE["QtQuick3D 3D Scene Engine: main.qml • ScreenView.qml • Cube.qml • CubeFace.qml • FloatingWindow.qml • DesktopBaseView.qml • CubeCameraController.qml"]
        CFG_SCHEMA["Single-Source Config Contract: metadata.json • main.xml (24 keys) • config.ui (4 tabs, 21 kcfg_ widgets) • skydome_default.jpg"]
    end

    subgraph ZONE2 ["ZONE 2: KWin 6 / KF6 Platform Contract Boundary"]
        direction LR
        KWIN_API["KWin 6 QML API (org.kde.kwin 3.0): SceneEffect • WindowFilterModel • WindowThumbnail • VirtualDesktopModel"]
        KCFG_BUS["KConfigXT (kwinrc [Effect-cube3dwindows]) + Session D-Bus (org.kde.KWin /Effects)"]
        KCM_ABI["KF6 KPluginFactory / KCModule Plugin ABI (kwin_cube3dwindows_config / genericscripted .kpackage)"]
    end

    subgraph ZONE3 ["ZONE 3: Native C++ HAL Helper (Src/kcm/) & OS Backends (builders/)"]
        direction TB
        KCM_CPP["Src/kcm/cube3dwindows_config.cpp (kwin_cube3dwindows_config.so) — QStandardPaths + KConfigLoader + QUiLoader + QFileDialog + QColorDialog + D-Bus reconfigureEffect"]
        subgraph OS_SPLIT ["Native OS Build & Install Backends"]
            direction LR
            KDE_BE["Universal KDE (builders/kde/): POSIX sh 4-Gate Firewall + i18n -> build/kde/cube3dwindows.kpackage (0 C++ deps)"]
            LIN_BE["Zone 3A Linux (builders/linux/): CMake + g++ -> build/linux/ (.so, .deb, .rpm) -> /usr/share/kwin-wayland/ + /usr/lib/{multiarch}/qt6/plugins/"]
            BSD_BE["Zone 3B FreeBSD (builders/bsd/): POSIX sh + moc/clang++ -> build/bsd/ (.so, .pkg) -> /usr/local/share/kwin-wayland/ + /usr/local/lib/qt6/plugins/"]
        end
        KCM_CPP --> LIN_BE
        KCM_CPP --> BSD_BE
    end

    QML_SCENE --> KWIN_API
    QML_SCENE --> KCFG_BUS
    CFG_SCHEMA --> KCFG_BUS
    CFG_SCHEMA --> KCM_ABI
    KCM_ABI --> KCM_CPP
    KCFG_BUS <--> KCM_CPP
```

---

## 3. Navigation Map of the Architecture Specification Suite

| Document | ID | Scope & Contents |
| :--- | :---: | :--- |
| **[`Documentation/Architecture/README.md`](README.md)** *(this file)* | `DOC-ARCH-MASTER-001` | Master 3-Zone architecture, ISA-88 MOC governance, Zero-Hack mandate, repository layout, and 4-Gate Firewall. |
| **[`Documentation/Architecture/HAL_KCM_NATIVE_HELPER.md`](HAL_KCM_NATIVE_HELPER.md)** | `DOC-ARCH-KCM-002` | Full specification of the sole native C++ HAL helper (`kcm/cube3dwindows_config.cpp`), runtime sequence diagram, Linux vs. FreeBSD build/ABI matrix, and shared-library audit. |
| **[`Documentation/Architecture/SCENE3D_RENDER_ENGINE.md`](SCENE3D_RENDER_ENGINE.md)** | `DOC-ARCH-3D-003` | Complete Zone 1 QtQuick3D scene-graph specification: 1/2/3+ geometry formulas, thick 3D slabs, mirrored `FrontFaceCulling` extrusion, base shadows, RFC-3986 sky-sphere, Rock Mode equalizer, and teardown safety. |
| **[`Documentation/USER_GUIDE.md`](../USER_GUIDE.md)** | `DOC-USER-GUIDE-001` | End-user installation, configuration reference, sky-sphere & thumbnail preview guide, controls, hidden `ROCK` Easter egg, and live KWin diagnostics. |
| **[`builders/README.md`](../../builders/README.md)** | `DOC-BUILD-001` | Multi-OS builder matrix (`builders/{linux,bsd}/`), compile-time dependencies, and sequential execution rules. |
| **[`build/README.md`](../../build/README.md)** | `DOC-DELIV-001` | Prebuilt deliverables directory guide (`build/{linux,bsd}/`). |
| **[`FAT/PLASMACUBE3D_LIFETIME_BUG_REGISTER.md`](../../FAT/PLASMACUBE3D_LIFETIME_BUG_REGISTER.md)** | `DOC-QA-BUGREG-001` | ISA-88 7-state FSM, MOC invalidation rules, and lifetime ERA 1/ERA 2 bug register. |

---

## 4. Canonical Repository Layout & Single Source of Truth Invariants

```text
.
├── Src/
│   ├── effect/                      # Zone 1: 100% OS-agnostic QML + QtQuick3D + XML
│   │   ├── metadata.json            # KPlugin.Id = cube3dwindows, Version == VERSION
│   │   └── contents/
│   │       ├── config/main.xml      # Single Source of Truth for all 24 config defaults/bounds
│   │       └── ui/{main,ScreenView,Cube,CubeFace,DesktopBaseView,FloatingWindow,
│   │               CubeCameraController,PlaceholderView}.qml
│   │              config.ui, constants.js, skydome_default.jpg
│   └── kcm/                         # Zone 3: Sole native C++ HAL helper (KCModule plugin)
│       ├── CMakeLists.txt
│       └── cube3dwindows_config.cpp
├── builders/{kde,linux,bsd}/        # Symmetric universal .kpackage + Linux/FreeBSD build scripts
├── build/
│   ├── kde/                         # Universal OS-agnostic standalone .kpackage (KDE Store)
│   └── {linux,bsd}/                 # OS-isolated compiled .so + native .deb/.rpm/.pkg
├── Documentation/
│   ├── Architecture/                # ISA-88 architecture specifications (this directory)
│   └── USER_GUIDE.md                # End-user handbook
├── FAT/                             # ISA-88 qualification protocols, template & bug register
├── Changelogs/                      # Per-release technical changelogs
├── VERSION                          # Single Source of Truth release version (Version=0.1.2)
├── COPYING                          # GPL-2.0 / GPL-3.0 license text
└── README.md                        # Top-level project overview & quick start
```

### Single Source of Truth Rules
1. **`VERSION` ↔ `Src/effect/metadata.json`:** Root `VERSION` (`Version=x.y.z`) MUST equal `KPlugin.Version` in `Src/effect/metadata.json` (enforced by Gate 1).
2. **`main.xml` ↔ `config.ui`:** Every `kcfg_<Key>` widget in `config.ui` MUST match a declared `<entry name="<Key>">` in `main.xml` with `0` mismatches (enforced by Gate 2).
3. **Runtime Defaults:** QML reads all configurable values live from `effect.configuration.<Key>`, never duplicating divergent defaults.

---

## 5. Automated 4-Gate Quality Firewall & Native C++ KCM Compile Gate

Every sequential invocation of `./builders/linux/BuildDeb.sh`, `./builders/linux/BuildRpm.sh`, and `/bin/sh ./builders/bsd/BuildPkg.sh` enforces:

1. **Gate 1 — Metadata & `VERSION` Parity:** Valid JSON, `KPackageStructure = KWin/Effect`, `X-Plasma-API = declarativescript`, `X-KDE-ConfigModule = kwin_cube3dwindows_config`, `Id = cube3dwindows`, `Version == VERSION`.
2. **Gate 2 — XML Schema & `kcfg_*` Parity:** `xmllint --noout` clean on `main.xml` and `config.ui`, plus 100% `kcfg_*` ↔ `<entry>` parity (`24` entries, `21` bound widgets, `0` mismatches).
3. **Gate 3 — Qt 6 `QQmlEngine` Compilation:** Compiles every `.qml` under `Src/effect/contents/ui/` via Qt 6 `QQmlComponent` (`0` errors; falls back to `qmllint6` or structural balance check on minimal FreeBSD hosts).
4. **Gate 4 — OS-Agnostic Portability & Hygiene:** Verifies `0` hardcoded `/home/` paths and `0` Linux-only `/proc/` or `/sys/` leaks inside `Src/effect/` and `Src/kcm/`.
5. **Gate 5 — Native C++ KCM Compile Gate:** Compiles `Src/kcm/cube3dwindows_config.cpp` with `-std=c++20 -O2 -Wall -Wextra` to `0` warnings and `0` errors into `build/{linux,bsd}/kwin_cube3dwindows_config.so`.
