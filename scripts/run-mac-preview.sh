#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="PT3MacPreviewApp"
APP_DIR="$ROOT_DIR/.build/debug/${APP_NAME}.app"
BINARY="$ROOT_DIR/.build/debug/${APP_NAME}"

cd "$ROOT_DIR"
swift build --product "$APP_NAME"

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS"
cp "$BINARY" "$APP_DIR/Contents/MacOS/$APP_NAME"

cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>PT3MacPreviewApp</string>
    <key>CFBundleIdentifier</key>
    <string>dev.pt3.macpreview</string>
    <key>CFBundleName</key>
    <string>PT 3.0 Preview</string>
    <key>CFBundleDisplayName</key>
    <string>PT 3.0 Preview</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <false/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

open "$APP_DIR"
echo "Opened $APP_DIR"
