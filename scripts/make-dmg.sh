#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh

STAGING=build/dmg-staging
rm -rf "$STAGING" build/Abra.dmg
mkdir -p "$STAGING"
cp -R build/Abra.app "$STAGING/"
ln -s /Applications "$STAGING/Applications"

hdiutil create -volname Abra -srcfolder "$STAGING" -ov -format UDZO build/Abra.dmg
rm -rf "$STAGING"
echo "Built build/Abra.dmg"
