#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

NAME="Abra Local Signing"
if ! security find-identity -v -p codesigning | grep -q "\"$NAME\""; then
    echo "error: signing identity \"$NAME\" not found. Run scripts/make-cert.sh first." >&2
    exit 1
fi

swift build -c release --product Abra
BIN="$(swift build -c release --product Abra --show-bin-path)/Abra"

APP=build/Abra.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/Abra"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
cp Resources/MenuBarIcon.tiff "$APP/Contents/Resources/MenuBarIcon.tiff"

codesign --force --sign "$NAME" --identifier local.abra.Abra "$APP"
codesign --verify --strict "$APP"
echo "Built $APP"
