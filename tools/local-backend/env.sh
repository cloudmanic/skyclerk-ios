#
# env.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Shared paths for the local backend scripts.
W="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PORT=9090
BASE="http://127.0.0.1:$PORT"
CLIENT_ID="abc123wootsmobile"
DB="$W/data/skyclerk.db"
PIDFILE="$W/data/server.pid"
LOG="$W/backend.log"
