#!/usr/bin/env bash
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
# PlasmaCube 3D — Linux Native Qt6/KF6 Settings KCM Plugin Builder
# Compiles ONLY the Linux native shared library (kwin_cube3dwindows_config.so).
# For the universal OS-agnostic KPackage + 4-Gate Firewall, see builders/kde/BuildKPackage.sh.
# Usage: ./builders/linux/BuildBin.sh
# Outputs: build/linux/kwin_cube3dwindows_config.so

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

VERSION="$(awk -F= '/^Version=/{print $2; exit}' VERSION | tr -d '[:space:]')"
KCM_DIR="$ROOT_DIR/Src/kcm"
OUT_DIR="$ROOT_DIR/build/linux"
KCM_BUILD_DIR="$ROOT_DIR/build/.kcm_linux"

echo "================================================================"
echo " PlasmaCube 3D — Linux Native KCM Library Build (v${VERSION})"
echo "================================================================"

mkdir -p "$OUT_DIR"
rm -rf "$KCM_BUILD_DIR"
cmake -S "$KCM_DIR" -B "$KCM_BUILD_DIR" -DCMAKE_BUILD_TYPE=Release >/dev/null
cmake --build "$KCM_BUILD_DIR" -j"$(nproc 2>/dev/null || echo 4)"
install -m 0755 "$KCM_BUILD_DIR/kwin_cube3dwindows_config.so" "$OUT_DIR/kwin_cube3dwindows_config.so"
rm -rf "$KCM_BUILD_DIR"

echo "[OK] Built native Linux KCM library:"
ls -lh "$OUT_DIR/kwin_cube3dwindows_config.so"
