# PlasmaCube 3D — Prebuilt Multi-OS Deliverables (`build/`)

> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`) © 2026  
> **Current Version:** `0.1.2` (see [`VERSION`](../VERSION))  
> **How These Are Built:** [`builders/README.md`](../builders/README.md)

---

## 1. Directory Layout & Rationale

Every deliverable target maps 1:1 from `builders/{kde,linux,bsd}/` to `build/{kde,linux,bsd}/` with zero temporary staging or `build/locale/` clutter left behind:

```text
build/
├── kde/
│   └── cube3dwindows_<ver>.kpackage                    # Universal OS-agnostic KPackage (KDE Store / Linux / FreeBSD)
├── linux/
│   ├── kwin_cube3dwindows_config.so                    # Native Linux Qt6/KF6 KCM plugin (x86_64)
│   ├── kwin-effect-cube3dwindows_<ver>_amd64.deb       # Debian / Ubuntu / KDE Neon package (effect + Linux KCM .so)
│   └── kwin-effect-cube3dwindows-<ver>-1.x86_64.rpm    # Fedora / openSUSE / RHEL-family package (effect + Linux KCM .so)
└── bsd/
    ├── kwin_cube3dwindows_config.so                    # Native FreeBSD Qt6/KF6 KCM plugin (amd64)
    └── kwin-effect-cube3dwindows-<ver>.pkg             # Native FreeBSD 15.x / GhostBSD pkg(8) archive (effect + BSD KCM .so)
```

**Why separate `build/kde/`, `build/linux/`, and `build/bsd/`?**
- **`build/kde/`** holds the single universal pure QML/XML + 9-language `.kpackage` (zero compiled binaries, identical on Linux and FreeBSD, ready for KDE Store *"Get New…"*).
- **`build/linux/`** and **`build/bsd/`** isolate OS-native compiled `kwin_cube3dwindows_config.so` plugins and native system packages (`.deb`/`.rpm` vs. `.pkg`) with zero binary collisions, mirroring `builders/{kde,linux,bsd}/` 1:1.

---

## 2. Which Package Should I Use?

### Linux (`build/linux/`)

- **Debian / Ubuntu / KDE Neon (`amd64`):**
  ```bash
  sudo apt install ./build/linux/kwin-effect-cube3dwindows_0.1.2_amd64.deb
  ```
- **Fedora / openSUSE (`x86_64`):**
  ```bash
  sudo dnf install ./build/linux/kwin-effect-cube3dwindows-0.1.2-1.x86_64.rpm      # Fedora
  sudo zypper install ./build/linux/kwin-effect-cube3dwindows-0.1.2-1.x86_64.rpm   # openSUSE
  ```
- **Other architectures (`arm64` / `aarch64`) or distros:** Rebuild natively in seconds from the repository root with `./builders/linux/BuildDeb.sh` or `./builders/linux/BuildRpm.sh` (see compile dependencies in [`builders/README.md`](../builders/README.md)).

### FreeBSD & GhostBSD (`build/bsd/`)

- **FreeBSD 15.x / GhostBSD (`amd64`):**
  ```sh
  sudo pkg add -f ./build/bsd/kwin-effect-cube3dwindows-0.1.2.pkg
  ```
- **FreeBSD 14.x, `aarch64`, or custom `ports` trees:** Rebuild natively on FreeBSD with `/bin/sh ./builders/bsd/BuildPkg.sh` so `pkg create` binds your exact local FreeBSD ABI and installed KDE/Qt6 port versions.

### Standalone QML KPackage (User-Space, No `sudo`, Linux & FreeBSD)

Or install directly from the **KDE Store** ([store.kde.org/p/2385651](https://store.kde.org/p/2385651)) via *System Settings → Desktop Effects → Get New…*, or locally via:

```bash
kpackagetool6 --type KWin/Effect --install ./build/kde/cube3dwindows_0.1.2.kpackage
```
*(Installs only the pure QML/XML + 9-language effect under `~/.local/share/kwin/effects/cube3dwindows/` with zero compiled binaries; the native `Browse...`, Dolphin drag-and-drop, and visual color swatch KCM plugin requires installing the system `.deb`, `.rpm`, or `.pkg` package.)*
