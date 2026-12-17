#!/bin/bash
# Renders the README widget images (fictional sample tickets) into docs/images.
set -euo pipefail
cd "$(dirname "$0")"
xcodegen generate >/dev/null
xcodebuild -project Snapshots.xcodeproj -scheme Snapshots -configuration Debug -derivedDataPath ../../build/snapshots \
  -destination 'platform=macOS,arch=arm64' build | tail -2
mkdir -p ../../docs/images
../../build/snapshots/Build/Products/Debug/Snapshots.app/Contents/MacOS/Snapshots "$(cd ../../docs/images && pwd)"
