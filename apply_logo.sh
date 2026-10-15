#!/bin/bash
set -e

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
cd "$DIR"

LOGO_KEY="${1:-option4}"

SRC=""
case "$LOGO_KEY" in
    current)
        SRC="Resources/logos/current_logo.png"
        ;;
    option1)
        SRC="Resources/logos/option1_large_pill.jpg"
        ;;
    option2)
        SRC="Resources/logos/option2_top_shelf.jpg"
        ;;
    option3)
        SRC="Resources/logos/option3_spatial_crystal.jpg"
        ;;
    option4)
        SRC="Resources/logos/option4_neon_liquid_dock.jpg"
        ;;
    option5)
        SRC="Resources/logos/option5_droplet_shelf.jpg"
        ;;
    *)
        if [ -f "$LOGO_KEY" ]; then
            SRC="$LOGO_KEY"
        else
            echo "❌ Unknown logo key: $LOGO_KEY"
            echo "Usage: ./apply_logo.sh [current|option1|option2|option3|option4|option5]"
            exit 1
        fi
        ;;
esac

echo "🎨 Applying logo: $SRC..."

# 1. Convert to 1024x1024 PNG
sips -s format png -z 1024 1024 "$SRC" --out "Resources/AppIcon.png" >/dev/null

# 2. Build multi-resolution macOS .icns bundle
ICONSET_DIR="Resources/AppIcon.iconset"
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

sips -z 16 16     Resources/AppIcon.png --out "$ICONSET_DIR/icon_16x16.png" >/dev/null
sips -z 32 32     Resources/AppIcon.png --out "$ICONSET_DIR/icon_16x16@2x.png" >/dev/null
sips -z 32 32     Resources/AppIcon.png --out "$ICONSET_DIR/icon_32x32.png" >/dev/null
sips -z 64 64     Resources/AppIcon.png --out "$ICONSET_DIR/icon_32x32@2x.png" >/dev/null
sips -z 128 128   Resources/AppIcon.png --out "$ICONSET_DIR/icon_128x128.png" >/dev/null
sips -z 256 256   Resources/AppIcon.png --out "$ICONSET_DIR/icon_128x128@2x.png" >/dev/null
sips -z 256 256   Resources/AppIcon.png --out "$ICONSET_DIR/icon_256x256.png" >/dev/null
sips -z 512 512   Resources/AppIcon.png --out "$ICONSET_DIR/icon_256x256@2x.png" >/dev/null
sips -z 512 512   Resources/AppIcon.png --out "$ICONSET_DIR/icon_512x512.png" >/dev/null
sips -z 1024 1024 Resources/AppIcon.png --out "$ICONSET_DIR/icon_512x512@2x.png" >/dev/null

iconutil -c icns "$ICONSET_DIR" -o "Resources/AppIcon.icns"
rm -rf "$ICONSET_DIR"

echo "✅ AppIcon.png and AppIcon.icns updated successfully from $SRC!"
