#!/bin/sh
# Build a universal release LKey.app into build/. Set VERSION (e.g. 0.2.0) to stamp the version.
set -eu
cd "$(dirname "$0")/.."

ARCHS="--arch arm64 --arch x86_64"
swift build -c release $ARCHS
BIN_DIR="$(swift build -c release $ARCHS --show-bin-path)"

APP=build/LKey.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Frameworks" "$APP/Contents/Resources"
cp "$BIN_DIR/LKey" "$APP/Contents/MacOS/LKey"
cp -R "$BIN_DIR/Sparkle.framework" "$APP/Contents/Frameworks/"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/"
if [ -n "${VERSION:-}" ]; then
    plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
    plutil -replace CFBundleVersion -string "$VERSION" "$APP/Contents/Info.plist"
fi
# Ad-hoc signature; --deep also signs Sparkle's helper apps and XPC services.
codesign --force --deep --sign - "$APP"

echo "Built $APP"
