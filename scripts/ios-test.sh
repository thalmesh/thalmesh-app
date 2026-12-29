#!/usr/bin/env bash
# Runs the UI tests on the iPhone 17 simulator, headless (no Simulator window), and prints the result bundle.
# A simulator this script booted is shut down at the end, whatever the result.
# Optional argument: one test class or method, e.g. QuestionCardTests or QuestionCardTests/testAnswering...
set -euo pipefail

cd "$(dirname "$0")/.."
device="iPhone 17"
udid="$(xcrun simctl list devices available | grep -F "    $device (" | head -n 1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/' || true)"
if [ -z "$udid" ]; then
  echo "No \"$device\" simulator found. Install it in Xcode (Settings > Components) and run again." >&2
  exit 1
fi
# Shut the simulator down at the end only when this script is the one that booted it.
if xcrun simctl list devices | grep -F "$udid" | grep -q "(Shutdown)"; then
  trap 'xcrun simctl shutdown "$udid" 2>/dev/null || true' EXIT
fi

result="build/UITests-$(date +%Y%m%d-%H%M%S).xcresult"
only=()
if [ $# -gt 0 ]; then
  only=(-only-testing:"ThalmeshAppUITests/$1")
fi

status=0
xcodebuild test \
  -project App/ThalmeshApp.xcodeproj \
  -scheme ThalmeshApp \
  -destination "platform=iOS Simulator,id=$udid" \
  -derivedDataPath build/DerivedData \
  -resultBundlePath "$result" \
  ${only[@]+"${only[@]}"} \
  CODE_SIGNING_ALLOWED=NO || status=$?
echo "Result bundle: $result"
exit "$status"
