#!/usr/bin/env bash
#
# Desktop Cube (3D Windows) — Linux KPackage Validator & Builder
# Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>
#
# Usage: ./builders/linux/BuildBin.sh
# Outputs:
#   build/linux/cube3dwindows/
#   build/linux/cube3dwindows_<ver>.kpackage

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

VERSION="$(awk -F= '/^Version=/{print $2; exit}' VERSION | tr -d '[:space:]')"
SRC_DIR="$ROOT_DIR/Src"
OUT_DIR="$ROOT_DIR/build/linux"
PKG_ID="cube3dwindows"
PKG_DIR="$OUT_DIR/${PKG_ID}"
KPKG_ARCHIVE="$OUT_DIR/${PKG_ID}_${VERSION}.kpackage"

echo "================================================================"
echo " Desktop Cube (3D Windows) Linux KPackage Build (v${VERSION})"
echo "================================================================"

echo "[Gate 1] Validating Src/metadata.json and VERSION parity..."
python3 - "$SRC_DIR/metadata.json" "$VERSION" "$PKG_ID" <<'PY'
import json, sys
meta_path, expected_ver, expected_id = sys.argv[1], sys.argv[2], sys.argv[3]
with open(meta_path, "r", encoding="utf-8") as f:
    data = json.load(f)

assert data.get("KPackageStructure") == "KWin/Effect", "KPackageStructure must be KWin/Effect"
assert data.get("X-Plasma-API") == "declarativescript", "X-Plasma-API must be declarativescript"
assert data.get("X-KDE-ConfigModule") == "kcm_kwin4_genericscripted", "X-KDE-ConfigModule must be kcm_kwin4_genericscripted"
kplugin = data.get("KPlugin", {})
assert kplugin.get("Id") == expected_id, f"KPlugin.Id mismatch: {kplugin.get('Id')} != {expected_id}"
assert kplugin.get("Version") == expected_ver, f"KPlugin.Version ({kplugin.get('Version')}) != VERSION ({expected_ver})"
print(f"[Gate 1] GREEN: metadata.json valid (Id={expected_id}, Version={expected_ver})")
PY

echo "[Gate 2] Validating XML schemas & KConfigXT <-> config.ui parity..."
if command -v xmllint >/dev/null 2>&1; then
  xmllint --noout "$SRC_DIR/contents/config/main.xml"
  xmllint --noout "$SRC_DIR/contents/ui/config.ui"
fi

python3 - "$SRC_DIR/contents/config/main.xml" "$SRC_DIR/contents/ui/config.ui" <<'PY'
import sys, xml.etree.ElementTree as ET

kcfg_path, ui_path = sys.argv[1], sys.argv[2]
kcfg_root = ET.parse(kcfg_path).getroot()
entries = set()
for elem in kcfg_root.iter():
    if elem.tag.endswith("entry") and "name" in elem.attrib:
        entries.add(elem.attrib["name"])

ui_root = ET.parse(ui_path).getroot()
ui_keys = set()
for widget in ui_root.iter("widget"):
    name = widget.attrib.get("name", "")
    if name.startswith("kcfg_"):
        ui_keys.add(name[len("kcfg_"):])

missing = sorted(ui_keys - entries)
if missing:
    raise SystemExit(f"GATE 2 FAIL: config.ui references undefined main.xml entries: {missing}")

print(f"[Gate 2] GREEN: {len(entries)} KConfigXT entries, {len(ui_keys)} bound config.ui widgets (0 mismatches)")
PY

echo "[Gate 3] Compiling QML files via Qt 6 QQmlEngine / qmllint..."
if python3 -c "import PyQt6.QtQml, PyQt6.QtQuick" 2>/dev/null; then
  QT_QPA_PLATFORM=offscreen python3 - "$SRC_DIR/contents/ui" <<'PY'
import glob, os, sys
from PyQt6.QtCore import QUrl, QObject, QCoreApplication, pyqtProperty, pyqtSignal, pyqtClassInfo
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickItem
from PyQt6.QtQml import QQmlEngine, QQmlComponent, QQmlListProperty, qmlRegisterType

class DummyEffect(QQuickItem):
    delegate = pyqtProperty("QVariant", lambda s: None, lambda s, v: None)

