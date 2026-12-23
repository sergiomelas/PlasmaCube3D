# PlasmaCube 3D — Native C++ Settings KCM HAL Helper (`Src/kcm/`)

> **ISA-88 Document Control:** `DOC-ARCH-KCM-002` • **Revision `1.1`** (`2026-12-28`)  
> **Parent Blueprint:** [`Documentation/Architecture/README.md`](README.md) (`DOC-ARCH-MASTER-001`)  
> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`) © 2026  
> **Source Files:** [`Src/kcm/cube3dwindows_config.cpp`](../../Src/kcm/cube3dwindows_config.cpp) • [`Src/kcm/CMakeLists.txt`](../../Src/kcm/CMakeLists.txt)

---

## 1. Architectural Role (The Sole Native Binary in PlasmaCube 3D)

`kwin_cube3dwindows_config.so` is the **only compiled native C++ binary** in PlasmaCube 3D. Every runtime 3D rendering feature lives in 100% OS-agnostic QML/QtQuick3D under `Src/effect/`. This lightweight Qt6/KF6 `KCModule` plugin bridges **KDE System Settings** to `Src/effect/contents/config/main.xml` and `Src/effect/contents/ui/config.ui` with a native inline **`Browse...`** file chooser (`QFileDialog::getOpenFileName`), a visual **color swatch chooser** (`QColorDialog`), `<= 2` desktop opacity locking, and live KWin D-Bus reconfiguration. Standalone `.kpackage` archives automatically fall back to KWin's built-in `kcm_kwin4_genericscripted` with C++-only buttons hidden (`visible=false` in `config.ui`).

### Why `kcm_kwin4_genericscripted.so` Was Replaced
- KWin 6's stock `kcm_kwin4_genericscripted.so` loads `.ui` XML through `QUiLoader` with zero custom signal/slot wiring — a `QPushButton` inside `config.ui` cannot open `QFileDialog`.
- Embedding KIO's `KUrlRequester` in `config.ui` requires Qt Designer widget plugin `kio6widgets.so`, which is not packaged by default on Debian/Ubuntu.
- Implementing a ~140-line native `KCModule` plugin resolves both limitations cleanly using **only** standard KDE Plasma 6 runtime shared libraries already present on every Linux and FreeBSD Plasma 6 desktop (`0` `-dev` runtime dependencies).

---

## 2. Runtime Interaction Sequence (System Settings ↔ KCM ↔ KWin 6)

```mermaid
sequenceDiagram
    autonumber
    participant User as User (System Settings)
    participant KCMHost as System Settings (kcm_kwin_effects)
    participant Plugin as Cube3DWindowsEffectConfig (kwin_cube3dwindows_config.so)
    participant Paths as QStandardPaths (Linux & FreeBSD)
    participant KCfg as KConfigLoader + QUiLoader
    participant Dialog as QFileDialog (KDEPlatformFileDialog)
    participant DBus as Session D-Bus (org.kde.KWin /Effects)

    User->>KCMHost: Click Configure on PlasmaCube 3D
    KCMHost->>Plugin: KPluginFactory::create(QObject* parent, KPluginMetaData)
    Plugin->>Paths: Locate "kwin/effects/cube3dwindows" (user-space & FreeBSD first)
    alt Not found in kwin/effects
        Plugin->>Paths: Fallback locate "kwin-wayland/effects/cube3dwindows" (Linux system)
    end
    Paths-->>Plugin: packageRoot path
    Plugin->>KCfg: Load main.xml + kwinrc [Effect-cube3dwindows]
    Plugin->>KCfg: QUiLoader::load(config.ui, widget())
    Plugin->>KCfg: KCModule::addConfig(configLoader, form)
    Plugin->>Plugin: Connect button_BrowseSkySphere -> clicked()

    opt User clicks Browse...
        User->>Plugin: Click "Browse..." button
        Plugin->>Dialog: QFileDialog::getOpenFileName(widget(), image filters)
        Dialog-->>Plugin: Selected local file path
        Plugin->>KCfg: kcfg_SkySphereImage->setText(selected)
        Note over KCfg: Triggers KConfigDialogManager -> enables Apply button
    end

    User->>KCMHost: Click Apply / OK
    KCMHost->>Plugin: save()
    Plugin->>KCfg: KCModule::save() writes kwinrc [Effect-cube3dwindows]
    Plugin->>DBus: NoBlock call reconfigureEffect("cube3dwindows")
    DBus-->>User: KWin 6 refreshes live effect configuration
