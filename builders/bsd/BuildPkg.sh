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
# PlasmaCube 3D — FreeBSD .pkg Package Builder (POSIX sh)
# Usage: /bin/sh ./builders/bsd/BuildPkg.sh
# Outputs: build/bsd/kwin-effect-cube3dwindows-<ver>.pkg
#
# On FreeBSD: uses native `pkg create` (binding local pkg(8) metadata).
# On Linux:   packages an architecture-independent (FreeBSD:*:*) Zstandard
#             pkg(8) archive directly since the effect is 100% pure QML/XML.

set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
ROOT_DIR="$(CDPATH= cd -- "${SCRIPT_DIR}/../.." && pwd)"
cd "$ROOT_DIR"

/bin/sh "${ROOT_DIR}/builders/kde/BuildKPackage.sh"
/bin/sh "${SCRIPT_DIR}/BuildBsd.sh"

VERSION="$(awk -F= '/^Version=/{print $2; exit}' VERSION | tr -d '[:space:]')"
PKG_NAME="kwin-effect-cube3dwindows"
EFFECT_ID="cube3dwindows"
PREFIX="/usr/local"
OUT_DIR="${ROOT_DIR}/build/bsd"
KPKG_ARCHIVE="${ROOT_DIR}/build/kde/${EFFECT_ID}_${VERSION}.kpackage"
PKG_FILE="${OUT_DIR}/${PKG_NAME}-${VERSION}.pkg"
HOST_OS="$(uname -s)"
WORK_DIR=""

PYTHON_BIN="python3"
if ! command -v python3 >/dev/null 2>&1 && command -v python3.11 >/dev/null 2>&1; then
  PYTHON_BIN="python3.11"
fi

cleanup_pkg_workspace() {
  if [ -n "$WORK_DIR" ] && [ -d "$WORK_DIR" ]; then
    rm -rf "$WORK_DIR"
  fi
}
trap cleanup_pkg_workspace EXIT INT TERM

WORK_DIR="$(mktemp -d)"
STAGE_DIR="${WORK_DIR}/stage"
EFFECT_STAGE="${WORK_DIR}/effect"
META_DIR="${WORK_DIR}/meta"
PLIST_FILE="${WORK_DIR}/pkg-plist"

mkdir -p "$EFFECT_STAGE"
"$PYTHON_BIN" - "$KPKG_ARCHIVE" "$EFFECT_STAGE" <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "r") as zf:
    zf.extractall(sys.argv[2])
PY
# Native .pkg ships kwin_cube3dwindows_config.so -> use Src/effect/metadata.json (native KCM module)
install -m 0644 "${ROOT_DIR}/Src/effect/metadata.json" "${EFFECT_STAGE}/metadata.json"

mkdir -p \
  "${STAGE_DIR}${PREFIX}/lib/qt6/plugins/kwin/effects/configs" \
  "${STAGE_DIR}${PREFIX}/share/kwin-wayland/effects/${EFFECT_ID}/contents/config" \
  "${STAGE_DIR}${PREFIX}/share/kwin-wayland/effects/${EFFECT_ID}/contents/ui" \
  "${STAGE_DIR}${PREFIX}/share/kwin/effects" \
  "${STAGE_DIR}${PREFIX}/share/doc/${PKG_NAME}" \
  "${STAGE_DIR}${PREFIX}/share/licenses/${PKG_NAME}-${VERSION}" \
  "$META_DIR"

: > "$PLIST_FILE"

if [ -f "${OUT_DIR}/kwin_cube3dwindows_config.so" ]; then
  install -m 0755 "${OUT_DIR}/kwin_cube3dwindows_config.so" \
    "${STAGE_DIR}${PREFIX}/lib/qt6/plugins/kwin/effects/configs/kwin_cube3dwindows_config.so"
  printf '%s\n' "lib/qt6/plugins/kwin/effects/configs/kwin_cube3dwindows_config.so" >> "$PLIST_FILE"
fi

install -m 0644 "${EFFECT_STAGE}/metadata.json" \
  "${STAGE_DIR}${PREFIX}/share/kwin-wayland/effects/${EFFECT_ID}/metadata.json"
