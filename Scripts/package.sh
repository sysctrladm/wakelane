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
if [[ "${SIGN_IDENTITY:--}" != '-' ]]; then
  if [[ "${SIGN_KIND:-developer-id}" == self-signed ]]; then
    codesign --force --timestamp=none --sign "$SIGN_IDENTITY" "$OUT"
  else
    codesign --force --timestamp --sign "$SIGN_IDENTITY" "$OUT"
  fi
fi
hdiutil verify "$OUT"
shasum -a 256 "$OUT"
