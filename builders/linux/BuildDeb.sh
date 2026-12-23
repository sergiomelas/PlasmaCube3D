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
# PlasmaCube 3D — Debian/Ubuntu .deb Package Builder
# Usage: ./builders/linux/BuildDeb.sh
# Outputs: build/linux/kwin-effect-cube3dwindows_<ver>_<arch>.deb

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

/bin/sh "$ROOT_DIR/builders/kde/BuildKPackage.sh"
"$ROOT_DIR/builders/linux/BuildBin.sh"

VERSION="$(awk -F= '/^Version=/{print $2; exit}' VERSION | tr -d '[:space:]')"
PKG_NAME="kwin-effect-cube3dwindows"
EFFECT_ID="cube3dwindows"
ARCH="$(dpkg --print-architecture 2>/dev/null || echo amd64)"
MULTIARCH="$(dpkg-architecture -qDEB_HOST_MULTIARCH 2>/dev/null || echo x86_64-linux-gnu)"
QT6_KWIN_CFG_DIR="usr/lib/${MULTIARCH}/qt6/plugins/kwin/effects/configs"
OUT_DIR="$ROOT_DIR/build/linux"
KPKG_ARCHIVE="$ROOT_DIR/build/kde/${EFFECT_ID}_${VERSION}.kpackage"
STAGE_DIR="$(mktemp -d)"
DEB_PATH="$OUT_DIR/${PKG_NAME}_${VERSION}_${ARCH}.deb"

cleanup_deb() {
  rm -rf "$STAGE_DIR"
}
trap cleanup_deb EXIT INT TERM

mkdir -p \
  "$STAGE_DIR/DEBIAN" \
  "$STAGE_DIR/${QT6_KWIN_CFG_DIR}" \
  "$STAGE_DIR/usr/share/kwin-wayland/effects/${EFFECT_ID}" \
  "$STAGE_DIR/usr/share/doc/${PKG_NAME}"

install -m 0755 "$OUT_DIR/kwin_cube3dwindows_config.so" \
  "$STAGE_DIR/${QT6_KWIN_CFG_DIR}/kwin_cube3dwindows_config.so"

python3 - "$KPKG_ARCHIVE" "$STAGE_DIR/usr/share/kwin-wayland/effects/${EFFECT_ID}" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "r") as zf:
    zf.extractall(sys.argv[2])
PY
# Native .deb ships kwin_cube3dwindows_config.so -> use Src/effect/metadata.json (native KCM module)
install -m 0644 "$ROOT_DIR/Src/effect/metadata.json" \
  "$STAGE_DIR/usr/share/kwin-wayland/effects/${EFFECT_ID}/metadata.json"

install -m 0644 "$ROOT_DIR/README.md" "$STAGE_DIR/usr/share/doc/${PKG_NAME}/README.md"
install -m 0644 "$ROOT_DIR/VERSION"   "$STAGE_DIR/usr/share/doc/${PKG_NAME}/VERSION"
install -m 0644 "$ROOT_DIR/COPYING"   "$STAGE_DIR/usr/share/doc/${PKG_NAME}/copyright"

INSTALLED_SIZE="$(du -sk "$STAGE_DIR/usr" | awk '{print $1}')"

cat > "$STAGE_DIR/DEBIAN/control" <<EOF
Package: ${PKG_NAME}
Version: ${VERSION}
Section: kde
Priority: optional
Architecture: ${ARCH}
Installed-Size: ${INSTALLED_SIZE}
Depends: kwin-common, qml6-module-qtquick3d, libkf6kcmutils6, libkf6configcore6, libkf6configgui6, libkf6coreaddons6, libkf6i18n6, libqt6uitools6
Recommends: kwin-wayland | kwin-x11, qml6-module-qtmultimedia
Maintainer: Sergio Melas <sergiomelas@gmail.com>
Description: PlasmaCube 3D — KDE Plasma 6 Desktop Cube with 3D floating windows
 QML and QtQuick3D KWin desktop effect derived from KDE Plasma 6's official
 Desktop Cube, bundled with a native Qt6/KF6 Settings KCM plugin. Renders
 thick 3D desktop and floating window slabs elevated along +Z by stacking
 order, projected base-plane shadows, configurable face opacity, smooth
 enter/exit animations, and an infinite 360-degree sky-sphere backdrop.
