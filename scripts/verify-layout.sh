#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
phone="${1:?Pass the iPhone simulator name}"
os="${2:?Pass the iOS runtime version}"
mkdir -p build/layout
xcodegen generate
result="build/layout/layout.xcresult"
status=0
xcodebuild -project Sakeenah.xcodeproj -scheme Sakeenah -configuration Debug \
  -destination "platform=iOS Simulator,name=$phone,OS=$os" \
  -derivedDataPath build/SimulatorDerivedData -resultBundlePath "$result" \
  -parallel-testing-enabled NO -maximum-concurrent-test-simulator-destinations 1 \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 180 \
  -maximum-test-execution-time-allowance 240 \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO test || status=$?
if [ -d "$result" ]; then
  xcrun xcresulttool export attachments --path "$result" --output-path build/layout/screenshots || true
fi
exit "$status"
