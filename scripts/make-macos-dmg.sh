#!/usr/bin/env bash
# DMG macOS avec la fenetre d'installation SFAIT (fond et raccourci Applications).
# Usage : make-macos-dmg.sh <client|technician> <chemin de l'app> <DMG a creer>
# Fond et mise en page : res/macos-installer (voir generate.py pour les modifier).

set -euo pipefail

EDITION="$1"
APP="$2"
DMG="$3"
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
RES="${PROJECT_DIR}/res/macos-installer"
APP_NAME="$(basename "${APP}")"
VOLUME="${APP_NAME%.app}"

# A cote du DMG, pour ne rien ecrire sur le disque interne.
TMP="$(mktemp -d "$(dirname "${DMG}")/.dmg.XXXXXX")"
MNT=""
cleanup() {
  if [ -n "${MNT}" ]; then hdiutil detach "${MNT}" -force >/dev/null 2>&1 || true; fi
  rm -rf "${TMP}"
}
trap cleanup EXIT

STAGE="${TMP}/stage"
mkdir -p "${STAGE}/.background"
ditto "${APP}" "${STAGE}/${APP_NAME}"
ln -s /Applications "${STAGE}/Applications"
cp "${RES}/background.tiff" "${STAGE}/.background/background.tiff"
cp "${RES}/${EDITION}.DS_Store" "${STAGE}/.DS_Store"

# HFS+ : le format le plus fiable pour l'image de fond, d'une version de macOS a l'autre.
rm -f "${DMG}"
hdiutil create -volname "${VOLUME}" -srcfolder "${STAGE}" -fs HFS+ -format UDZO -ov "${DMG}"

# Controle du DMG fini : contenu present et signature de l'app intacte.
MNT="$(hdiutil attach -readonly -nobrowse -noautoopen "${DMG}" | sed -n 's#.*\(/Volumes/.*\)$#\1#p' | head -1)"
[ -n "${MNT}" ] || { echo "Le DMG ne s'ouvre pas : ${DMG}" >&2; exit 1; }
for f in .DS_Store .background/background.tiff Applications; do
  [ -e "${MNT}/${f}" ] || { echo "Absent du DMG : ${f}" >&2; exit 1; }
done
codesign --verify --deep --strict "${MNT}/${APP_NAME}"
hdiutil detach "${MNT}" >/dev/null
MNT=""
echo "DMG verifie : ${DMG}"
