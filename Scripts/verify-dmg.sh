#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]]
version=$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
dmg="$PWD/dist/Wakelane-$version-arm64.dmg"
[[ -s "$dmg" ]]

verify_app() {
  local app="$1" exe="$1/Contents/MacOS/Wakelane" metadata
  [[ -d "$app" && -x "$exe" ]]
  plutil -lint "$app/Contents/Info.plist"
  cmp Resources/Info.plist "$app/Contents/Info.plist"
  [[ "$(/usr/libexec/PlistBuddy -c 'Print LSMinimumSystemVersion' "$app/Contents/Info.plist")" == 13.0 ]]
  [[ "$(xcrun lipo -archs "$exe")" == arm64 ]]
  metadata=$(xcrun vtool -show-build "$exe")
  grep -Eq '^[[:space:]]*platform[[:space:]]+MACOS[[:space:]]*$' <<< "$metadata"
  grep -Eq '^[[:space:]]*minos[[:space:]]+13\.0(\.0)?[[:space:]]*$' <<< "$metadata"
  codesign --verify --deep --strict --verbose=2 "$app"
  [[ -s "$app/Contents/Resources/AppIcon.icns" ]]
  cmp LICENSE "$app/Contents/Resources/LICENSE"
  [[ ! -e "$app/Contents/Library" && ! -e "$app/Contents/XPCServices" ]]
  (shopt -s nullglob dotglob; executables=("$app/Contents/MacOS/"*); [[ ${#executables[@]} == 1 && "${executables[0]}" == "$exe" ]])
}

verify_app "$PWD/dist/Wakelane.app"
hdiutil verify "$dmg"
mount=$(mktemp -d "${RUNNER_TEMP:-/tmp}/wakelane-verify.XXXXXX")
mounted=0
cleanup() {
  if [[ "$mounted" == 1 ]]; then
    hdiutil detach "$mount" || return 1
  fi
  rmdir "$mount"
}
trap cleanup EXIT
hdiutil attach -readonly -nobrowse -mountpoint "$mount" "$dmg"
mounted=1
verify_app "$mount/Wakelane.app"
[[ -L "$mount/Applications" && "$(readlink "$mount/Applications")" == /Applications ]]
cmp "$PWD/dist/Wakelane.app/Contents/MacOS/Wakelane" "$mount/Wakelane.app/Contents/MacOS/Wakelane"
cmp "$PWD/dist/Wakelane.app/Contents/Resources/AppIcon.icns" "$mount/Wakelane.app/Contents/Resources/AppIcon.icns"
hdiutil detach "$mount"
mounted=0
printf 'PASS: signed ARM64 macOS 13 app, license, mounted DMG and Applications link\n'
