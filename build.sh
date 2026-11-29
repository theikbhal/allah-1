#!/usr/bin/env bash
# Builds the app, installs to /Applications (if INSTALL=1) and launches it.
# Env: APP_NAME (display / .app name), BUNDLE_ID, INSTALL (1 or 0)
set -euo pipefail
cd "$(dirname "$0")"
: "${APP_NAME:?APP_NAME is required}"
: "${BUNDLE_ID:?BUNDLE_ID is required}"
INSTALL="${INSTALL:-1}"

swift build -c release
BIN="$(swift build -c release --show-bin-path)"

rm -rf build
OUT="build/$APP_NAME.app"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources" build/AppIcon.iconset
cp "$BIN/StreakApp" "$OUT/Contents/MacOS/StreakApp"
cp config.json "$OUT/Contents/Resources/config.json"

for s in 16 32 128 256 512; do
  d=$((s * 2))
  sips -z $s $s icon.png --out "build/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $d $d icon.png --out "build/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns build/AppIcon.iconset -o "$OUT/Contents/Resources/AppIcon.icns"

cat > "$OUT/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>$APP_NAME</string>
  <key>CFBundleDisplayName</key><string>$APP_NAME</string>
  <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
  <key>CFBundleExecutable</key><string>StreakApp</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSMicrophoneUsageDescription</key><string>Used to record your voice notes. Recordings stay on your Mac.</string>
</dict>
</plist>
PL

codesign --force --deep --sign - "$OUT"

if [ "$INSTALL" = "1" ]; then
  rm -rf "/Applications/$APP_NAME.app"
  ditto "$OUT" "/Applications/$APP_NAME.app"
  echo "Installed: /Applications/$APP_NAME.app"
  open "/Applications/$APP_NAME.app" || true
else
  echo "Built: $(pwd)/$OUT (not installed)"
fi
