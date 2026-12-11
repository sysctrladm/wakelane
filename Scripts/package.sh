#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin ]] || { echo 'Packaging requires macOS.' >&2; exit 1; }
bash Scripts/verify-toolchain.sh
bash Scripts/build.sh
VERSION=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)
OUT="dist/Wakelane-${VERSION}-$(uname -m).dmg"
rm -f "$OUT"
venv=$(mktemp -d "${RUNNER_TEMP:-/tmp}/wakelane-dmg-venv.XXXXXX")
trap 'rm -rf "$venv"' EXIT
python3 -m venv "$venv"
"$venv/bin/python" -m pip --isolated --disable-pip-version-check install \
  --index-url https://pypi.org/simple --require-hashes --only-binary=:all: \
  -r Scripts/requirements-pip.txt
"$venv/bin/python" -m pip --isolated --disable-pip-version-check install \
  --index-url https://pypi.org/simple --require-hashes --only-binary=:all: \
  -r Scripts/requirements-dmg.txt
"$venv/bin/python" -m pip check
"$venv/bin/dmgbuild" -s Scripts/dmg-settings.py -D app=dist/Wakelane.app Wakelane "$OUT"
# Ad-hoc signed app in an unsigned, non-notarized container.
hdiutil verify "$OUT"
shasum -a 256 "$OUT"
