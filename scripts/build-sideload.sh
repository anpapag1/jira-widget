#!/bin/bash
# Builds an ad-hoc signed JiraWidget.zip that anyone can run without an Apple Developer account.
# Usage: scripts/build-sideload.sh   -> dist/JiraWidget.zip
set -euo pipefail
cd "$(dirname "$0")/.."
command -v xcodegen >/dev/null || { echo "Install xcodegen first: brew install xcodegen"; exit 1; }
xcodegen generate >/dev/null
rm -rf build/sideload dist
xcodebuild -project JiraWidget.xcodeproj -scheme JiraWidget -configuration Sideload \
  -destination 'platform=macOS' -derivedDataPath build/sideload \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_ALLOWED=YES build | tail -3
APP="build/sideload/Build/Products/Sideload/JiraWidget.app"
# Re-sign inside-out with an ad-hoc identity, keeping each target's entitlements.
codesign --force -s - --entitlements Widget/JiraWidgetExtension.sideload.entitlements \
  "$APP/Contents/PlugIns/JiraWidgetExtension.appex"
codesign --force -s - --entitlements App/JiraWidget.sideload.entitlements "$APP"
codesign --verify --deep --strict "$APP" && echo "signature ok"
mkdir -p dist
ditto -c -k --keepParent "$APP" dist/JiraWidget.zip
echo "Built dist/JiraWidget.zip"
