#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin ]] || { echo 'Packaging requires macOS.' >&2; exit 1; }
bash Scripts/build.sh
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)
ARCH=$(uname -m)
OUT="dist/Wakelane-${VERSION}-${ARCH}-developer-preview.zip"
rm -f "$OUT" "$OUT.sha256"
ditto -c -k --sequesterRsrc --keepParent dist/Wakelane.app "$OUT"
(cd dist && shasum -a 256 "$(basename "$OUT")" > "$(basename "$OUT").sha256")
echo "Developer preview package: $OUT"
