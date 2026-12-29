#!/usr/bin/env bash
# Builds the Mac app, unsigned.
set -euo pipefail

cd "$(dirname "$0")/.."
xcodebuild build \
  -project App/ThalmeshApp.xcodeproj \
  -scheme ThalmeshAppMac \
  -destination 'platform=macOS' \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO
