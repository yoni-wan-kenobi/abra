#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/build-app.sh

STAGING=build/dmg-staging
RW=build/Abra-rw.dmg
rm -rf "$STAGING" "$RW" build/Abra.dmg
mkdir -p "$STAGING/.background"
cp -R build/Abra.app "$STAGING/"
ln -s /Applications "$STAGING/Applications"
cp Resources/dmg-background.tiff "$STAGING/.background/background.tiff"

# Writable first, so Finder can save the window layout onto the disk before it's compressed.
hdiutil create -volname Abra -srcfolder "$STAGING" -size 10m -fs HFS+ -format UDRW -ov "$RW"
rm -rf "$STAGING"

# Older Abra disks may still be mounted, in which case this one comes up as "Abra 1" and so on.
MOUNT=$(hdiutil attach -readwrite -noverify -noautoopen "$RW" | grep -o '/Volumes/.*$')
DISK=$(basename "$MOUNT")
sleep 1

# Finder only writes the layout to the disk's .DS_Store when its window closes, hence the close and reopen.
osascript <<EOF
tell application "Finder"
    tell disk "$DISK"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false
        set the bounds of container window to {200, 120, 840, 548}
        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 128
        set text size of viewOptions to 13
        set background picture of viewOptions to file ".background:background.tiff"
        set position of item "Abra.app" of container window to {170, 188}
        set position of item "Applications" of container window to {470, 188}
        close
        open
        update without registering applications
        delay 1
        close
    end tell
end tell
EOF

# After Finder, which deletes a disk icon that's already there when it lays out the window.
cp Resources/AppIcon.icns "$MOUNT/.VolumeIcon.icns"
xcrun SetFile -a C "$MOUNT"
sync
hdiutil detach "$MOUNT" -quiet || { sleep 2; hdiutil detach "$MOUNT" -force -quiet; }
hdiutil convert "$RW" -format UDZO -ov -o build/Abra.dmg
rm -f "$RW"
echo "Built build/Abra.dmg"
