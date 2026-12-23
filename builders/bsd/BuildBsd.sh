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
# PlasmaCube 3D — FreeBSD Native Qt6/KF6 Settings KCM Plugin Builder (POSIX sh)
# Compiles ONLY the FreeBSD native shared library (kwin_cube3dwindows_config.so).
# For the universal OS-agnostic KPackage + 4-Gate Firewall, see builders/kde/BuildKPackage.sh.
# Usage: /bin/sh ./builders/bsd/BuildBsd.sh
# Outputs: build/bsd/kwin_cube3dwindows_config.so

set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
ROOT_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/../.." && pwd)"
cd "$ROOT_DIR"

VERSION="$(awk -F= '/^Version=/{print $2; exit}' VERSION | tr -d '[:space:]')"
KCM_DIR="${ROOT_DIR}/Src/kcm"
OUT_DIR="${ROOT_DIR}/build/bsd"
KCM_BUILD_DIR="${ROOT_DIR}/build/.kcm_bsd"

echo "================================================================"
echo " PlasmaCube 3D — FreeBSD Native KCM Library Build (v${VERSION})"
echo "================================================================"

mkdir -p "$OUT_DIR"

if [ "$(uname -s)" != "FreeBSD" ]; then
  echo "[SKIP] Not running on FreeBSD — native FreeBSD .so compilation skipped."
  exit 0
fi

rm -rf "$KCM_BUILD_DIR"
if command -v cmake >/dev/null 2>&1; then
  cmake -S "$KCM_DIR" -B "$KCM_BUILD_DIR" -DCMAKE_BUILD_TYPE=Release >/dev/null
  cmake --build "$KCM_BUILD_DIR" -j"$(sysctl -n hw.ncpu 2>/dev/null || echo 4)"
  install -m 0755 "${KCM_BUILD_DIR}/kwin_cube3dwindows_config.so" "${OUT_DIR}/kwin_cube3dwindows_config.so"
else
  mkdir -p "$KCM_BUILD_DIR"
  MOC_BIN=""
  if [ -x /usr/local/libexec/qt6/moc ]; then
    MOC_BIN="/usr/local/libexec/qt6/moc"
  elif command -v moc6 >/dev/null 2>&1; then
    MOC_BIN="$(command -v moc6)"
  else
    echo "[FAIL] Neither cmake nor /usr/local/libexec/qt6/moc found on FreeBSD!" >&2
    exit 1
  fi
  "$MOC_BIN" \
    -I/usr/local/include/qt6 \
    -I/usr/local/include/qt6/QtCore \
    -I/usr/local/include/qt6/QtGui \
    -I/usr/local/include/qt6/QtWidgets \
    -I/usr/local/include/qt6/QtUiTools \
    -I/usr/local/include/qt6/QtDBus \
    -I/usr/local/include/KF6 \
    -I/usr/local/include/KF6/KCMUtils \
    -I/usr/local/include/KF6/KCMUtilsCore \
    -I/usr/local/include/KF6/KConfig \
    -I/usr/local/include/KF6/KConfigCore \
    -I/usr/local/include/KF6/KConfigGui \
    -I/usr/local/include/KF6/KCoreAddons \
    -I/usr/local/include/KF6/KI18n \
    "${KCM_DIR}/cube3dwindows_config.cpp" \
    -o "${KCM_BUILD_DIR}/cube3dwindows_config.moc"
  c++ -std=c++20 -O2 -Wall -Wextra -fPIC -shared \
    -I"${KCM_BUILD_DIR}" \
    -I/usr/local/include/qt6 \
    -I/usr/local/include/qt6/QtCore \
    -I/usr/local/include/qt6/QtGui \
    -I/usr/local/include/qt6/QtWidgets \
    -I/usr/local/include/qt6/QtUiTools \
    -I/usr/local/include/qt6/QtDBus \
    -I/usr/local/include/KF6 \
    -I/usr/local/include/KF6/KCMUtils \
    -I/usr/local/include/KF6/KCMUtilsCore \
    -I/usr/local/include/KF6/KConfig \
    -I/usr/local/include/KF6/KConfigCore \
    -I/usr/local/include/KF6/KConfigGui \
    -I/usr/local/include/KF6/KCoreAddons \
    -I/usr/local/include/KF6/KI18n \
    "${KCM_DIR}/cube3dwindows_config.cpp" \
    -L/usr/local/lib -L/usr/local/lib/qt6 \
    -Wl,-rpath,/usr/local/lib/qt6 \
    -lKF6KCMUtils -lKF6ConfigGui -lKF6ConfigCore -lKF6CoreAddons -lKF6I18n \
    -lQt6UiTools -lQt6Widgets -lQt6Gui -lQt6DBus -lQt6Core \
    -o "${KCM_BUILD_DIR}/kwin_cube3dwindows_config.so"
  install -m 0755 "${KCM_BUILD_DIR}/kwin_cube3dwindows_config.so" "${OUT_DIR}/kwin_cube3dwindows_config.so"
fi
rm -rf "$KCM_BUILD_DIR"

echo "[OK] Built native FreeBSD KCM library:"
ls -lh "${OUT_DIR}/kwin_cube3dwindows_config.so"
