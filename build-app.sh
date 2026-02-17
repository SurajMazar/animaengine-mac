#!/bin/bash
# build-app.sh — Builds AnimaEngine and packages it into a macOS .app bundle.
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/.build"
APP_NAME="AnimaEngine"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "=== Building $APP_NAME ==="

CONFIG="${1:-release}"

if [ "$CONFIG" = "release" ]; then
    swift build -c release
    BINARY="$BUILD_DIR/release/$APP_NAME"
else
    swift build
    BINARY="$BUILD_DIR/debug/$APP_NAME"
fi

echo "=== Creating .app bundle ==="

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

cp "$BINARY" "$MACOS_DIR/$APP_NAME"

cp "$SCRIPT_DIR/Sources/AnimaEngine/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

cat > "$CONTENTS_DIR/PkgInfo" <<EOF
APPL????
EOF

# Create a basic animations directory template
mkdir -p "$RESOURCES_DIR/Animations"

echo "=== Build complete ==="
echo "App bundle: $APP_DIR"
echo ""
echo "To run: open $APP_DIR"
echo "To run debug: $APP_DIR/Contents/MacOS/$APP_NAME"
