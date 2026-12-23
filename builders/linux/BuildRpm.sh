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
# PlasmaCube 3D — RPM Package Builder (Fedora / openSUSE / RHEL)
# Usage: ./builders/linux/BuildRpm.sh
# Outputs: build/linux/kwin-effect-cube3dwindows-<ver>-1.<arch>.rpm

set -euo pipefail

if ! command -v rpmbuild >/dev/null 2>&1; then
  echo "[FAIL] 'rpmbuild' is not installed." >&2
  echo "  - openSUSE: sudo zypper install rpm-build" >&2
  echo "  - Fedora:   sudo dnf install rpm-build" >&2
  echo "  - Debian:   sudo apt install rpm" >&2
  exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

/bin/sh "$ROOT_DIR/builders/kde/BuildKPackage.sh"
"$ROOT_DIR/builders/linux/BuildBin.sh"

VERSION="$(awk -F= '/^Version=/{print $2; exit}' VERSION | tr -d '[:space:]')"
PKG_NAME="kwin-effect-cube3dwindows"
PKG_REL="1"
EFFECT_ID="cube3dwindows"
ARCH="$(uname -m)"
OUT_DIR="$ROOT_DIR/build/linux"
KPKG_ARCHIVE="$ROOT_DIR/build/kde/${EFFECT_ID}_${VERSION}.kpackage"
# rpmbuild cannot handle spaces in _topdir paths; stage inside a space-free temp dir
RPM_TOPDIR="$(mktemp -d)"
RPM_PATH="$OUT_DIR/${PKG_NAME}-${VERSION}-${PKG_REL}.${ARCH}.rpm"

cleanup_rpm() {
  rm -rf "$RPM_TOPDIR"
}
trap cleanup_rpm EXIT INT TERM

rm -rf "$RPM_TOPDIR"
mkdir -p "$RPM_TOPDIR"/{BUILD,RPMS,SOURCES,SPECS,SRPMS,tmp} "$RPM_TOPDIR/SOURCES/${EFFECT_ID}"

python3 - "$KPKG_ARCHIVE" "$RPM_TOPDIR/SOURCES/${EFFECT_ID}" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "r") as zf:
    zf.extractall(sys.argv[2])
PY
# Native .rpm ships kwin_cube3dwindows_config.so -> use Src/effect/metadata.json (native KCM module)
install -m 0644 "$ROOT_DIR/Src/effect/metadata.json" "$RPM_TOPDIR/SOURCES/${EFFECT_ID}/metadata.json"
install -m 0755 "$OUT_DIR/kwin_cube3dwindows_config.so" "$RPM_TOPDIR/SOURCES/kwin_cube3dwindows_config.so"
install -m 0644 "$ROOT_DIR/README.md" "$RPM_TOPDIR/SOURCES/README.md"
install -m 0644 "$ROOT_DIR/VERSION"   "$RPM_TOPDIR/SOURCES/VERSION"
install -m 0644 "$ROOT_DIR/COPYING"   "$RPM_TOPDIR/SOURCES/COPYING"

cat > "$RPM_TOPDIR/SPECS/${PKG_NAME}.spec" <<EOF
%define debug_package %{nil}

Name:           ${PKG_NAME}
Version:        ${VERSION}
Release:        ${PKG_REL}
Summary:        KDE Plasma 6 Desktop Cube effect with 3D floating windows
License:        GPL-2.0-only OR GPL-3.0-only
Requires:       kwin >= 6.0

%description
QML and QtQuick3D KWin desktop effect derived from KDE Plasma 6's official
Desktop Cube with a native Qt6/KF6 Settings KCM plugin. Renders thick 3D
desktop and floating window slabs elevated along +Z by stacking order,
projected base-plane shadows, configurable face opacity, smooth enter/exit
animations, and an infinite 360-degree sky-sphere bitmap backdrop.

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}%{_libdir}/qt6/plugins/kwin/effects/configs
mkdir -p %{buildroot}%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/config
mkdir -p %{buildroot}%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/ui
mkdir -p %{buildroot}%{_datadir}/doc/${PKG_NAME}

install -m 0755 %{_sourcedir}/kwin_cube3dwindows_config.so \
  %{buildroot}%{_libdir}/qt6/plugins/kwin/effects/configs/kwin_cube3dwindows_config.so

install -m 0644 %{_sourcedir}/${EFFECT_ID}/metadata.json \
  %{buildroot}%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/metadata.json
install -m 0644 %{_sourcedir}/${EFFECT_ID}/contents/config/main.xml \
  %{buildroot}%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/config/main.xml
