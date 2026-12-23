#!/bin/bash
#
# stop.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Stop the server this directory started, and nothing else.
source "$(cd "$(dirname "$0")" && pwd)/env.sh"

[ -f "$PIDFILE" ] || { echo "not running"; exit 0; }
PID="$(cat "$PIDFILE")"
# Guard against a recycled pid.
if ps -p "$PID" -o command= | grep -q skyclerk-local; then
  kill "$PID"
  for _ in $(seq 1 25); do kill -0 "$PID" 2>/dev/null || break; sleep 0.2; done
  echo "stopped"
else
  echo "not running"
fi
rm -f "$PIDFILE"
