#!/bin/bash
# Builds Pomodoro.app from the Swift package
set -e
cd "$(dirname "$0")"

# VERSION=1.2.0 sets the version shown in Finder; UNIVERSAL=1 builds for Apple Silicon and Intel
VERSION="${VERSION:-1.0}"
if [ "${UNIVERSAL:-0}" = "1" ]; then
    ARCHS=(--arch arm64 --arch x86_64)
else
    ARCHS=()
fi
swift build -c release "${ARCHS[@]}"
# The output folder differs between Swift versions, so ask SwiftPM where it is
BIN="$(swift build -c release "${ARCHS[@]}" --show-bin-path)/Pomodoro"

APP="Pomodoro.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp "$BIN" "$APP/Contents/MacOS/Pomodoro"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Pomodoro</string>
    <key>CFBundleIdentifier</key><string>local.pomodoro.menubar</string>
    <key>CFBundleExecutable</key><string>Pomodoro</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>$VERSION</string>
    <key>CFBundleVersion</key><string>$VERSION</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
EOF

codesign --force --deep -s - "$APP"
touch "$APP"  # refreshes the icon in Finder
echo "Done: $(pwd)/$APP"
echo "Move it to /Applications:  mv $APP /Applications/"
