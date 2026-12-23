# PlasmaCube 3D — Monolithic Localization Guide (`po/`)

> **Project:** PlasmaCube 3D (`cube3dwindows` — KDE Plasma 6 / KWin 6)  
> **Author & Maintainer:** Sergio Melas (`sergiomelas@gmail.com`) © 2026

Following the same monolithic single-script localization architecture as WayPlank, **`po/generate_translations.py`** is the **sole source of truth** for all translations in PlasmaCube 3D.

## Supported Languages (9 Total: 8 Translated + Native English)

| # | Language | Locale | Status |
| :---: | :--- | :---: | :--- |
| 1 | **简体中文** (Simplified Chinese) | `zh_CN` | 100% Translated |
| 2 | **Italiano** (Italian) | `it` | 100% Translated |
| 3 | **Español** (Spanish) | `es` | 100% Translated |
| 4 | **Français** (French) | `fr` | 100% Translated |
| 5 | **Català** (Catalan) | `ca` | 100% Translated |
| 6 | **Deutsch** (German) | `de` | 100% Translated |
| 7 | **Українська** (Ukrainian) | `uk` | 100% Translated |
| 8 | **Русский** (Russian) | `ru` | 100% Translated |
| 9 | **English** | `en` | Native Fallback |

## How It Works (Native KDE `contents/locale/` — Zero `/usr/share/locale/` Pollution)

Running `python3 po/generate_translations.py` (invoked automatically by `builders/linux/BuildBin.sh` and `builders/bsd/BuildBsd.sh`):
1. Generates `po/kwin_effect_cube3dwindows.pot` and all `po/<lang>.po` GNU gettext catalogs, compiling & validating each via `msgfmt -c -v` into `build/locale/<lang>/LC_MESSAGES/kwin_effect_cube3dwindows.mo`.
2. Syncs localized `Name[<lang>]`, `Description[<lang>]`, and `X-KWin-Config-TranslationDomain` into `Src/effect/metadata.json`.
3. Generates `Src/effect/contents/ui/i18n.js` for the 4 QML runtime strings (`main.qml`, `PlaceholderView.qml`).
4. Builders bundle `contents/locale/<lang>/LC_MESSAGES/kwin_effect_cube3dwindows.mo` inside both the standalone `.kpackage` (translated natively by KWin's `kcm_kwin4_genericscripted` + `KLocalizedTranslator`) and `.deb`/`.rpm`/`.pkg` (translated natively by `kwin_cube3dwindows_config.so` + `KLocalizedTranslator`) — zero `/usr/share/locale/` files!

## Contributing a New Language or Fix

Edit **only** `po/generate_translations.py`, then run:

```bash
python3 po/generate_translations.py
```

Zero C++, XML, or build script changes are required.
