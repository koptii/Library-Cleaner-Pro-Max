#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
xcodegen generate
xcodebuild -project PhotoCleanup.xcodeproj -scheme PhotoCleanup -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData CODE_SIGNING_ALLOWED=NO build
stage=$(mktemp -d)
ditto build/DerivedData/Build/Products/Release-iphoneos/PhotoCleanup.app "$stage/Payload/PhotoCleanup.app"
ditto -c -k --keepParent "$stage/Payload" build/LibraryCleaner-unsigned.ipa
unzip -tq build/LibraryCleaner-unsigned.ipa
