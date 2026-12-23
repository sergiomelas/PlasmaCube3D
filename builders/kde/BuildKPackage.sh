#!/bin/sh
#
#  Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>
#
#  This file is part of PlasmaCube 3D.
#
#  PlasmaCube 3D is free software: you can redistribute it and/or modify
#  it under the terms of the GNU General Public License as published by
#  the Free Software Foundation, either version 2 of the License, or
#  version 3 of the License.
#
#  PlasmaCube 3D is distributed in the hope that it will be useful,
#  but WITHOUT ANY WARRANTY; without even the implied warranty of
#  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
#  GNU General Public License for more details.
#
#  You should have received a copy of the GNU General Public License
#  along with this program.  If not, see <https://www.gnu.org/licenses/>.
#
# PlasmaCube 3D — Universal OS-Agnostic KPackage Builder & 4-Gate Firewall (POSIX sh)
# Works identically on Linux and FreeBSD with zero C++ compiler or -dev dependencies.
# Usage: /bin/sh ./builders/kde/BuildKPackage.sh
# Output: build/kde/cube3dwindows_<ver>.kpackage

set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
ROOT_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/../.." && pwd)"
cd "$ROOT_DIR"

VERSION="$(awk -F= '/^Version=/{print $2; exit}' VERSION | tr -d '[:space:]')"
SRC_DIR="${ROOT_DIR}/Src/effect"
KCM_DIR="${ROOT_DIR}/Src/kcm"
PKG_ID="cube3dwindows"
OUT_DIR="${ROOT_DIR}/build/kde"
KPKG_ARCHIVE="${OUT_DIR}/${PKG_ID}_${VERSION}.kpackage"
STAGE_DIR=""

cleanup_kpackage() {
  if [ -n "$STAGE_DIR" ] && [ -d "$STAGE_DIR" ]; then
    rm -rf "$STAGE_DIR"
  fi
  rm -rf "${ROOT_DIR}/build/locale" "${ROOT_DIR}/build/.staging_effect"
}
trap cleanup_kpackage EXIT INT TERM

PYTHON_BIN=""
if command -v python3 >/dev/null 2>&1; then
  PYTHON_BIN="python3"
elif command -v python3.11 >/dev/null 2>&1; then
  PYTHON_BIN="python3.11"
else
  echo "[FAIL] python3 is required for i18n, validation, and KPackage assembly." >&2
  exit 1
fi

echo "================================================================"
echo " PlasmaCube 3D — Universal KPackage & 4-Gate Firewall (v${VERSION})"
echo "================================================================"

echo "[i18n] Generating translations (po/ -> contents/locale/*.mo, metadata.json, i18n.js)..."
"$PYTHON_BIN" "${ROOT_DIR}/po/generate_translations.py"

echo "[Gate 1] Validating Src/effect/metadata.json and VERSION parity..."
"$PYTHON_BIN" - "${SRC_DIR}/metadata.json" "$VERSION" "$PKG_ID" <<'PY'
import json, sys
meta_path, expected_ver, expected_id = sys.argv[1], sys.argv[2], sys.argv[3]
with open(meta_path, "r", encoding="utf-8") as f:
    data = json.load(f)

assert data.get("KPackageStructure") == "KWin/Effect", "KPackageStructure must be KWin/Effect"
assert data.get("X-Plasma-API") == "declarativescript", "X-Plasma-API must be declarativescript"
assert data.get("X-KDE-ConfigModule") == "kwin_cube3dwindows_config", "X-KDE-ConfigModule must be kwin_cube3dwindows_config"
kplugin = data.get("KPlugin", {})
assert kplugin.get("Id") == expected_id, f"KPlugin.Id mismatch: {kplugin.get('Id')} != {expected_id}"
assert kplugin.get("Version") == expected_ver, f"KPlugin.Version ({kplugin.get('Version')}) != VERSION ({expected_ver})"
print(f"[Gate 1] GREEN: metadata.json valid (Id={expected_id}, Version={expected_ver})")
PY

echo "[Gate 2] Validating XML schemas & KConfigXT <-> config.ui parity..."
if command -v xmllint >/dev/null 2>&1; then
  xmllint --noout "${SRC_DIR}/contents/config/main.xml"
  xmllint --noout "${SRC_DIR}/contents/ui/config.ui"
fi

"$PYTHON_BIN" - "${SRC_DIR}/contents/config/main.xml" "${SRC_DIR}/contents/ui/config.ui" <<'PY'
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

echo "[Gate 3] Checking QML sources (Qt 6 QQmlEngine / qmllint / structural check)..."
if "$PYTHON_BIN" -c "import PyQt6.QtQml, PyQt6.QtQuick" 2>/dev/null; then
  QT_QPA_PLATFORM=offscreen "$PYTHON_BIN" - "${SRC_DIR}/contents/ui" <<'PY'
