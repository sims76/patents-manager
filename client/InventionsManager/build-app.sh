#!/bin/bash
# Crea un bundle .app avviabile da Finder/spotlight (evita i problemi di focus
# da terminale delle app eseguite come binario SPM nudo).
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="InventionsManager"
swift build

APP_DIR=".build/${APP_NAME}.app"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

cp ".build/debug/$APP_NAME" "$APP_DIR/Contents/MacOS/$APP_NAME"

cat > "$APP_DIR/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>InventionsManager</string>
    <key>CFBundleDisplayName</key>
    <string>Inventions Manager</string>
    <key>CFBundleIdentifier</key>
    <string>local.patentsmanager.client</string>
    <key>CFBundleExecutable</key>
    <string>InventionsManager</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo "Bundle creato: $APP_DIR"
echo "Avvio con:  open $APP_DIR"