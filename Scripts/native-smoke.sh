#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]]
work=$(mktemp -d "${RUNNER_TEMP:-/tmp}/wakelane-smoke.XXXXXX")
trap 'rm -rf "$work"' EXIT
# Build the original source files directly; no test-only path in the shipped app.
xcrun swiftc -target arm64-apple-macos13.0 -swift-version 5 \
  -emit-library -static -emit-module -module-name WakelaneCore \
  -emit-module-path "$work/WakelaneCore.swiftmodule" \
  Sources/WakelaneCore/*.swift -o "$work/libWakelaneCore.a"
xcrun swiftc -target arm64-apple-macos13.0 -swift-version 5 \
  -I "$work" -L "$work" -lWakelaneCore -framework AppKit -framework IOKit \
  Sources/Wakelane/CupIcon.swift Sources/Wakelane/Power.swift \
  Sources/WakelaneMac/Environment.swift Tests/NativeSmoke/main.swift \
  -o "$work/native-smoke"
"$work/native-smoke"
