#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

pkill -x Abra || true
scripts/build-app.sh
open build/Abra.app
