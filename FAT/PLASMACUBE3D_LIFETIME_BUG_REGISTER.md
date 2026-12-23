# PlasmaCube 3D — Lifetime Master Bug & Defect Register

> **Project:** PlasmaCube 3D (`cube3dwindows` — KDE Plasma 6 / KWin 6 Desktop Cube with 3D Floating Windows)  
> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`) © 2026  
> **Upstream Base:** KDE Plasma 6 KWin `cube` effect (Copyright © 2022–2024 Vlad Zahorodnii)  
> **Scope:** Complete Lifetime Audit — From Initial Flat Baseline (`V0.1.0` `CONCLUDED & FROZEN` `4/4` `100.0%` in [`FAT/2026-12-06 FAT 0.1.0.txt`](2026-12-06%20FAT%200.1.0.txt)) and First 3D Alpha (`V0.1.1` `CONCLUDED & FROZEN` `14/14` `100.0%` in [`FAT/2026-12-11 FAT 0.1.1.txt`](2026-12-11%20FAT%200.1.1.txt)) to Active Milestone **`V0.1.2` — LINUX 100.0% QUALIFIED (`28/28`) / FREEBSD OPEN (`0/28`) (`28/56` `50.0%`: `12 [ok]`, `16 [ko->ok]`, `28 [  ]`)** in [`FAT/2026-12-23 FAT 0.1.2.txt`](2026-12-23%20FAT%200.1.2.txt)  
> **Period:** 2026-12-06 to 2026-12-28  
> **Standard:** ISA-88 Qualification Standard

---

## Executive Scoreboard

- **Concluded & Frozen Milestones (`V0.1.0` – `V0.1.1`):**
  - **`V0.1.0` (`2026-12-06` — [`FAT/2026-12-06 FAT 0.1.0.txt`](2026-12-06%20FAT%200.1.0.txt)):** `CONCLUDED & FROZEN` — `4/4` (`100.0%` Linux: `2 [ok]`, `2 [ko->ok]`, `0 [ko]`; FreeBSD `4 [NA]` deferred to `V0.1.2`).
  - **`V0.1.1` (`2026-12-11` — [`FAT/2026-12-11 FAT 0.1.1.txt`](2026-12-11%20FAT%200.1.1.txt)):** `CONCLUDED & FROZEN` — `14/14` (`100.0%` Linux: `9 [ok]`, `5 [ko->ok]`, `0 [ko]`; FreeBSD `14 [NA]` deferred to `V0.1.2`).
  - **Lifetime Concluded Totals:** `2` Frozen Milestones | `18` Applicable Tests Qualified (`11 [ok]` + `7 [ko->ok]` verified live, `0 [ko]`).
- **Active Multi-OS Milestone (`V0.1.2` — Linux & FreeBSD KWin 6):**
  - **Active Protocol:** [`FAT/2026-12-23 FAT 0.1.2.txt`](2026-12-23%20FAT%200.1.2.txt) (`56` numbered tests + `2` `0. Crashes` gates = `58` checkpoints across Linux & FreeBSD).
  - **Current Status:** `LINUX QUALIFIED (100.0%)` — Linux `100.0%` (`28/28`: `12 [ok]`, `16 [ko->ok]`, `0 [ko]`, `0 [ko->test]`, `0 [  ]`, `0. Crashes [ok]`) | FreeBSD `0.0%` (`28 [  ]` open for community bare-metal `drm-kmod` verification) | `0 [NA]`, `0 [ko]`.

---

## ISA-88 Qualification SOP, Management of Change (MOC) & FAT State Machine

To guarantee zero silent regressions across **Linux** and **FreeBSD** KDE Plasma 6 / KWin 6 builds, all releases, bug fixes, and architectural changes are governed by a formal **ISA-88 Factory Acceptance Test (FAT)** and **Management of Change (MOC)** protocol.

### 1. Seven-Step Engineering & Contribution SOP

1. **Forensic Audit & Anti-Regression Cross-Check:** Inspect QML scene graphs, KConfigXT schemas, KCM C++ bindings, and builder scripts *before* editing code; verify all historic fixes in this register and [`Changelogs/`](../Changelogs/) remain intact.
2. **Change Classification & Plan:** Classify scope (`Src/effect/` QML/XML vs. `Src/kcm/` C++ KCM vs. `builders/{linux,bsd}/` packaging) and list affected FAT test IDs.
3. **Maintainer Approval Gate:** Present the file-level plan before modifying code.
4. **Clean Implementation:** Keep `Src/effect/` 100% OS-agnostic (zero `/home/`, `/proc/`, `/sys/` leaks), keep `builders/bsd/*.sh` 100% pure POSIX `/bin/sh`, and maintain `VERSION == Src/effect/metadata.json` and `1:1` `main.xml` ↔ `config.ui` parity.
5. **Sequential Multi-OS Packaging & 4-Gate Firewall (`Gate 1`):** Build sequentially via `./builders/linux/BuildDeb.sh` → `./builders/linux/BuildRpm.sh` → native FreeBSD `/bin/sh ./builders/bsd/BuildPkg.sh` with **4/4 Quality Gates GREEN** and `0` C++ compiler warnings.
6. **Live Multi-OS Human Test Gate (`Gate 2`):** Exclusive human interactive qualification on **Linux KDE Plasma 6** and **FreeBSD KDE Plasma 6**. Automated compilation gates qualify builds to *enter* Gate 2 (`[  ]` or `[ko->test]`), **never** to self-certify `[ok]`.
7. **Atomic Closeout & Documentation Sync:** Synchronize `FAT/YYYY-MM-DD FAT X.Y.Z.txt`, [`FAT/Template/FAT Template.txt`](Template/FAT%20Template.txt), this register, [`Changelogs/`](../Changelogs/), and [`README.md`](../README.md) atomically upon human sign-off.

### 2. The 7 Canonical ISA-88 FAT States

| Token | State Name | Gate Owner | Meaning & Governance Rule |
| :---: | :--- | :---: | :--- |
| **`[  ]`** | **Pending Test Gate** | Enters via Gate 1 | Open / unverified test point (new test, or prior `[ok]` invalidated by code/MOC change). |
| **`[ok]`** | **Qualified Clean** | **Human Only (Gate 2)** | Passed live human testing cleanly (`[  ] -> [ok]`), or untouched Phase B consolidation. |
| **`[ko]`** | **Non-Conformance (Open)** | **Human / Audit** | Open defect detected (`[  ] -> [ko]`, regression `[ok] -> [ko]`, or failed re-test `[ko->test] -> [ko]`). |
| **`[ko->test]`** | **Pending Re-Test Gate** | Enters via Gate 1 | Fix built & packaged (`builders/*/Build*.sh`), awaiting live human re-test (`Gate 2`). |
| **`[ko->ok]`** | **Defect Squashed** | **Human Only (Gate 2)** | Fix verified live on re-test (`[ko->test] -> [ko->ok]`). Indelible within the milestone. |
| **`[ko->imp]`** | **Verified (Minor Polish)** | **Human Only (Gate 2)** | Core defect resolved (`[ko->test] -> [ko->imp]`), minor non-blocking polish noted. |
| **`[NA]`** | **Protocol Limitation** | **Maintainer** | Structural compositor/OS ceiling or explicitly deferred scope. |

```mermaid
stateDiagram-v2
    direction LR
    state "[  ] Pending Test Gate" as PENDING
    state "[ok] Qualified Clean" as OK
    state "[ko] Defect Open" as KO
    state "[ko->test] Pending Re-Test" as KOTEST
    state "[ko->ok] Defect Squashed" as KOOK
    state "[ko->imp] Minor Polish" as KOIMP
    state "[NA] Not Applicable" as NA

    [*] --> PENDING
    PENDING --> OK : Gate 2 Human Pass
    PENDING --> KO : Gate 2 Defect Found
    PENDING --> NA : Maintainer Deferral
    OK --> PENDING : MOC / Code Touch Invalidation
    OK --> KO : Live Regression
    KO --> KOTEST : Gate 1 Fix Built
    KOTEST --> KOOK : Gate 2 Human Re-Test Pass
    KOTEST --> KOIMP : Gate 2 Pass + Minor Polish
    KOTEST --> KO : Gate 2 Re-Test Fail
    KOOK --> KOTEST : Follow-Up Code Touch
    KOIMP --> KOTEST : Polish Fix Built
