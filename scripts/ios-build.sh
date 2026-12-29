#!/usr/bin/env bash
# Builds the iPhone app for the simulator, unsigned.
set -euo pipefail

cd "$(dirname "$0")/.."
xcodebuild build \
  -project App/ThalmeshApp.xcodeproj \
  -scheme ThalmeshApp \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO
