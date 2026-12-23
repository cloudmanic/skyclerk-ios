#!/bin/bash
#
# setup.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Copy the backend into src/ and patch the copy so it runs offline. The backend repo is only read.
source "$(cd "$(dirname "$0")" && pwd)/env.sh"

BACKEND="${BACKEND:-$W/../../../app.skyclerk.com/backend}"
[ -f "$BACKEND/main.go" ] || { echo "backend not found at $BACKEND; set BACKEND=<path>" >&2; exit 1; }

# A stopped server and a fresh binary, so the next start runs the new copy.
"$W/stop.sh" >/dev/null
rm -rf "$W/src" "$W/bin"
mkdir -p "$W/src" "$W/fonts"

# Secrets, caches and build output stay behind.
rsync -a --exclude '.env*' --exclude '/cache/' --exclude '/builds/' --exclude '/library/test/files/' "$BACKEND/" "$W/src/"
cp "$BACKEND/../fonts/Roboto-Bold.ttf" "$W/fonts/"
python3 -I "$W/patch.py" && echo "backend copied and patched in $W/src"
