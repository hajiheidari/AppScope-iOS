#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
swiftc Shared/NameNormalizer.swift Shared/AppCatalog.swift Shared/FrameFilter.swift Tests/FrameFilterSmoke.swift -o "$tmp/smoke"
"$tmp/smoke"
xcodebuild -list -project AppScope.xcodeproj
# Simulator compilation validates the two targets without credentials; capture itself needs a physical iPhone.
xcodebuild -project AppScope.xcodeproj -scheme AppScope -configuration Debug \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath "$tmp/DerivedData" \
  CODE_SIGNING_ALLOWED=NO build
