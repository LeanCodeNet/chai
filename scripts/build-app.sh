#!/usr/bin/env bash
# Builds Chai.app and Chai.zip into ./build
#
#   ./scripts/build-app.sh              # native architecture (needs Command Line Tools)
#   UNIVERSAL=1 ./scripts/build-app.sh  # Apple Silicon + Intel (needs full Xcode)
set -euo pipefail

cd "$(dirname "$0")/.."

APP_NAME="Chai"
BUILD_DIR="build"
APP_DIR="$BUILD_DIR/$APP_NAME.app"

ARCH_FLAGS=()
if [[ "${UNIVERSAL:-0}" == "1" ]]; then
    ARCH_FLAGS=(--arch arm64 --arch x86_64)
fi

echo "==> Compiling"
swift build -c release ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"}
BIN_DIR="$(swift build -c release ${ARCH_FLAGS[@]+"${ARCH_FLAGS[@]}"} --show-bin-path)"

echo "==> Assembling $APP_DIR"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
cp "$BIN_DIR/$APP_NAME" "$APP_DIR/Contents/MacOS/$APP_NAME"
cp Support/Info.plist "$APP_DIR/Contents/Info.plist"
cp Support/AppIcon.icns "$APP_DIR/Contents/Resources/AppIcon.icns"

echo "==> Ad-hoc signing"
codesign --force --sign - "$APP_DIR"

echo "==> Zipping"
rm -f "$BUILD_DIR/$APP_NAME.zip"
ditto -c -k --keepParent "$APP_DIR" "$BUILD_DIR/$APP_NAME.zip"

# Make Finder/Dock pick up a changed icon right away
touch "$APP_DIR"

echo "Done: $APP_DIR"
echo "Run it with: open $APP_DIR"