```

### 3. MOC Invalidation & Milestone Cut Rules

- **Intra-Milestone (Phase A):** Modifying code backing an `[ok]` test resets `[ok] -> [  ]`; modifying code backing `[ko->ok]` or `[ko->imp]` resets to `[ko->test]` (preserving the `ko->` audit trail).
- **New Milestone Cut (Phase B):** Untouched `{[ok], [ko->ok]} -> [ok]`; touched/risk `{[ok], [ko->ok]} -> [  ]`; `[ko] -> [ko]` (or `[ko->test]`); `{[ko->test], [ko->imp]} -> [ko->test]`; `[NA] -> [NA]`; new tests -> `[  ]`.
- **Closeout (Phase C):** Requires `0 [  ]`, `0 [ko->test]`, and `0 [ko]` (unless explicitly dispositioned); prior FAT freezes as `CONCLUDED & FROZEN`. All `FAT/*.txt` lines stay `<= 88` columns.

---

## Concluded FAT Squashed Defects (`V0.1.0` – `V0.1.1` `[ko->ok]`)

| FAT Ref | Milestone | Subsystem | Root Cause & Verified Remediation (Anti-Regression Invariant) |
| :---: | :---: | :--- | :--- |
| **`FAT 0.1.0 §1.1`** | `V0.1.0` | `Src/metadata.json` | Cloned upstream `cube` kept `Id=cube`, colliding with stock KDE Cube and `kwinrc [Effect-cube]`; assigned dedicated `Id=cube3dwindows` leaving stock `/usr/share/kwin/effects/cube/` untouched. |
| **`FAT 0.1.0 §1.2`** | `V0.1.0` | `VERSION` / `Src/metadata.json` | Initial workspace lacked Single Source of Truth versioning and KPackage metadata validation; added root `VERSION` + `KPackageStructure=KWin/Effect` / `X-Plasma-API=declarativescript` checks. |
| **`FAT 0.1.1 §1.1`** | `V0.1.1` | `builders/linux/BuildDeb.sh` | Stale user-space copy in `~/.local/share/kwin/effects/cube3dwindows/` shadowed system `.deb` upgrades; documented `kpackagetool6 --remove` override cleanup and added `postinst`/`prerm` session D-Bus `unloadEffect`/`loadEffect` hooks. |
| **`FAT 0.1.1 §2.1`** | `V0.1.1` | `Src/contents/ui/main.qml` | Reusing `Meta+C` caused global shortcut conflicts with stock KDE Cube; assigned dedicated `ShortcutHandler` sequence `Meta+Shift+C` with unique action name `Cube3DWindows`. |
| **`FAT 0.1.1 §3.1`** | `V0.1.1` | `Cube.qml`, `CubeFace.qml`, `FloatingWindow.qml` | Cube rendered zero floating windows due to three QML/QtQuick3D 6 defects: `DefaultMaterial` lacks `alphaMode` (fixed via `PrincipledMaterial`), `sharedWindowModel` binding loop (instantiated `WindowModel` inside `CubeFace`), and `Repeater3D` `ReferenceError: model is not defined` (declared `required property QtObject window`). Enforced Qt 6 `QQmlEngine` compilation in Gate 3. |
| **`FAT 0.1.1 §4.1`** | `V0.1.1` | `Src/contents/ui/ScreenView.qml` | Local sky-sphere paths containing spaces and brackets (`[...]`) failed raw `file://` URL parsing and default tonemapping washed out sRGB panoramas; implemented RFC-3986 `encodeLocalPathToFileUrl()`, `TonemapModeNone`, and bundled `skydome_default.jpg` fallback. |
| **`FAT 0.1.1 §5.1`** | `V0.1.1` | `main.xml` / `config.ui` | Config UI lacked sky-sphere bitmap controls and automated parity verification; added sky-sphere widgets bound to `main.xml` and enforced Gate 2 `xmllint` + 1:1 `kcfg_*` parity check. |

---

## Active `V0.1.2` Gate 1 Engineering Invariants & Gate 2 Progress

| Target FAT Ref | Subsystem | Root Cause & Permanent Anti-Regression Invariant |
| :---: | :--- | :--- |
| **`FAT 0.1.2 §1.1`** | `builders/linux/BuildRpm.sh` | `rpmbuild` rejects spaces in `_topdir` paths; always stage RPM builds inside a space-free `mktemp -d` directory with an `EXIT` cleanup trap. |
| **`FAT 0.1.2 §4.2, §4.3`** | `Src/effect/contents/ui/FloatingWindow.qml` | `[ko->test]` (`B8`): Solid `#Cube` backing slabs are skipped on transparent docks (`win.dock`) and replaced with alpha-masked multi-slice 3D extrusion + `BlackBackFace`-aware rear plane matching `SlabThickness` (`1–20 pt`) while keeping transparent margins 100% invisible; normal window slabs inset `frameGeometry` by `1.5 px`. |
| **`FAT 0.1.2 §7.1`** | `Src/effect/contents/ui/config.ui` | `[ko->ok]`: Single `&` in `QTabWidget` / `QGroupBox` titles was swallowed as a Qt mnemonic accelerator; always escape as `&amp;&amp;`. |
| **`FAT 0.1.2 §7.2, §7.3`** | `Src/kcm/cube3dwindows_config.cpp` | In KF6, `KCModule` inherits `QObject` (not `QWidget`), so `K_PLUGIN_CLASS` requires constructor `(QObject *parent, const KPluginMetaData &data)` delegating to `KCModule(parent, data)`. |
| **`FAT 0.1.2 §1.1, §7.2`** | `Src/kcm/CMakeLists.txt` & `builders/bsd/BuildBsd.sh` | Avoid requiring `extra-cmake-modules` on Linux (`find_package(KF6CoreAddons/KF6Config/KF6I18n/KF6KCMUtils)` directly) and support CMake-less FreeBSD builds via direct `/usr/local/libexec/qt6/moc` + `c++` including `-I/usr/local/include/KF6/KConfig` and `-I/usr/local/include/KF6/KI18n`. |
| **`FAT 0.1.2 §6.1, §6.2`** | `Src/effect/contents/ui/ScreenView.qml` | `[ko->test]` (`B1`): Re-encode unencoded `file://` URLs with spaces/brackets via `resolveImageUrl()`/`encodeLocalPathToFileUrl()`, and probe custom sky images asynchronously via `skyImageProbe` so missing/corrupt files fall back cleanly to `skydome_default.jpg`. |
| **`FAT 0.1.2 §2.3, §3.3, §4.6`** | `Src/effect/contents/ui/Cube.qml`, `ScreenView.qml` | `[ko->test]` (`B2`): Guard null `faceRepeater.objectAt(index)` and null `desktop` in `desktopAt()`, `desktopAzimuth()`, and `switchTo()` against rapid desktop teardown races. |
| **`FAT 0.1.2 §5.2, §6.1, §7.1, §7.2`** | `Src/effect/contents/ui/config.ui`, `Src/kcm/cube3dwindows_config.cpp` | `[ko->ok]` (`§7.1`) / `[ko->test]` (`§5.2, §6.1, §7.2`) (`B3`): 4-tab `QTabWidget` UI, stacked Solid Color vs. Sky Sphere pages, KWin D-Bus `VirtualDesktopManager` `<= 2` desktop `FaceOpacity` lock, pure visual `QColorDialog` swatch, and real Dolphin `text/uri-list` drag-and-drop `eventFilter`. |
| **`FAT 0.1.2 §1.3, §2.2`** | `Src/effect/contents/ui/CubeCameraController.qml`, `ScreenView.qml` | `[ko->test]` (`B4`): Renamed shadowed `Item.rotation` quaternion property to `cameraRotation` eliminating Qt 6 QML property-override warnings on load. |
| **`FAT 0.1.2 §9.1, §9.2`** | `Src/effect/contents/ui/ScreenView.qml` | `[ko->test]` (`B5`): Reset `secretKeyBuffer` & `secretBufferResetTimer` in `stopRockMode()`, call `stopRockAudio()` after max stream retries, and made missing-`QtMultimedia` hint OS-agnostic across Linux & FreeBSD. |
| **`FAT 0.1.2 §2.1, §3.1`** | `Src/effect/contents/ui/main.qml`, `PlaceholderView.qml` | `[ko->test]` (`B6`): Synced `ShortcutHandler.text` to `"Toggle PlasmaCube 3D (3D Windows)"` and `PlaceholderView.qml` copy to `>= 1` virtual desktop. |
| **`FAT 0.1.2 §1.1 (BSD)`** | `builders/bsd/BuildPkg.sh` | `[  ]` (`B9`): FreeBSD `plasma6-kwin` 6.7.5+ (`kwin_wayland`) scans `/usr/local/share/kwin-wayland/effects/`; updated `BuildPkg.sh` to install there with a compatibility symlink at `/usr/local/share/kwin/effects/cube3dwindows` for `kwin_x11`. |
| **`FAT 0.1.2 §1.1, §7.1, §7.2`** | `po/generate_translations.py`, `Src/kcm/`, `builders/` | `[ko->ok]` (`§7.1` i18n) / `[ko->test]` (`§1.1, §7.2`) (`B10`, `B11`): Standalone `.kpackage` archives route Settings to `kcm_kwin4_genericscripted` with C++-only buttons hidden and native KDE `contents/locale/*.mo` + `KLocalizedTranslator` 9-language i18n shared 1:1 with `.deb`/`.rpm`/`.pkg` (`0` `/usr/share/locale/` clutter). |