EOF

cat > "$STAGE_DIR/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "configure" ]; then
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database -q /usr/share/applications || true
  fi
  QDBUS_BIN=""
  if command -v qdbus6 >/dev/null 2>&1; then
    QDBUS_BIN="$(command -v qdbus6)"
  elif command -v qdbus-qt6 >/dev/null 2>&1; then
    QDBUS_BIN="$(command -v qdbus-qt6)"
  fi

  if [ -n "$QDBUS_BIN" ]; then
    for bus in /run/user/*/bus; do
      [ -S "$bus" ] || continue
      uid="$(basename "$(dirname "$bus")")"
      user="$(awk -F: -v u="$uid" '$3 == u { print $1; exit }' /etc/passwd)"
      [ -n "$user" ] || continue
      if command -v runuser >/dev/null 2>&1; then
        runuser -u "$user" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=${bus}" \
          "$QDBUS_BIN" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect cube3dwindows >/dev/null 2>&1 || true
        runuser -u "$user" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=${bus}" \
          "$QDBUS_BIN" org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect cube3dwindows >/dev/null 2>&1 || true
      else
        su -s /bin/sh "$user" -c "DBUS_SESSION_BUS_ADDRESS='unix:path=${bus}' '${QDBUS_BIN}' org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect cube3dwindows" >/dev/null 2>&1 || true
        su -s /bin/sh "$user" -c "DBUS_SESSION_BUS_ADDRESS='unix:path=${bus}' '${QDBUS_BIN}' org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect cube3dwindows" >/dev/null 2>&1 || true
      fi
    done
  fi
  echo "Installed KWin effect 'cube3dwindows' to /usr/share/kwin-wayland/effects/cube3dwindows/ (reloaded in active KWin sessions)."
  echo "Note: if upgrading an already-opened effect in the current Plasma session, log out and back in to clear KWin's in-RAM QML cache."
fi
EOF
chmod 0755 "$STAGE_DIR/DEBIAN/postinst"

cat > "$STAGE_DIR/DEBIAN/prerm" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "remove" ] || [ "$1" = "purge" ]; then
  QDBUS_BIN=""
  if command -v qdbus6 >/dev/null 2>&1; then
    QDBUS_BIN="$(command -v qdbus6)"
  elif command -v qdbus-qt6 >/dev/null 2>&1; then
    QDBUS_BIN="$(command -v qdbus-qt6)"
  fi
  if [ -n "$QDBUS_BIN" ]; then
    for bus in /run/user/*/bus; do
      [ -S "$bus" ] || continue
      uid="$(basename "$(dirname "$bus")")"
      user="$(awk -F: -v u="$uid" '$3 == u { print $1; exit }' /etc/passwd)"
      [ -n "$user" ] || continue
      if command -v runuser >/dev/null 2>&1; then
        runuser -u "$user" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=${bus}" \
          "$QDBUS_BIN" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect cube3dwindows >/dev/null 2>&1 || true
      else
        su -s /bin/sh "$user" -c "DBUS_SESSION_BUS_ADDRESS='unix:path=${bus}' '${QDBUS_BIN}' org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect cube3dwindows" >/dev/null 2>&1 || true
      fi
    done
  fi
fi
EOF
chmod 0755 "$STAGE_DIR/DEBIAN/prerm"

find "$STAGE_DIR" -type d -exec chmod 0755 {} +
rm -f "$OUT_DIR"/${PKG_NAME}_*.deb
dpkg-deb --root-owner-group --build "$STAGE_DIR" "$DEB_PATH"
rm -rf "$STAGE_DIR"

echo "[OK] Debian package created: $DEB_PATH"
ls -lh "$DEB_PATH"
dpkg-deb --info "$DEB_PATH"
dpkg-deb --contents "$DEB_PATH"