import glob, os, sys
from PyQt6.QtCore import QUrl, QObject, pyqtProperty, pyqtSignal
from PyQt6.QtGui import QGuiApplication
from PyQt6.QtQuick import QQuickItem
from PyQt6.QtQml import QQmlEngine, QQmlComponent, qmlRegisterType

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
  for qml_file in "${SRC_DIR}"/contents/ui/*.qml; do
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
  "$PYTHON_BIN" - "${SRC_DIR}/contents/ui" <<'PY'
import glob, os, sys
qml_files = sorted(glob.glob(os.path.join(sys.argv[1], "*.qml")))
assert qml_files, "No QML files found!"
for path in qml_files:
    with open(path, "r", encoding="utf-8") as f:
        src = f.read()
    i, n, stack = 0, len(src), []
    pairs = {"}": "{", ")": "(", "]": "["}
    while i < n:
        ch = src[i]
        if ch == "/" and i + 1 < n and src[i + 1] == "/":
            i = src.find("\n", i)
            if i == -1: break
        elif ch == "/" and i + 1 < n and src[i + 1] == "*":
            end = src.find("*/", i + 2)
            if end == -1: raise SystemExit(f"Unterminated block comment in {path}")
            i = end + 2; continue
        elif ch in ('"', "'"):
            q = ch; i += 1
            while i < n and src[i] != q:
                i += 2 if src[i] == "\\" else 1
        elif ch in "{([":
            stack.append(ch)
        elif ch in "})]":
            if not stack or stack[-1] != pairs[ch]:
                raise SystemExit(f"Unbalanced '{ch}' in {path}")
            stack.pop()
        i += 1
    if stack:
        raise SystemExit(f"Unclosed {stack} in {path}")
print(f"[Gate 3] GREEN: {len(qml_files)} QML files passed structural balance check")
PY
fi

echo "[Gate 4] Checking source hygiene (OS-agnostic QML, zero hardcoded paths)..."
if grep -rnE '/home/[a-zA-Z0-9._-]+/|/proc/|/sys/' "$SRC_DIR" "$KCM_DIR"; then
  echo "GATE 4 FAIL: Hardcoded /home/, /proc/, or /sys/ path found in Src/!" >&2
  exit 1
fi
echo "[Gate 4] GREEN: Src/effect and Src/kcm are 100% OS-agnostic (zero leaks)"

echo "[Stage] Assembling universal KPackage in build/kde/..."
STAGE_DIR="$(mktemp -d)"
mkdir -p "$OUT_DIR" "${STAGE_DIR}/contents/config" "${STAGE_DIR}/contents/ui"
rm -f "${OUT_DIR}/${PKG_ID}"_*.kpackage \
      "${ROOT_DIR}/build/${PKG_ID}"_*.kpackage \
      "${ROOT_DIR}/build/linux/${PKG_ID}"_*.kpackage \
      "${ROOT_DIR}/build/bsd/${PKG_ID}"_*.kpackage

install -m 0644 "${SRC_DIR}/metadata.json" "${STAGE_DIR}/metadata.json"
install -m 0644 "${SRC_DIR}/contents/config/main.xml" "${STAGE_DIR}/contents/config/main.xml"
for f in "${SRC_DIR}"/contents/ui/*; do
  [ -f "$f" ] || continue
  install -m 0644 "$f" "${STAGE_DIR}/contents/ui/$(basename "$f")"
done
if [ -d "${ROOT_DIR}/build/locale" ]; then
  cp -R "${ROOT_DIR}/build/locale" "${STAGE_DIR}/contents/locale"
fi

"$PYTHON_BIN" - "$STAGE_DIR" "$KPKG_ARCHIVE" <<'PY'
import json, os, sys, zipfile
src_dir, archive_path = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(archive_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    for root, _, files in os.walk(src_dir):
        for fn in sorted(files):
            full = os.path.join(root, fn)
            rel = os.path.relpath(full, src_dir)
            if rel == "metadata.json":
                # Standalone .kpackage has no native C++ .so: route Settings to KWin's
                # built-in kcm_kwin4_genericscripted (C++-only buttons stay hidden in config.ui).
                with open(full, "r", encoding="utf-8") as mf:
                    meta = json.load(mf)
                meta["X-KDE-ConfigModule"] = "kcm_kwin4_genericscripted"
                zf.writestr(rel, json.dumps(meta, indent=4, ensure_ascii=False) + "\n")
            else:
                zf.write(full, rel)
PY

echo "[OK] Built universal OS-agnostic KPackage:"
ls -lh "$KPKG_ARCHIVE"
