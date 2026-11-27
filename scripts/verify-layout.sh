#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
phone="${1:?Pass the iPhone simulator name}"
os="${2:?Pass the iOS runtime version}"
mkdir -p build/layout
xcrun simctl list runtimes
runtime="com.apple.CoreSimulator.SimRuntime.iOS-${os//./-}"
if ! xcrun simctl list runtimes --json | python3 -c 'import json,sys; target=sys.argv[1]; sys.exit(0 if any(r["identifier"] == target and r.get("isAvailable") for r in json.load(sys.stdin)["runtimes"]) else 1)' "$runtime"; then
  xcodebuild -downloadPlatform iOS -buildVersion "$os"
fi
device_type="$(xcrun simctl list devicetypes --json | python3 -c 'import json,sys; target=sys.argv[1]; print(next(d["identifier"] for d in json.load(sys.stdin)["devicetypes"] if d["name"] == target))' "$phone")"
device="$(xcrun simctl create "Sakeenah Layout $phone" "$device_type" "$runtime")"
xcrun simctl bootstatus "$device" -b
xcodegen generate
result="build/layout/layout.xcresult"
status=0
xcodebuild -project Sakeenah.xcodeproj -scheme Sakeenah -configuration Debug \
  -destination "platform=iOS Simulator,id=$device" \
  -derivedDataPath build/SimulatorDerivedData -resultBundlePath "$result" \
  -parallel-testing-enabled NO -maximum-concurrent-test-simulator-destinations 1 \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 180 \
  -maximum-test-execution-time-allowance 240 \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO test || status=$?
if [ -d "$result" ]; then
  xcrun xcresulttool export attachments --path "$result" --output-path build/layout/screenshots || true
fi
exit "$status"