printf '%s\n' "share/kwin-wayland/effects/${EFFECT_ID}/metadata.json" >> "$PLIST_FILE"

install -m 0644 "${EFFECT_STAGE}/contents/config/main.xml" \
  "${STAGE_DIR}${PREFIX}/share/kwin-wayland/effects/${EFFECT_ID}/contents/config/main.xml"
printf '%s\n' "share/kwin-wayland/effects/${EFFECT_ID}/contents/config/main.xml" >> "$PLIST_FILE"

for f in "${EFFECT_STAGE}"/contents/ui/*; do
  [ -f "$f" ] || continue
  bn="$(basename "$f")"
  install -m 0644 "$f" \
    "${STAGE_DIR}${PREFIX}/share/kwin-wayland/effects/${EFFECT_ID}/contents/ui/${bn}"
  printf '%s\n' "share/kwin-wayland/effects/${EFFECT_ID}/contents/ui/${bn}" >> "$PLIST_FILE"
done

if [ -d "${EFFECT_STAGE}/contents/locale" ]; then
  for lang_dir in "${EFFECT_STAGE}"/contents/locale/*; do
    [ -d "$lang_dir" ] || continue
    lang="$(basename "$lang_dir")"
    mo_src="${lang_dir}/LC_MESSAGES/kwin_effect_cube3dwindows.mo"
    [ -f "$mo_src" ] || continue
    mkdir -p "${STAGE_DIR}${PREFIX}/share/kwin-wayland/effects/${EFFECT_ID}/contents/locale/${lang}/LC_MESSAGES"
    install -m 0644 "$mo_src" \
      "${STAGE_DIR}${PREFIX}/share/kwin-wayland/effects/${EFFECT_ID}/contents/locale/${lang}/LC_MESSAGES/kwin_effect_cube3dwindows.mo"
    printf '%s\n' "share/kwin-wayland/effects/${EFFECT_ID}/contents/locale/${lang}/LC_MESSAGES/kwin_effect_cube3dwindows.mo" >> "$PLIST_FILE"
  done
fi

# Compatibility symlink so both kwin_wayland (6.7+) and kwin_x11 / legacy 6.x find the effect
ln -s "../../kwin-wayland/effects/${EFFECT_ID}" \
  "${STAGE_DIR}${PREFIX}/share/kwin/effects/${EFFECT_ID}"
printf '%s\n' "share/kwin/effects/${EFFECT_ID}" >> "$PLIST_FILE"

install -m 0644 "${ROOT_DIR}/README.md" "${STAGE_DIR}${PREFIX}/share/doc/${PKG_NAME}/README.md"
install -m 0644 "${ROOT_DIR}/VERSION"   "${STAGE_DIR}${PREFIX}/share/doc/${PKG_NAME}/VERSION"
install -m 0644 "${ROOT_DIR}/COPYING"   "${STAGE_DIR}${PREFIX}/share/licenses/${PKG_NAME}-${VERSION}/GPLv3"
printf '%s\n' "share/doc/${PKG_NAME}/README.md" >> "$PLIST_FILE"
printf '%s\n' "share/doc/${PKG_NAME}/VERSION" >> "$PLIST_FILE"
printf '%s\n' "share/licenses/${PKG_NAME}-${VERSION}/GPLv3" >> "$PLIST_FILE"

FLATSIZE="$(du -sk "$STAGE_DIR" | awk '{print $1 * 1024}')"
rm -f "${OUT_DIR}/${PKG_NAME}"-*.pkg

if [ "$HOST_OS" = "FreeBSD" ] && command -v pkg >/dev/null 2>&1; then
  if [ ! -f "${OUT_DIR}/kwin_cube3dwindows_config.so" ]; then
    echo "[FAIL] Missing native kwin_cube3dwindows_config.so!" >&2
    exit 1
  fi
  DEPS_BLOCK=""
  for dep in plasma6-kwin qt6-quick3d kf6-kcmutils kf6-kconfig kf6-kcoreaddons kf6-ki18n qt6-tools; do
    dep_info="$(pkg query '%n %o %v' "$dep" 2>/dev/null || true)"
    if [ -n "$dep_info" ]; then
      d_name="$(printf '%s' "$dep_info" | awk '{print $1}')"
      d_orig="$(printf '%s' "$dep_info" | awk '{print $2}')"
      d_ver="$(printf '%s' "$dep_info" | awk '{print $3}')"
      DEPS_BLOCK="${DEPS_BLOCK}  \"${d_name}\": { origin: \"${d_orig}\", version: \"${d_ver}\" }
"
    fi
  done

  cat <<EOF > "${META_DIR}/+MANIFEST"
name: "${PKG_NAME}"
version: "${VERSION}"
origin: "x11-wm/${PKG_NAME}"
comment: "KDE Plasma 6 Desktop Cube effect with 3D floating windows"
desc: <<EOD
QML and QtQuick3D KWin desktop effect derived from KDE Plasma 6's official
Desktop Cube with a native Qt6/KF6 Settings KCM plugin. Renders thick 3D
desktop and floating window slabs elevated along +Z by stacking order,
projected base-plane shadows, configurable face opacity, smooth enter/exit
animations, and an infinite 360-degree sky-sphere bitmap backdrop.
EOD
maintainer: "Sergio Melas <sergiomelas@gmail.com>"
www: "https://github.com/sergiomelas/PlasmaCube3D"
prefix: "${PREFIX}"
licenselogic: "single"
licenses: [ "GPLv2+", "GPLv3+" ]
flatsize: ${FLATSIZE}
deps: {
${DEPS_BLOCK}}
scripts: {
  post-install: <<EOD
#!/bin/sh
QDBUS_BIN=""
if command -v qdbus6 >/dev/null 2>&1; then
  QDBUS_BIN="\$(command -v qdbus6)"
elif [ -x /usr/local/bin/qdbus6 ]; then
  QDBUS_BIN="/usr/local/bin/qdbus6"
fi
if [ -n "\$QDBUS_BIN" ] && [ -n "\${SUDO_USER:-}" ] && [ "\${SUDO_USER}" != "root" ]; then
  uid="\$(id -u "\${SUDO_USER}" 2>/dev/null || true)"
  DBUS_ADDR=""
  kpid="\$(pgrep -u "\${SUDO_USER}" -n kwin_wayland 2>/dev/null || true)"
  if [ -n "\$kpid" ] && command -v procstat >/dev/null 2>&1; then
    DBUS_ADDR="\$(procstat -e "\$kpid" 2>/dev/null | tr ' ' '\n' | awk -F= '/^DBUS_SESSION_BUS_ADDRESS=/{sub(/^DBUS_SESSION_BUS_ADDRESS=/, ""); print; exit}')"
  fi
  if [ -z "\$DBUS_ADDR" ]; then
    for sock in "/var/run/xdg/\${uid}/bus" "/tmp/runtime-\${uid}/bus"; do
      if [ -S "\$sock" ]; then
        DBUS_ADDR="unix:path=\${sock}"
        break
      fi
    done
  fi
  if [ -n "\$DBUS_ADDR" ]; then
    su -m "\${SUDO_USER}" -c "DBUS_SESSION_BUS_ADDRESS='\${DBUS_ADDR}' '\${QDBUS_BIN}' org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect ${EFFECT_ID}" >/dev/null 2>&1 || true
    su -m "\${SUDO_USER}" -c "DBUS_SESSION_BUS_ADDRESS='\${DBUS_ADDR}' '\${QDBUS_BIN}' org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect ${EFFECT_ID}" >/dev/null 2>&1 || true
  fi
fi
echo "Installed KWin effect '${EFFECT_ID}' to /usr/local/share/kwin-wayland/effects/${EFFECT_ID}/ (reloaded in active KWin session if present)."
EOD
  pre-deinstall: <<EOD
#!/bin/sh
QDBUS_BIN=""
if command -v qdbus6 >/dev/null 2>&1; then
  QDBUS_BIN="\$(command -v qdbus6)"
elif [ -x /usr/local/bin/qdbus6 ]; then
  QDBUS_BIN="/usr/local/bin/qdbus6"
fi
if [ -n "\$QDBUS_BIN" ] && [ -n "\${SUDO_USER:-}" ] && [ "\${SUDO_USER}" != "root" ]; then
  uid="\$(id -u "\${SUDO_USER}" 2>/dev/null || true)"
  DBUS_ADDR=""
  kpid="\$(pgrep -u "\${SUDO_USER}" -n kwin_wayland 2>/dev/null || true)"
  if [ -n "\$kpid" ] && command -v procstat >/dev/null 2>&1; then
    DBUS_ADDR="\$(procstat -e "\$kpid" 2>/dev/null | tr ' ' '\n' | awk -F= '/^DBUS_SESSION_BUS_ADDRESS=/{sub(/^DBUS_SESSION_BUS_ADDRESS=/, ""); print; exit}')"
  fi
  if [ -z "\$DBUS_ADDR" ]; then
    for sock in "/var/run/xdg/\${uid}/bus" "/tmp/runtime-\${uid}/bus"; do
      if [ -S "\$sock" ]; then
        DBUS_ADDR="unix:path=\${sock}"
        break
      fi
    done
  fi
  if [ -n "\$DBUS_ADDR" ]; then
    su -m "\${SUDO_USER}" -c "DBUS_SESSION_BUS_ADDRESS='\${DBUS_ADDR}' '\${QDBUS_BIN}' org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect ${EFFECT_ID}" >/dev/null 2>&1 || true
  fi
fi
EOD
}
EOF

  echo "[BSD] Building native FreeBSD .pkg via pkg create..."
  pkg create -r "$STAGE_DIR" -m "$META_DIR" -p "$PLIST_FILE" -o "$OUT_DIR"
  pkg info -F "$PKG_FILE"
else
  echo "[BSD] Building arch-independent FreeBSD .pkg (FreeBSD:*:*, Zstandard) on ${HOST_OS}..."
  if ! command -v zstd >/dev/null 2>&1; then
    echo "[FAIL] 'zstd' is required to assemble FreeBSD .pkg archives on ${HOST_OS}." >&2
    exit 1
  fi

  python3 - "$STAGE_DIR" "$META_DIR" "$PKG_NAME" "$VERSION" "$PREFIX" "$EFFECT_ID" <<'PY'
import hashlib, json, os, sys

stage_dir, meta_dir, pkg_name, version, prefix, effect_id = sys.argv[1:7]

files_map = {}
flatsize = 0
for root, _, filenames in os.walk(stage_dir):
    for fn in sorted(filenames):
        full = os.path.join(root, fn)
        rel_abs = "/" + os.path.relpath(full, stage_dir).replace(os.sep, "/")
        with open(full, "rb") as f:
            data = f.read()
        flatsize += len(data)
        digest = hashlib.sha256(data).hexdigest()
        files_map[rel_abs] = f"1${digest}"

base_manifest = {
    "name": pkg_name,
    "origin": f"x11-wm/{pkg_name}",
    "version": version,
    "comment": "KDE Plasma 6 Desktop Cube effect with 3D floating windows",
    "maintainer": "Sergio Melas <sergiomelas@gmail.com>",
    "www": "https://github.com/sergiomelas/PlasmaCube3D",
    "abi": "FreeBSD:*:*",
    "arch": "freebsd:*:*",
    "prefix": prefix,
    "flatsize": flatsize,
    "licenselogic": "single",
    "licenses": ["GPLv3+"],
    "desc": (
        "Pure QML and QtQuick3D KWin desktop effect derived from KDE Plasma 6's\n"
        "official Desktop Cube. Renders each virtual desktop face at z=0 with\n"
        "live floating 3D window and dock planes elevated along +Z by stacking\n"
        "order, projected base-plane shadows, configurable face opacity, smooth\n"
        "enter/exit elevation animations, an infinite sky-sphere bitmap backdrop,\n"
        "and native System Settings configuration."
    ),
}

full_manifest = dict(base_manifest)
full_manifest["files"] = files_map
full_manifest["scripts"] = {
    "post-install": (
        "#!/bin/sh\n"
        "QDBUS_BIN=\"\"\n"
        "if command -v qdbus6 >/dev/null 2>&1; then QDBUS_BIN=\"$(command -v qdbus6)\"; "
        "elif [ -x /usr/local/bin/qdbus6 ]; then QDBUS_BIN=\"/usr/local/bin/qdbus6\"; fi\n"
        "if [ -n \"$QDBUS_BIN\" ] && [ -n \"${SUDO_USER:-}\" ] && [ \"${SUDO_USER}\" != \"root\" ]; then\n"
        "  uid=\"$(id -u \"${SUDO_USER}\" 2>/dev/null || true)\"\n"
        "  for sock in \"/var/run/xdg/${uid}/bus\" \"/tmp/runtime-${uid}/bus\"; do\n"
        "    if [ -S \"$sock\" ]; then\n"
        f"      su -m \"${{SUDO_USER}}\" -c \"DBUS_SESSION_BUS_ADDRESS='unix:path=${{sock}}' '${{QDBUS_BIN}}' org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect {effect_id}\" >/dev/null 2>&1 || true\n"
        f"      su -m \"${{SUDO_USER}}\" -c \"DBUS_SESSION_BUS_ADDRESS='unix:path=${{sock}}' '${{QDBUS_BIN}}' org.kde.KWin /Effects org.kde.kwin.Effects.loadEffect {effect_id}\" >/dev/null 2>&1 || true\n"
        "      break\n"
        "    fi\n"
        "  done\n"
        "fi\n"
        f"echo \"Installed KWin effect '{effect_id}' to /usr/local/share/kwin/effects/{effect_id}/ (reloaded in active KWin session if present).\"\n"
    ),
    "pre-deinstall": (
        "#!/bin/sh\n"
        "QDBUS_BIN=\"\"\n"
        "if command -v qdbus6 >/dev/null 2>&1; then QDBUS_BIN=\"$(command -v qdbus6)\"; "
        "elif [ -x /usr/local/bin/qdbus6 ]; then QDBUS_BIN=\"/usr/local/bin/qdbus6\"; fi\n"
        "if [ -n \"$QDBUS_BIN\" ] && [ -n \"${SUDO_USER:-}\" ] && [ \"${SUDO_USER}\" != \"root\" ]; then\n"
        "  uid=\"$(id -u \"${SUDO_USER}\" 2>/dev/null || true)\"\n"
        "  for sock in \"/var/run/xdg/${uid}/bus\" \"/tmp/runtime-${uid}/bus\"; do\n"
        "    if [ -S \"$sock\" ]; then\n"
        f"      su -m \"${{SUDO_USER}}\" -c \"DBUS_SESSION_BUS_ADDRESS='unix:path=${{sock}}' '${{QDBUS_BIN}}' org.kde.KWin /Effects org.kde.kwin.Effects.unloadEffect {effect_id}\" >/dev/null 2>&1 || true\n"
        "      break\n"
        "    fi\n"
        "  done\n"
        "fi\n"
    ),
}

with open(os.path.join(meta_dir, "+COMPACT_MANIFEST"), "w", encoding="utf-8") as f:
    json.dump(base_manifest, f, separators=(",", ":"))
    f.write("\n")

with open(os.path.join(meta_dir, "+MANIFEST"), "w", encoding="utf-8") as f:
    json.dump(full_manifest, f, separators=(",", ":"))
    f.write("\n")
PY

  # Assemble standard FreeBSD pkg(8) tar (+COMPACT_MANIFEST, +MANIFEST, then /usr/local/... payload files)
  TAR_LIST="${WORK_DIR}/payload.list"
  (cd "$STAGE_DIR" && find usr -type f | sort) > "$TAR_LIST"
  (
    tar --format=ustar --owner=root --group=wheel -cf - \
      -C "$META_DIR" +COMPACT_MANIFEST +MANIFEST \
      --transform='s|^usr/|/usr/|' -C "$STAGE_DIR" --files-from="$TAR_LIST"
  ) | zstd -q -19 -o "$PKG_FILE"
fi

echo "[OK] FreeBSD package created: $PKG_FILE"
ls -lh "$PKG_FILE"
tar -tf "$PKG_FILE"