class DummyObj(QObject):
    activity = pyqtProperty("QVariant", lambda s: None, lambda s, v: None)
    desktop = pyqtProperty("QVariant", lambda s: None, lambda s, v: None)
    screenName = pyqtProperty(str, lambda s: "", lambda s, v: None)
    windowModel = pyqtProperty("QVariant", lambda s: None, lambda s, v: None)
    mode = pyqtProperty(int, lambda s: 0, lambda s, v: None)
    edge = pyqtProperty(int, lambda s: 0, lambda s, v: None)
    name = pyqtProperty(str, lambda s: "", lambda s, v: None)
    text = pyqtProperty(str, lambda s: "", lambda s, v: None)
    sequence = pyqtProperty("QVariant", lambda s: None, lambda s, v: None)
    activated = pyqtSignal()

class DummyThumb(QQuickItem):
    wId = pyqtProperty("QVariant", lambda s: None, lambda s, v: None)
    client = pyqtProperty("QVariant", lambda s: None, lambda s, v: None)

app = QGuiApplication(sys.argv)
engine = QQmlEngine()
qmlRegisterType(DummyEffect, "org.kde.kwin", 3, 0, "SceneEffect")
for name in ["ScreenEdgeHandler", "ShortcutHandler", "Workspace", "SceneView",
             "WindowModel", "WindowFilterModel", "VirtualDesktopModel"]:
    qmlRegisterType(DummyObj, "org.kde.kwin", 3, 0, name)
qmlRegisterType(DummyThumb, "org.kde.kwin", 3, 0, "WindowThumbnail")

ui_dir = sys.argv[1]
qml_files = sorted(glob.glob(os.path.join(ui_dir, "*.qml")))
errors = 0
for path in qml_files:
    comp = QQmlComponent(engine, QUrl.fromLocalFile(path))
    if comp.isError():
        print(f"GATE 3 FAIL in {os.path.basename(path)}:", file=sys.stderr)
        for e in comp.errors():
            print("  ", e.toString(), file=sys.stderr)
        errors += 1
if errors:
    sys.exit(1)
print(f"[Gate 3] GREEN: {len(qml_files)} QML files compiled cleanly via Qt 6 QQmlEngine (0 errors)")
PY
elif [ -x /usr/lib/qt6/bin/qmllint ] || command -v qmllint6 >/dev/null 2>&1; then
  QMLLINT_BIN="$(command -v qmllint6 2>/dev/null || echo /usr/lib/qt6/bin/qmllint)"
  QML_ERRORS=0
  for qml_file in "$SRC_DIR"/contents/ui/*.qml; do
    if ! LINT_OUT="$("$QMLLINT_BIN" --bare "$qml_file" 2>&1)"; then
      if printf '%s\n' "$LINT_OUT" | grep -qiE "Syntax error|Expected token|Unexpected token"; then
        printf '%s\n' "$LINT_OUT" >&2
        QML_ERRORS=1
      fi
    fi
  done
  if [ "$QML_ERRORS" -ne 0 ]; then
    echo "GATE 3 FAIL: QML syntax error detected!" >&2
    exit 1
  fi
  echo "[Gate 3] GREEN: 0 QML syntax errors via ${QMLLINT_BIN}"
else
  echo "[Gate 3] WARN: neither PyQt6.QtQml nor qmllint6 installed; skipping QML compile gate"
fi

echo "[Gate 4] Checking source hygiene..."
if grep -rnE '/home/[a-zA-Z0-9._-]+/' "$SRC_DIR"; then
  echo "GATE 4 FAIL: Hardcoded /home/ path found in Src/!" >&2
  exit 1
fi
echo "[Gate 4] GREEN: Src/ is clean and portable"

echo "[Stage] Assembling clean KPackage in build/linux/..."
rm -rf "$PKG_DIR" "$OUT_DIR"/${PKG_ID}_*.kpackage
mkdir -p "$PKG_DIR/contents/config" "$PKG_DIR/contents/ui"

install -m 0644 "$SRC_DIR/metadata.json" "$PKG_DIR/metadata.json"
install -m 0644 "$SRC_DIR/contents/config/main.xml" "$PKG_DIR/contents/config/main.xml"
for f in "$SRC_DIR"/contents/ui/*; do
  [ -f "$f" ] || continue
  install -m 0644 "$f" "$PKG_DIR/contents/ui/$(basename "$f")"
done

python3 - "$PKG_DIR" "$KPKG_ARCHIVE" <<'PY'
import os, sys, zipfile
src_dir, archive_path = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(archive_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    for root, _, files in os.walk(src_dir):
        for fn in sorted(files):
            full = os.path.join(root, fn)
            rel = os.path.relpath(full, src_dir)
            zf.write(full, rel)
PY

echo "[OK] Built KPackage deliverables in build/linux/:"
ls -lh "$KPKG_ARCHIVE"
find "$PKG_DIR" -type f | sort
