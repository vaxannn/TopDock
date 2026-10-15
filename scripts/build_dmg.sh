#!/bin/bash
set -e

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." >/dev/null 2>&1 && pwd )"
cd "$DIR"

# Version parameter or from git tag or fallback
RAW_VERSION="${1:-$(git describe --tags --always 2>/dev/null || echo "1.0.0")}"
VERSION="${RAW_VERSION#v}"

echo "=================================================="
echo "🚀 Building TopDock Release v${VERSION}"
echo "=================================================="

# 1. Compile Swift in Release mode
echo "🔨 Compiling Swift binary (Release)..."
swift build -c release

# 2. Prepare App Bundle
echo "📦 Assembling TopDock.app bundle..."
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

cat << EOF > "$APP_BUNDLE/Contents/Info.plist"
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
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${VERSION}</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>LSUIElement</key>
    <false/>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
</dict>
</plist>
EOF

# 3. Codesign App Bundle
echo "✍️  Codesigning TopDock.app (Hardened Runtime)..."
codesign --force --deep --options runtime --sign - "$APP_BUNDLE"

# 4. Check for create-dmg
if ! command -v create-dmg &> /dev/null; then
    echo "⚠️  'create-dmg' command not found."
    if command -v brew &> /dev/null; then
        echo "🍺 Installing create-dmg via Homebrew..."
        brew install create-dmg
    else
        echo "❌ Homebrew not found. Please install create-dmg ('brew install create-dmg')."
        exit 1
    fi
fi

# 5. Staging for DMG
echo "📂 Preparing DMG staging directory..."
STAGING_DIR="build/dmg_staging"
DIST_DIR="dist"
mkdir -p "$STAGING_DIR" "$DIST_DIR"
rm -rf "$STAGING_DIR"/*

cp -R "$APP_BUNDLE" "$STAGING_DIR/"

DMG_OUTPUT="$DIST_DIR/TopDock-${VERSION}.dmg"
rm -f "$DMG_OUTPUT" "$DIST_DIR/TopDock.dmg"

# Detect CI or Headless environment
EXTRA_FLAGS=""
if [ -n "$CI" ] || [ -n "$GITHUB_ACTIONS" ]; then
    echo "🤖 Running in CI environment; skipping interactive AppleScript styling..."
    EXTRA_FLAGS="--skip-jenkins"
fi

# 6. Create Fancy Drag-and-Drop DMG
echo "💿 Generating drag-and-drop DMG with create-dmg..."
create-dmg \
    --volname "TopDock" \
    --volicon "Resources/AppIcon.icns" \
    --window-pos 200 120 \
    --window-size 660 400 \
    --icon-size 128 \
    --icon "TopDock.app" 180 190 \
    --hide-extension "TopDock.app" \
    --app-drop-link 480 190 \
    --format UDZO \
    --overwrite \
    $EXTRA_FLAGS \
    "$DMG_OUTPUT" \
    "$STAGING_DIR"

# 7. Codesign the DMG
echo "✍️  Codesigning DMG..."
codesign --force --sign - "$DMG_OUTPUT"

# Also create generic TopDock.dmg copy for direct download links
cp "$DMG_OUTPUT" "$DIST_DIR/TopDock.dmg"

# 8. Generate SHA256 Checksum
echo "🔒 Calculating SHA256 checksum..."
cd "$DIST_DIR"
shasum -a 256 "TopDock-${VERSION}.dmg" > "TopDock-${VERSION}.dmg.sha256"
shasum -a 256 "TopDock.dmg" > "TopDock.dmg.sha256"
cd "$DIR"

echo "=================================================="
echo "✅ Release build & DMG completed successfully!"
echo "📍 Artifacts created in $DIR/dist/:"
ls -lh "$DIST_DIR"
echo "=================================================="
