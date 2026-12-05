#!/bin/bash
# Build unsigned-ish (ad-hoc) ChatGPTWeb.ipa for iOS 16 arm64. Runs on macOS runner.
set -euo pipefail
cd "$(dirname "$0")/.."
APP=build/Payload/ChatGPTWeb.app
rm -rf build && mkdir -p "$APP"
xcrun -sdk iphoneos swiftc -target arm64-apple-ios16.0 -O \
  -parse-as-library Sources/*.swift -o "$APP/ChatGPTWeb"
cp Resources/Info.plist "$APP/Info.plist"
cp Resources/icons/*.png "$APP/"
plutil -lint "$APP/Info.plist"
codesign -f -s - --entitlements Resources/app.entitlements "$APP"
(cd build && zip -qry ChatGPTWeb.ipa Payload)
ls -la build/ChatGPTWeb.ipa
