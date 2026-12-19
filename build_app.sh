#!/bin/bash
set -e

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
cd "$DIR"

echo "🔨 Building TopDock (Swift Release Mode)..."
swift build -c release

APP_BUNDLE="TopDock.app"
mkdir -p "$APP_BUNDLE/Contents/MacOS"
mkdir -p "$APP_BUNDLE/Contents/Resources"

cp .build/release/TopDock "$APP_BUNDLE/Contents/MacOS/TopDock"

if [ -f "Resources/AppIcon.icns" ]; then
    cp Resources/AppIcon.icns "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
fi

if [ -f "Resources/AppIcon.png" ]; then
    cp Resources/AppIcon.png "$APP_BUNDLE/Contents/Resources/AppIcon.png"
fi

cat << 'EOF' > "$APP_BUNDLE/Contents/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>TopDock</string>
    <key>CFBundleIdentifier</key>
    <string>com.vaxan.TopDock</string>
    <key>CFBundleName</key>
    <string>TopDock</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.2.2</string>
    <key>CFBundleVersion</key>
    <string>1.2.2</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
</dict>
</plist>
EOF

codesign --force --deep --sign - "$APP_BUNDLE"

echo "✅ TopDock.app built successfully at: $DIR/TopDock.app"

echo "📦 Installing to /Applications/TopDock.app..."
rm -rf "/Applications/TopDock.app"
cp -R "$APP_BUNDLE" "/Applications/TopDock.app"
xattr -cr "/Applications/TopDock.app" || true
echo "🚀 Installed successfully in /Applications/TopDock.app"
