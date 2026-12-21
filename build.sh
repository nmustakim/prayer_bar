#!/bin/bash
# Builds PrayerBar.app. Needs Xcode (or its command line tools).
set -euo pipefail
cd "$(dirname "$0")"
APP=PrayerBar

swift build -c release
BIN="$(swift build -c release --show-bin-path)/$APP"

rm -rf "$APP.app"
mkdir -p "$APP.app/Contents/MacOS"
cp "$BIN" "$APP.app/Contents/MacOS/$APP"
mkdir -p "$APP.app/Contents/Resources"
cp Resources/AppIcon.icns "$APP.app/Contents/Resources/"

cat > "$APP.app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleExecutable</key><string>$APP</string>
  <key>CFBundleIdentifier</key><string>dev.mnm.prayerbar</string>
  <key>CFBundleName</key><string>$APP</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSLocationUsageDescription</key><string>Calculates prayer times for where you are.</string>
  <key>NSLocationWhenInUseUsageDescription</key><string>Calculates prayer times for where you are.</string>
</dict></plist>
PLIST

codesign --force --sign - "$APP.app"
echo "Built $PWD/$APP.app"
