#!/usr/bin/env bash
set -euo pipefail

# Builds unsigned QuickGPT.app and packages it into a DMG.
# Usage: ./scripts/build-dmg.sh [version]
#   version defaults to "dev". For releases pass the tag (e.g. v1.0.0).

VERSION="${1:-dev}"
APP_NAME="QuickGPT"
SCHEME="QuickGPT"
CONFIG="Release"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
DMG_PATH="$DIST_DIR/${APP_NAME}-${VERSION}.dmg"

command -v xcodegen >/dev/null || { echo "xcodegen missing — brew install xcodegen"; exit 1; }
command -v xcodebuild >/dev/null || { echo "xcodebuild missing — install Xcode"; exit 1; }
command -v hdiutil >/dev/null || { echo "hdiutil missing"; exit 1; }

cd "$ROOT_DIR"

echo "==> xcodegen generate"
xcodegen generate

echo "==> Clean build/dist"
rm -rf "$BUILD_DIR" "$DIST_DIR"
mkdir -p "$DIST_DIR"

echo "==> xcodebuild ($CONFIG)"
xcodebuild \
  -project "${APP_NAME}.xcodeproj" \
  -scheme "$SCHEME" \
  -configuration "$CONFIG" \
  -derivedDataPath "$BUILD_DIR" \
  CODE_SIGN_IDENTITY="-" \
  CODE_SIGNING_REQUIRED=NO \
  CODE_SIGNING_ALLOWED=NO \
  build

APP_PATH="$BUILD_DIR/Build/Products/$CONFIG/${APP_NAME}.app"
[[ -d "$APP_PATH" ]] || { echo "Build artifact missing: $APP_PATH"; exit 1; }

echo "==> Ad-hoc codesign (so app can launch without 'damaged' error)"
codesign --force --deep --sign - "$APP_PATH"

echo "==> Stage DMG payload"
STAGING="$BUILD_DIR/dmg-staging"
rm -rf "$STAGING"
mkdir -p "$STAGING"
cp -R "$APP_PATH" "$STAGING/"
ln -s /Applications "$STAGING/Applications"

echo "==> hdiutil create $DMG_PATH"
hdiutil create \
  -volname "$APP_NAME" \
  -srcfolder "$STAGING" \
  -ov -format UDZO \
  "$DMG_PATH" >/dev/null

echo ""
echo "Done. DMG: $DMG_PATH"
echo "Note: unsigned. First launch on another Mac requires right-click → Open"
echo "      (or: xattr -dr com.apple.quarantine /Applications/${APP_NAME}.app)"
