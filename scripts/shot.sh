#!/bin/bash
#
# shot.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Builds the app, starts it on sample data on one device and saves a picture of the screen.
# Holds the simulator lock for the whole run, so parallel checkouts take turns.
#
# Usage: scripts/shot.sh <phone|duo|pad> <out.png> [screen] [light|dark]
#   screen is a SKYCLERK_SCREEN value, e.g. ledger or add-income. Leave it out for the first screen.
#   SIGNED_OUT=1 starts on the intro. WAIT=<seconds> changes how long the app gets to settle (default 4).
#   GALLERY=<page> opens the component gallery on that page (GALLERY=1 for its first page).
#   SKIP_BUILD=1 reuses the last build, for a series of pictures of the same code.
#   Any SKYCLERK_* variable in the shell is handed to the app, e.g. SKYCLERK_DEMO_BILLING=Expired/None.

set -euo pipefail

if [ -z "${SKYCLERK_SIM_LOCKED:-}" ]; then
  SKYCLERK_SIM_LOCKED=1 exec "$(dirname "$0")/with-sim.sh" "$0" "$@"
fi

device="${1:?phone, duo or pad}"
out="${2:?path of the picture}"
screen="${3:-}"
look="${4:-light}"

case "$device" in
  phone) name="Skyclerk-Main"; type="iPhone 17 Pro" ;;
  duo)   name="Skyclerk-Duo";  type="iPhone Duo" ;;
  pad)   name="Skyclerk-Pad";  type="iPad Pro 11-inch (M5)" ;;
  *) echo "Unknown device '$device'. Use phone, duo or pad."; exit 1 ;;
esac

# Prints the id of the simulator with this exact name, or nothing.
sim_id() {
  xcrun simctl list devices available | grep -F "    $1 (" | head -1 | grep -oE '[0-9A-F]{8}-[0-9A-F-]{27}' || true
}

id="$(sim_id "$name")"
if [ -z "$id" ]; then
  id="$(xcrun simctl create "$name" "$type")"
fi

# Only one of the app's simulators stays up, to save memory. Other projects' simulators are left alone.
for other in Skyclerk-Main Skyclerk-Duo Skyclerk-Pad; do
  if [ "$other" != "$name" ]; then
    other_id="$(sim_id "$other")"
    if [ -n "$other_id" ]; then xcrun simctl shutdown "$other_id" 2>/dev/null || true; fi
  fi
done

cd "$(dirname "$0")/.."
if [ -z "${SKIP_BUILD:-}" ]; then make build SIMULATOR_ID="$id"; fi

xcrun simctl boot "$id" 2>/dev/null || true
xcrun simctl bootstatus "$id" >/dev/null
xcrun simctl ui "$id" appearance "$look"

export SIMCTL_CHILD_SKYCLERK_DEMO=1
if [ -n "$screen" ]; then export SIMCTL_CHILD_SKYCLERK_SCREEN="$screen"; fi
if [ -n "${SIGNED_OUT:-}" ]; then export SIMCTL_CHILD_SKYCLERK_SIGNED_OUT=1; fi
if [ -n "${GALLERY:-}" ]; then export SIMCTL_CHILD_SKYCLERK_GALLERY="$GALLERY"; fi
while IFS='=' read -r key value; do
  case "$key" in SKYCLERK_SIM_LOCKED) ;; SKYCLERK_*) export "SIMCTL_CHILD_$key=$value" ;; esac
done < <(env)

make --no-print-directory launch SIMULATOR_ID="$id" >/dev/null
sleep "${WAIT:-4}"
mkdir -p "$(dirname "$out")"
if [ "$device" = "duo" ]; then
  # The Duo has two screens and starts closed, so the picture is of the cover screen.
  xcrun simctl io "$id" screenshot --display=1 "$out" >/dev/null 2>&1
else
  xcrun simctl io "$id" screenshot "$out" >/dev/null 2>&1
fi
echo "Saved $out"
