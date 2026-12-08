#!/bin/bash
# Builds Pomodoro.app from the Swift package
set -e
cd "$(dirname "$0")"

swift build -c release

APP="Pomodoro.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp .build/release/Pomodoro "$APP/Contents/MacOS/Pomodoro"

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Pomodoro</string>
    <key>CFBundleIdentifier</key><string>local.pomodoro.menubar</string>
    <key>CFBundleExecutable</key><string>Pomodoro</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
EOF

codesign --force --deep -s - "$APP"
touch "$APP"  # refreshes the icon in Finder
echo "Done: $(pwd)/$APP"
echo "Move it to /Applications:  mv $APP /Applications/"
