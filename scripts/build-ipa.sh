#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodebuild >/dev/null || { echo 'macOS and Xcode 16+ are required.'; exit 1; }
node scripts/validate.mjs
xcodegen generate
xcodebuild -project Sakeenah.xcodeproj -scheme Sakeenah -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
mkdir -p build/Payload
ditto build/DerivedData/Build/Products/Release-iphoneos/Sakeenah.app build/Payload/Sakeenah.app
cd build
ditto -c -k --keepParent Payload Sakeenah-unsigned.ipa
python3 ../scripts/verify-ipa.py Sakeenah-unsigned.ipa
echo 'Created build/Sakeenah-unsigned.ipa — sign the app and its extension before installation.'
