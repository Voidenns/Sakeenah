#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build/layout
xcrun simctl list devices available
xcodegen generate
for phone in 'iPhone 16 Pro' 'iPhone SE (3rd generation)' 'iPhone 16 Pro Max'; do
  result="build/layout/$(echo "$phone" | tr ' ()' '---').xcresult"
  xcodebuild -project Sakeenah.xcodeproj -scheme Sakeenah -configuration Debug \
    -destination "platform=iOS Simulator,name=$phone,OS=18.5" \
    -derivedDataPath build/SimulatorDerivedData -resultBundlePath "$result" \
    -parallel-testing-enabled NO -maximum-concurrent-test-simulator-destinations 1 \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO test
  xcrun xcresulttool export attachments --path "$result" --output-path "${result%.xcresult}-screenshots"
done
