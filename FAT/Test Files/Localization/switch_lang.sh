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
# ==============================================================================
# PlasmaCube 3D FAT — Localization Tester (Linux & FreeBSD KDE Plasma 6)
# ==============================================================================
# Launches KDE Plasma 6 Desktop Effects Settings (or the PlasmaCube 3D KCM
# directly via kcmshell6) with the requested locale without modifying your
# desktop session language.
#
# Usage:
#   ./switch_lang.sh <locale>
#   Examples: ./switch_lang.sh it | ./switch_lang.sh zh_CN | ./switch_lang.sh en
#

set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
REPO_ROOT="$(CDPATH= cd -- "${SCRIPT_DIR}/../../.." 2>/dev/null && pwd || echo "${SCRIPT_DIR}")"

AVAILABLE_LANGS=""
for po in "${REPO_ROOT}"/po/*.po; do
  [ -f "$po" ] || continue
  code="$(basename "$po" .po)"
  AVAILABLE_LANGS="${AVAILABLE_LANGS:+${AVAILABLE_LANGS} }${code}"
done
if [ -z "$AVAILABLE_LANGS" ]; then
  AVAILABLE_LANGS="ca de es fr it ru uk zh_CN"
fi
AVAILABLE_LANGS="${AVAILABLE_LANGS} en"

LANG_INPUT="${1:-}"
if [ -z "$LANG_INPUT" ]; then
  echo "Usage: $0 <locale>"
  echo "Available locales: ${AVAILABLE_LANGS}"
  exit 1
fi

CLEAN_INPUT="${LANG_INPUT%%.*}"
CLEAN_INPUT="${CLEAN_INPUT%%@*}"
BASE_INPUT="${CLEAN_INPUT%%_*}"

LANG_CODE=""
if [ "$BASE_INPUT" = "en" ] || [ "$CLEAN_INPUT" = "C" ] || [ "$CLEAN_INPUT" = "POSIX" ]; then
  LANG_CODE="en"
else
  for avail in $AVAILABLE_LANGS; do
    case "$avail" in
      "$CLEAN_INPUT"|"$BASE_INPUT"|"${BASE_INPUT}_"*)
        LANG_CODE="$avail"
        break
        ;;
    esac
  done
fi

if [ -z "$LANG_CODE" ]; then
  echo "[WARN] Locale '${LANG_INPUT}' not in embedded catalogs (${AVAILABLE_LANGS}) -> English fallback."
  LANG_CODE="$CLEAN_INPUT"
fi

case "$LANG_CODE" in
  en) FULL_LOCALE="en_US.UTF-8" ;;
  uk) FULL_LOCALE="uk_UA.UTF-8" ;;
  ca) FULL_LOCALE="ca_ES.UTF-8" ;;
  *_*) FULL_LOCALE="${LANG_CODE}.UTF-8" ;;
  *)
    UP="$(printf '%s' "$LANG_CODE" | tr '[:lower:]' '[:upper:]')"
    FULL_LOCALE="${LANG_CODE}_${UP}.UTF-8"
    ;;
esac

LAUNCHER=""
if command -v kcmshell6 >/dev/null 2>&1; then
  LAUNCHER="kcmshell6"
elif command -v systemsettings >/dev/null 2>&1; then
  LAUNCHER="systemsettings"
else
  echo "[FAIL] Neither kcmshell6 nor systemsettings found in PATH!" >&2
  exit 1
fi

echo "================================================================"
echo " PlasmaCube 3D — Localization Test (KDE Plasma 6 / KWin 6)"
echo " Locale   : ${LANG_CODE} (${FULL_LOCALE})"
echo " Launcher : ${LAUNCHER}"
echo "================================================================"

if [ "$LAUNCHER" = "kcmshell6" ]; then
  env LANGUAGE="${LANG_CODE}" LC_ALL="${FULL_LOCALE}" LC_MESSAGES="${FULL_LOCALE}" LANG="${FULL_LOCALE}" \
    kcmshell6 kcm_kwin_effects >/dev/null 2>&1 &
else
  env LANGUAGE="${LANG_CODE}" LC_ALL="${FULL_LOCALE}" LC_MESSAGES="${FULL_LOCALE}" LANG="${FULL_LOCALE}" \
    systemsettings kcm_kwin_effects >/dev/null 2>&1 &
fi

echo "[OK] Launched PlasmaCube 3D Settings in locale '${LANG_CODE}'."
