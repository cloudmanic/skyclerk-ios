#!/bin/bash
#
# with-sim.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Runs a command while holding the one lock for simulator work on this Mac.
# Several simulator builds or test runs at once exhaust its memory, so every checkout shares this lock.
#
# Usage: scripts/with-sim.sh make test

exec lockf -k "${TMPDIR:-/tmp}/skyclerk-sim.lock" "$@"
