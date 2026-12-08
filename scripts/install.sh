#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

scripts/make-cert.sh
scripts/build-app.sh

APP=/Applications/Abra.app
# Without admin rights you can't add or remove items in /Applications, but you can change a bundle you own,
# so updates swap what's inside Abra.app and leave the folder. Creating it here fails before Abra is quit.
mkdir -p "$APP"

# `open` only brings an already running Abra forward, so the old one must be gone first.
if pkill -x Abra; then
    while pgrep -x Abra >/dev/null; do sleep 0.1; done
fi

rm -rf "$APP/Contents"
mv build/Abra.app/Contents "$APP/Contents"
rmdir build/Abra.app
open "$APP"
echo "Installed $APP"
