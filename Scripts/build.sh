#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin ]]; then echo 'The app bundle must be built on macOS.' >&2; exit 1; fi
CONFIG="${CONFIGURATION:-release}"
case "$CONFIG" in debug|release) ;; *) echo 'CONFIGURATION must be debug or release' >&2; exit 1;; esac
swift build -c "$CONFIG" --product Wakelane
BIN="$(swift build -c "$CONFIG" --show-bin-path)/Wakelane"
APP="$PWD/dist/Wakelane.app"
# Build in staging, then replace only our generated app bundle.
mkdir -p dist
STAGE="$(mktemp -d "$PWD/dist/.stage.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
BUNDLE="$STAGE/Wakelane.app"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources" "$STAGE/AppIcon.iconset"
cp "$BIN" "$BUNDLE/Contents/MacOS/Wakelane"
cp Resources/Info.plist "$BUNDLE/Contents/Info.plist"
# Include the MIT notice in every distributed application bundle.
cp LICENSE "$BUNDLE/Contents/Resources/LICENSE"
cmp LICENSE "$BUNDLE/Contents/Resources/LICENSE"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" Resources/Branding/logo-dark.png --out "$STAGE/AppIcon.iconset/icon_${size}x${size}.png" >/dev/null
  double=$((size*2))
  sips -z "$double" "$double" Resources/Branding/logo-dark.png --out "$STAGE/AppIcon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$STAGE/AppIcon.iconset" -o "$BUNDLE/Contents/Resources/AppIcon.icns"
plutil -lint "$BUNDLE/Contents/Info.plist"
# No privileged code or custom signing credentials in current Wakelane builds.
codesign --force --sign - "$BUNDLE"
codesign --verify --strict --verbose=2 "$BUNDLE"
[[ ! -e "$BUNDLE/Contents/MacOS/WakelaneHelper" ]]
[[ ! -e "$BUNDLE/Contents/Library/LaunchDaemons" ]]
rm -rf "$APP"
mv "$BUNDLE" "$APP"
printf '\nBuilt: %s\n' "$APP"
