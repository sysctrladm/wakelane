#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ "$(uname -s)" != Darwin ]]; then echo 'The app bundle must be built on macOS.' >&2; exit 1; fi
CONFIG="${CONFIGURATION:-release}"
case "$CONFIG" in debug|release) ;; *) echo 'CONFIGURATION must be debug or release' >&2; exit 1;; esac
swift build -c "$CONFIG" --product Wakelane
swift build -c "$CONFIG" --product WakelaneHelper
BIN="$(swift build -c "$CONFIG" --show-bin-path)/Wakelane"
APP="$PWD/dist/Wakelane.app"
# Build in staging, then replace only our generated app bundle.
mkdir -p dist
STAGE="$(mktemp -d "$PWD/dist/.stage.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
BUNDLE="$STAGE/Wakelane.app"
mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources/MenuBar" "$BUNDLE/Contents/Library/LaunchDaemons" "$STAGE/AppIcon.iconset"
cp "$BIN" "$BUNDLE/Contents/MacOS/Wakelane"
cp "$(dirname "$BIN")/WakelaneHelper" "$BUNDLE/Contents/MacOS/WakelaneHelper"
cp Resources/LaunchDaemons/*.plist "$BUNDLE/Contents/Library/LaunchDaemons/"
cp Resources/Info.plist "$BUNDLE/Contents/Info.plist"
cp Resources/MenuBar/*.png "$BUNDLE/Contents/Resources/MenuBar/"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" Resources/Branding/logo-dark.png --out "$STAGE/AppIcon.iconset/icon_${size}x${size}.png" >/dev/null
  double=$((size*2))
  sips -z "$double" "$double" Resources/Branding/logo-dark.png --out "$STAGE/AppIcon.iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$STAGE/AppIcon.iconset" -o "$BUNDLE/Contents/Resources/AppIcon.icns"
plutil -lint "$BUNDLE/Contents/Info.plist"
# Sign nested executable first. Self-signed builds are not notarized.
IDENTITY="${SIGN_IDENTITY:--}"
OPTIONS=()
if [[ "$IDENTITY" != '-' ]]; then
  if [[ "${SIGN_KIND:-developer-id}" == self-signed ]]; then
    OPTIONS=(--options runtime --timestamp=none)
  else
    OPTIONS=(--options runtime --timestamp)
  fi
fi
codesign --force --sign "$IDENTITY" ${OPTIONS[@]+"${OPTIONS[@]}"} --identifier ir.rootprompt.wakelane.helper "$BUNDLE/Contents/MacOS/WakelaneHelper"
codesign --force --sign "$IDENTITY" ${OPTIONS[@]+"${OPTIONS[@]}"} "$BUNDLE"
codesign --verify --deep --strict --verbose=2 "$BUNDLE"
# Verify the same certificate/identifier requirements used by XPC, before packaging.
if [[ "$IDENTITY" != '-' ]]; then
  [[ "${SIGN_FINGERPRINT:-}" =~ ^[A-Fa-f0-9]{40}$ ]]
  for id in ir.rootprompt.wakelane ir.rootprompt.wakelane.helper; do
    target="$BUNDLE"
    [[ "$id" != ir.rootprompt.wakelane.helper ]] || target="$BUNDLE/Contents/MacOS/WakelaneHelper"
    requirement="identifier \"$id\" and certificate leaf = H\"$SIGN_FINGERPRINT\""
    codesign --verify --strict -R="$requirement" "$target"
    if codesign --verify --strict -R='identifier "ir.rootprompt.wakelane.invalid"' "$target" 2>/dev/null || \
       codesign --verify --strict -R='certificate leaf = H"0000000000000000000000000000000000000000"' "$target" 2>/dev/null; then
      echo 'Negative identity check unexpectedly succeeded' >&2; exit 1
    fi
  done
fi
rm -rf "$APP"
mv "$BUNDLE" "$APP"
printf '\nBuilt: %s\n' "$APP"
