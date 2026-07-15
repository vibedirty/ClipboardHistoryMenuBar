#!/bin/zsh

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
EXECUTABLE_NAME="ClipboardHistoryMenuBar"
BUNDLE_NAME="剪贴板历史"
BUILD_DIR="$ROOT_DIR/.build"
DIST_DIR="$ROOT_DIR/dist"
APP_DIR="$DIST_DIR/$BUNDLE_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
EXECUTABLE_PATH="$BUILD_DIR/release/$EXECUTABLE_NAME"
INFO_PLIST_TEMPLATE="$ROOT_DIR/Resources/Info.plist"
ICON_MASTER_PNG="$ROOT_DIR/Resources/AppIcon-1024.png"
MENUBAR_ICON_PNG="$ROOT_DIR/Resources/MenuBarIcon.png"
FAVICON_PNG="$ROOT_DIR/Resources/favicon.png"
ICON_TIFF_DIR="$BUILD_DIR/AppIcon.tiffset"
ICON_TIFF="$BUILD_DIR/AppIcon.tiff"
ICON_FILE="$BUILD_DIR/AppIcon.icns"

mkdir -p "$DIST_DIR"

env HOME="$ROOT_DIR" swift build \
  --configuration release \
  --disable-sandbox \
  --scratch-path "$BUILD_DIR" \
  --cache-path "$BUILD_DIR/cache" \
  --config-path "$BUILD_DIR/config" \
  --security-path "$BUILD_DIR/security"

mkdir -p "$BUILD_DIR"
rm -rf "$ICON_TIFF_DIR"
mkdir -p "$ICON_TIFF_DIR"

sips -s format tiff -z 16 16 "$ICON_MASTER_PNG" --out "$ICON_TIFF_DIR/icon_16.tiff" >/dev/null
sips -s format tiff -z 32 32 "$ICON_MASTER_PNG" --out "$ICON_TIFF_DIR/icon_32.tiff" >/dev/null
sips -s format tiff -z 48 48 "$ICON_MASTER_PNG" --out "$ICON_TIFF_DIR/icon_48.tiff" >/dev/null
sips -s format tiff -z 128 128 "$ICON_MASTER_PNG" --out "$ICON_TIFF_DIR/icon_128.tiff" >/dev/null
sips -s format tiff -z 256 256 "$ICON_MASTER_PNG" --out "$ICON_TIFF_DIR/icon_256.tiff" >/dev/null
sips -s format tiff -z 512 512 "$ICON_MASTER_PNG" --out "$ICON_TIFF_DIR/icon_512.tiff" >/dev/null
sips -s format tiff -z 1024 1024 "$ICON_MASTER_PNG" --out "$ICON_TIFF_DIR/icon_1024.tiff" >/dev/null
tiffutil -cat \
  "$ICON_TIFF_DIR/icon_16.tiff" \
  "$ICON_TIFF_DIR/icon_32.tiff" \
  "$ICON_TIFF_DIR/icon_48.tiff" \
  "$ICON_TIFF_DIR/icon_128.tiff" \
  "$ICON_TIFF_DIR/icon_256.tiff" \
  "$ICON_TIFF_DIR/icon_512.tiff" \
  "$ICON_TIFF_DIR/icon_1024.tiff" \
  -out "$ICON_TIFF"
tiff2icns "$ICON_TIFF" "$ICON_FILE"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$EXECUTABLE_PATH" "$MACOS_DIR/$EXECUTABLE_NAME"
cp "$INFO_PLIST_TEMPLATE" "$CONTENTS_DIR/Info.plist"
cp "$ICON_FILE" "$RESOURCES_DIR/AppIcon.icns"
cp "$MENUBAR_ICON_PNG" "$RESOURCES_DIR/MenuBarIcon.png"
cp "$FAVICON_PNG" "$RESOURCES_DIR/favicon.png"
printf 'APPL????' > "$CONTENTS_DIR/PkgInfo"
chmod +x "$MACOS_DIR/$EXECUTABLE_NAME"

if command -v codesign >/dev/null 2>&1; then
  codesign --force --deep --sign - "$APP_DIR" >/dev/null
fi

echo "App bundle created:"
echo "$APP_DIR"
