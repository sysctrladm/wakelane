#!/bin/bash
set -euo pipefail
[[ "$(uname -s)" == Darwin && "$(uname -m)" == arm64 ]]
[[ "${DEVELOPER_DIR:-}" == /Applications/Xcode_16.4.app/Contents/Developer ]]
[[ "$(xcodebuild -version)" == $'Xcode 16.4\nBuild version 16F6' ]]
[[ "$(xcrun --sdk macosx --show-sdk-version)" == 15.5 ]]
python3 -c 'import sys, platform; assert sys.version_info[:3] == (3, 13, 17) and sys.version_info.releaselevel == "final" and platform.machine() == "arm64", sys.version'
xcodebuild -version
swift --version
python3 --version
