# Desktop Cube (3D Windows) — Effetto KWin per KDE Plasma 6

**Autore / Maintainer:** Sergio Melas (`sergiomelas@gmail.com`)  
**ID Effetto:** `cube3dwindows`  
**Tecnologia:** 100% puro QML + QtQuick3D + KConfigXT XML (zero C++)  
**Base upstream:** Derivato dall'effetto ufficiale `cube` di KDE Plasma 6 (copia di riferimento in `Original/`)

---

## Caratteristiche principali

- **Finestre 3D in rilievo (`+Z`):** ogni finestra visibile è un `Model` 3D indipendente con texture live `KWinComponents.WindowThumbnail`, sollevata dal piano del cubo in base allo `stackingOrder` normalizzato per faccia.
- **Elevazione dedicata per pannelli e dock (es. WayPlank / pannelli Plasma):** quota Z configurabile e opzione per mantenere sempre i dock davanti alle finestre normali/massimizzate.
- **Ombre proiettate sul piano base (`z = 0`):** ombre morbide animate in sincrono con il sollevamento, senza Z-fighting.
- **Opacità facce configurabile:** cubo opaco (`100%`) o semitrasparente (`10%–99%`).
- **Animazione fluida entrata/uscita:** le finestre si sollevano dolcemente all'apertura del cubo e rientrano a filo desktop alla chiusura.
- **Multi-monitor, HiDPI e clip bordi:** coordinate logiche 1:1 con supporto `bufferGeometry` (ombre CSD e dock trasparenti) e ritaglio opzionale ai bordi delle facce.
- **Configurazione nativa in Impostazioni di Sistema:** tramite `kcm_kwin4_genericscripted` (`Src/contents/config/main.xml` + `Src/contents/ui/config.ui`).

---

## Struttura del repository

```text
.
├── Original/                    # Copia intatta di /usr/share/kwin/effects/cube/ (riferimento)
├── Src/                         # Sorgenti dell'effetto KWin cube3dwindows
│   ├── metadata.json
│   └── contents/
│       ├── config/main.xml
│       └── ui/{main,ScreenView,Cube,CubeFace,DesktopBaseView,FloatingWindow,CubeCameraController,PlaceholderView}.qml
│              config.ui, constants.js
├── builders/linux/
│   ├── BuildBin.sh              # Validazione (4 gate) + pacchetto .kpackage in build/linux/
│   └── BuildDeb.sh              # Compilazione pacchetto Debian (.deb) in build/linux/
├── VERSION                      # Versione unica di riferimento (Single Source of Truth)
├── COPYING                      # Licenza GPL-2.0 / GPL-3.0
└── README.md                    # Questo file
```

---

## Prerequisiti

- **KDE Plasma 6 / KWin 6** (`kwin-common`, `kwin-wayland` o `kwin-x11`)
- **QtQuick3D QML module** (`qml6-module-qtquick3d`)
- Almeno **3 desktop virtuali** configurati (*Impostazioni di Sistema → Gestione finestre → Desktop virtuali*)
- Per la compilazione/validazione: `bash`, `python3`, `dpkg-deb` (opzionali: `xmllint`, `qt6-declarative-dev-tools` per `qmllint`)

---

## 1. Compilazione (Build & Packaging)

### A. Validazione e build del KPackage (`.kpackage`)

```bash
./builders/linux/BuildBin.sh
```

Esegue i 4 gate automatici (JSON/`VERSION`, XML + parità `main.xml`↔`config.ui`, controllo QML, hygiene) e genera:
- `build/linux/cube3dwindows/`
- `build/linux/cube3dwindows_<versione>.kpackage`

### B. Compilazione del pacchetto Debian (`.deb`)

```bash
./builders/linux/BuildDeb.sh
```

Esegue automaticamente `BuildBin.sh` e genera:
- `build/linux/kwin-effect-cube3dwindows_<versione>_all.deb`

---

## 2. Installazione

Puoi scegliere tra **installazione di sistema via `.deb`** oppure **installazione user-space** (consigliata durante sviluppo/test).

### Opzione A — Installazione di sistema da pacchetto `.deb`

```bash
sudo apt install ./build/linux/kwin-effect-cube3dwindows_*.deb
```

Installa l'effetto in `/usr/share/kwin-wayland/effects/cube3dwindows/`.

**Disinstallazione del `.deb`:**
```bash
sudo apt remove kwin-effect-cube3dwindows
```

### Opzione B — Installazione user-space (senza `sudo`)

Installa in `~/.local/share/kwin/effects/cube3dwindows/`:

```bash
# Prima installazione (dalla cartella Src/ oppure dall'archivio .kpackage)
kpackagetool6 --type KWin/Effect --install ./Src

# Aggiornamento rapido dopo modifiche ai file in Src/
kpackagetool6 --type KWin/Effect --upgrade ./Src

# Rimozione user-space
kpackagetool6 --type KWin/Effect --remove cube3dwindows
```

*(Nota: se hai installato sia user-space in `~/.local/share/kwin/effects/cube3dwindows/` che via `.deb` in `/usr/share/kwin/effects/cube3dwindows/`, la copia user-space ha priorità su quella di sistema.)*

---

## 3. Attivazione, ricaricamento live e uso

### Attivazione da Impostazioni di Sistema
1. Apri **Impostazioni di Sistema → Gestione finestre → Effetti del desktop**.
2. Disattiva il vecchio effetto **Cubo** (`cube`) se attivo.
3. Attiva **Cubo Desktop (Finestre 3D)** (`cube3dwindows`) e clicca l'icona di configurazione per regolare elevazione Z, dock/WayPlank, ombre e opacità facce.

### Ricaricamento live in KWin (senza logout)

```bash
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect cube3dwindows
qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect cube3dwindows
```

### Scorciatoie e controlli
- **Attiva / disattiva cubo:** `Meta+Shift+C` (personalizzabile in *Impostazioni di Sistema → Scorciatoie → KWin → Toggle Desktop Cube (3D Windows)*)
- **Orbita / Zoom:** trascinamento mouse + rotella
- **Cambio faccia:** tasti freccia `←` / `→`, clic su una faccia/finestra oppure `Invio` / `Spazio`
- **Esci senza cambiare desktop:** `Esc`

---

## 4. Debug e log live KWin

Per vedere in tempo reale eventuali errori o warning QML di KWin su Wayland:

```bash
journalctl --user -u plasma-kwin_wayland -f
```