```

---

## 3. Cross-OS Package Lookup Priority (`QStandardPaths`)

`Cube3DWindowsEffectConfig` mirrors KWin 6's exact precedence order across both Linux and FreeBSD:

1. **`QStandardPaths::GenericDataLocation` + `"kwin/effects/cube3dwindows"`**
   - Checks user-space `~/.local/share/kwin/effects/cube3dwindows/` **first** on both Linux and FreeBSD (matching KWin's user-override semantics).
   - Then checks FreeBSD system prefix `/usr/local/share/kwin/effects/cube3dwindows/`.
2. **Fallback: `QStandardPaths::GenericDataLocation` + `"kwin-wayland/effects/cube3dwindows"`**
   - Resolves Linux system `.deb` / `.rpm` prefix `/usr/share/kwin-wayland/effects/cube3dwindows/`.

If either `main.xml` or `config.ui` is missing or unreadable, the plugin displays a clean inline diagnostic `QLabel` inside the settings frame rather than crashing System Settings.

---

## 4. KF6 Constructor & ABI Invariants

- **KF6 `KCModule` Inheritance (`FAT 0.1.2 §7.2`):** In KDE Frameworks 6, `KCModule` inherits `KAbstractConfigModule` → `QObject` (not `QWidget`). `K_PLUGIN_CLASS(Cube3DWindowsEffectConfig)` therefore instantiates the class with `(QObject *parent, const KPluginMetaData &data)`. `Cube3DWindowsEffectConfig` delegates directly to `KCModule`'s protected overload `KCModule(QObject *parent, const KPluginMetaData &data)` which safely casts `qobject_cast<QWidget *>(parent)`.
- **Explicit `KF6::ConfigGui` Link:** `KConfigLoader` resides in `KF6::ConfigGui` (`<KConfigLoader>` / `libKF6ConfigGui.so.6`), so both `Src/kcm/CMakeLists.txt` and `builders/bsd/BuildBsd.sh` link `KF6::ConfigGui` explicitly alongside `KF6::ConfigCore`, `KF6::CoreAddons`, and `KF6::KCMUtils`.
- **Zero `extra-cmake-modules` Dependency (`FAT 0.1.2 §1.1`):** `Src/kcm/CMakeLists.txt` uses direct `find_package(KF6CoreAddons REQUIRED)`, `KF6Config`, and `KF6KCMUtils` calls so Linux users do not need `extra-cmake-modules` installed.

---

## 5. Linux vs. FreeBSD Build & Installation Matrix

```mermaid
flowchart LR
    SRC["Src/kcm/cube3dwindows_config.cpp"]

    subgraph LIN ["Zone 3A: Linux (builders/linux/)"]
        LIN_BUILD["CMake + g++ (-std=c++20 -O2 -Wall -Wextra)"]
        LIN_SO["build/linux/kwin_cube3dwindows_config.so (~47 KB)"]
        LIN_DEB[".deb -> /usr/lib/{multiarch}/qt6/plugins/kwin/effects/configs/"]
        LIN_RPM[".rpm -> /usr/lib64/qt6/plugins/kwin/effects/configs/"]
        LIN_BUILD --> LIN_SO --> LIN_DEB
        LIN_SO --> LIN_RPM
    end

    subgraph BSD ["Zone 3B: FreeBSD (builders/bsd/)"]
        BSD_CHK{"cmake installed?"}
        BSD_CM["CMake + clang++"]
        BSD_RAW["Direct /usr/local/libexec/qt6/moc + c++ (-std=c++20 -O2 -Wall -Wextra -fPIC -shared)"]
        BSD_SO["build/bsd/kwin_cube3dwindows_config.so (~46 KB)"]
        BSD_PKG[".pkg (pkg create) -> /usr/local/lib/qt6/plugins/kwin/effects/configs/"]
        BSD_CHK -- "Yes" --> BSD_CM --> BSD_SO
        BSD_CHK -- "No (default VM)" --> BSD_RAW --> BSD_SO
        BSD_SO --> BSD_PKG
    end

    SRC --> LIN_BUILD
    SRC --> BSD_CHK
```

### Verified Shared-Library & Runtime Dependency Parity (`0` `-dev` Runtime Deps)

| Shared Library (`NEEDED`) | Linux Debian/Ubuntu Runtime Package | FreeBSD 15.x Runtime Port |
| :--- | :--- | :--- |
| `libKF6KCMUtils.so.6` | `libkf6kcmutils6` | `kf6-kcmutils` |
| `libKF6ConfigCore.so.6` | `libkf6configcore6` | `kf6-kconfig` |
| `libKF6ConfigGui.so.6` | `libkf6configgui6` *(via `kwin-common` / `libkf6kcmutils6`)* | `kf6-kconfig` |
| `libKF6CoreAddons.so.6` | `libkf6coreaddons6` *(via `kwin-common` / `libkf6kcmutils6`)* | `kf6-kcoreaddons` |
| `libQt6UiTools.so.6` | `libqt6uitools6` | `qt6-tools` |
| `libQt6Widgets.so.6` / `Gui` / `DBus` / `Core` | `kwin-common` (stock Qt 6 runtime) | `plasma6-kwin` / `qt6-base` |

*(Verified via `readelf -d build/linux/kwin_cube3dwindows_config.so` on Linux and `pkg info -F build/bsd/kwin-effect-cube3dwindows-0.1.2.pkg` on FreeBSD 15.1 `amd64`.)*