for f in %{_sourcedir}/${EFFECT_ID}/contents/ui/*; do
  [ -f "\$f" ] || continue
  install -m 0644 "\$f" \
    %{buildroot}%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/ui/"\$(basename "\$f")"
done
if [ -d "%{_sourcedir}/${EFFECT_ID}/contents/locale" ]; then
  cp -a "%{_sourcedir}/${EFFECT_ID}/contents/locale" \
    %{buildroot}%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/locale
fi

install -m 0644 %{_sourcedir}/README.md %{buildroot}%{_datadir}/doc/${PKG_NAME}/README.md
install -m 0644 %{_sourcedir}/VERSION   %{buildroot}%{_datadir}/doc/${PKG_NAME}/VERSION
install -m 0644 %{_sourcedir}/COPYING   %{buildroot}%{_datadir}/doc/${PKG_NAME}/COPYING

%post
QDBUS_BIN=""
if command -v qdbus6 >/dev/null 2>&1; then
  QDBUS_BIN="\$(command -v qdbus6)"
elif command -v qdbus-qt6 >/dev/null 2>&1; then
  QDBUS_BIN="\$(command -v qdbus-qt6)"
fi
if [ -n "\$QDBUS_BIN" ]; then
  for bus in /run/user/*/bus; do
    [ -S "\$bus" ] || continue
    uid="\$(basename "\$(dirname "\$bus")")"
    user="\$(awk -F: -v u="\$uid" '\$3 == u { print \$1; exit }' /etc/passwd)"
    [ -n "\$user" ] || continue
    if command -v runuser >/dev/null 2>&1; then
      runuser -u "\$user" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=\${bus}" \
        "\$QDBUS_BIN" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect ${EFFECT_ID} >/dev/null 2>&1 || true
      runuser -u "\$user" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=\${bus}" \
        "\$QDBUS_BIN" org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect ${EFFECT_ID} >/dev/null 2>&1 || true
    else
      su -s /bin/sh "\$user" -c "DBUS_SESSION_BUS_ADDRESS='unix:path=\${bus}' '\${QDBUS_BIN}' org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect ${EFFECT_ID}" >/dev/null 2>&1 || true
      su -s /bin/sh "\$user" -c "DBUS_SESSION_BUS_ADDRESS='unix:path=\${bus}' '\${QDBUS_BIN}' org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect ${EFFECT_ID}" >/dev/null 2>&1 || true
    fi
  done
fi
echo "Installed KWin effect '${EFFECT_ID}' to %{_datadir}/kwin-wayland/effects/${EFFECT_ID}/ (reloaded in active KWin sessions)."

%preun
if [ "\$1" -eq 0 ]; then
  QDBUS_BIN=""
  if command -v qdbus6 >/dev/null 2>&1; then
    QDBUS_BIN="\$(command -v qdbus6)"
  elif command -v qdbus-qt6 >/dev/null 2>&1; then
    QDBUS_BIN="\$(command -v qdbus-qt6)"
  fi
  if [ -n "\$QDBUS_BIN" ]; then
    for bus in /run/user/*/bus; do
      [ -S "\$bus" ] || continue
      uid="\$(basename "\$(dirname "\$bus")")"
      user="\$(awk -F: -v u="\$uid" '\$3 == u { print \$1; exit }' /etc/passwd)"
      [ -n "\$user" ] || continue
      if command -v runuser >/dev/null 2>&1; then
        runuser -u "\$user" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=\${bus}" \
          "\$QDBUS_BIN" org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect ${EFFECT_ID} >/dev/null 2>&1 || true
      else
        su -s /bin/sh "\$user" -c "DBUS_SESSION_BUS_ADDRESS='unix:path=\${bus}' '\${QDBUS_BIN}' org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect ${EFFECT_ID}" >/dev/null 2>&1 || true
      fi
    done
  fi
fi

%files
%{_libdir}/qt6/plugins/kwin/effects/configs/kwin_cube3dwindows_config.so
%dir %{_datadir}/kwin-wayland/effects/${EFFECT_ID}
%dir %{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents
%dir %{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/config
%dir %{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/ui
%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/metadata.json
%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/config/main.xml
%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/ui/*
%{_datadir}/kwin-wayland/effects/${EFFECT_ID}/contents/locale
%dir %{_datadir}/doc/${PKG_NAME}
%{_datadir}/doc/${PKG_NAME}/README.md
%{_datadir}/doc/${PKG_NAME}/VERSION
%{_datadir}/doc/${PKG_NAME}/COPYING

%changelog
* Fri Dec 11 2026 Sergio Melas <sergiomelas@gmail.com> - ${VERSION}-${PKG_REL}
- Automated RPM packaging for Fedora, openSUSE, and RHEL-family distributions
EOF

echo "[RPM] Building ${ARCH} RPM package..."
rpmbuild \
  --define "_topdir ${RPM_TOPDIR}" \
  --define "_dbpath ${RPM_TOPDIR}/rpmdb" \
  --define "_tmppath ${RPM_TOPDIR}/tmp" \
  -bb "${RPM_TOPDIR}/SPECS/${PKG_NAME}.spec" >/dev/null

GENERATED_RPM="$(find "${RPM_TOPDIR}/RPMS" -name "*.rpm" | head -n 1)"
if [ -z "$GENERATED_RPM" ] || [ ! -f "$GENERATED_RPM" ]; then
  echo "[FAIL] RPM build produced no package!" >&2
  exit 1
fi

rm -f "$OUT_DIR"/${PKG_NAME}-*.rpm
cp -f "$GENERATED_RPM" "$RPM_PATH"

echo "[OK] RPM package created: $RPM_PATH"
ls -lh "$RPM_PATH"
rpm -qip "$RPM_PATH"
rpm -qlp "$RPM_PATH"
