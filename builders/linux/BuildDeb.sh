#!/usr/bin/env bash
#
# Desktop Cube (3D Windows) — Debian/Ubuntu .deb Package Builder
# Copyright (C) 2026 Sergio Melas <sergiomelas@gmail.com>
#
# Usage: ./builders/linux/BuildDeb.sh
# Outputs: build/linux/kwin-effect-cube3dwindows_<ver>_all.deb

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

"$ROOT_DIR/builders/linux/BuildBin.sh"

VERSION="$(awk -F= '/^Version=/{print $2; exit}' VERSION | tr -d '[:space:]')"
PKG_NAME="kwin-effect-cube3dwindows"
EFFECT_ID="cube3dwindows"
ARCH="all"
OUT_DIR="$ROOT_DIR/build/linux"
STAGE_DIR="$ROOT_DIR/build/.staging_deb"
DEB_PATH="$OUT_DIR/${PKG_NAME}_${VERSION}_${ARCH}.deb"

rm -rf "$STAGE_DIR"
mkdir -p \
  "$STAGE_DIR/DEBIAN" \
  "$STAGE_DIR/usr/share/kwin-wayland/effects/${EFFECT_ID}/contents/config" \
  "$STAGE_DIR/usr/share/kwin-wayland/effects/${EFFECT_ID}/contents/ui" \
  "$STAGE_DIR/usr/share/doc/${PKG_NAME}"

install -m 0644 "$OUT_DIR/${EFFECT_ID}/metadata.json" \
  "$STAGE_DIR/usr/share/kwin-wayland/effects/${EFFECT_ID}/metadata.json"
install -m 0644 "$OUT_DIR/${EFFECT_ID}/contents/config/main.xml" \
  "$STAGE_DIR/usr/share/kwin-wayland/effects/${EFFECT_ID}/contents/config/main.xml"
for f in "$OUT_DIR/${EFFECT_ID}"/contents/ui/*; do
  [ -f "$f" ] || continue
  install -m 0644 "$f" \
    "$STAGE_DIR/usr/share/kwin-wayland/effects/${EFFECT_ID}/contents/ui/$(basename "$f")"
done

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
Depends: kwin-common, qml6-module-qtquick3d
Recommends: kwin-wayland | kwin-x11
Maintainer: Sergio Melas <sergiomelas@gmail.com>
Description: KDE Plasma 6 Desktop Cube effect with 3D floating windows
 Pure QML and QtQuick3D KWin desktop effect derived from KDE Plasma 6's
 official Desktop Cube. Renders each virtual desktop face at z=0 with
 live floating 3D window and dock planes elevated along +Z by stacking
 order, projected base-plane shadows, configurable face opacity, smooth
 enter/exit elevation animations, and native System Settings configuration.
EOF

cat > "$STAGE_DIR/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "configure" ]; then
  echo "Installed KWin effect 'cube3dwindows' to /usr/share/kwin-wayland/effects/cube3dwindows/."
  echo "Enable 'Desktop Cube (3D Windows)' in System Settings -> Window Management -> Desktop Effects,"
  echo "or reload live in your user session with:"
  echo "  qdbus6 org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect cube3dwindows"
fi
EOF
chmod 0755 "$STAGE_DIR/DEBIAN/postinst"

find "$STAGE_DIR" -type d -exec chmod 0755 {} +
rm -f "$OUT_DIR"/${PKG_NAME}_*_"${ARCH}".deb
dpkg-deb --root-owner-group --build "$STAGE_DIR" "$DEB_PATH"
rm -rf "$STAGE_DIR"

echo "[OK] Debian package created: $DEB_PATH"
ls -lh "$DEB_PATH"
dpkg-deb --info "$DEB_PATH"
dpkg-deb --contents "$DEB_PATH"
