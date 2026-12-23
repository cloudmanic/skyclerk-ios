#!/bin/bash
#
# reset.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Wipe the database and stored files, then start and re-seed.
source "$(cd "$(dirname "$0")" && pwd)/env.sh"

"$W/stop.sh"
rm -rf "$W/data" "$W/cache" "$W/store"
: >"$LOG"
"$W/start.sh" && python3 -I "$W/seed.py"
