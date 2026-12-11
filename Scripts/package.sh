#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin ]] || { echo 'Packaging requires macOS.' >&2; exit 1; }
bash Scripts/build.sh
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)
OUT="dist/Wakelane-${VERSION}-$(uname -m).dmg"
rm -f "$OUT"
python3 -m venv "$RUNNER_TEMP/wakelane-dmg-venv"
"$RUNNER_TEMP/wakelane-dmg-venv/bin/python" -m pip install 'dmgbuild==1.6.7'
"$RUNNER_TEMP/wakelane-dmg-venv/bin/dmgbuild" -s Scripts/dmg-settings.py -D app=dist/Wakelane.app Wakelane "$OUT"
# Only Developer ID releases sign the outer container. The preview app and
# helper inside remain certificate-signed and verified by build.sh.
if [[ "${SIGN_IDENTITY:--}" != '-' && "${SIGN_KIND:-developer-id}" == developer-id ]]; then
  codesign --force --timestamp --sign "$SIGN_IDENTITY" "$OUT"
else
  echo 'Unsigned preview DMG container; enclosed application signature unchanged. Not Apple-notarized.'
fi
hdiutil verify "$OUT"
shasum -a 256 "$OUT"
