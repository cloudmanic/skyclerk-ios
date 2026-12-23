#!/bin/bash
#
# testflight.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Archive the Release build and upload it to TestFlight. Signs in with the App Store Connect API key
# from 1Password, so it does not depend on Xcode's own Apple ID session.
set -euo pipefail
cd "$(dirname "$0")/.."

OUT="build/testflight"
ITEM="Apple Developer Account API Key (Cloudmanic Labs)"

# The key is written to a private temporary folder, because xcodebuild only takes it as a file.
export OP_SERVICE_ACCOUNT_TOKEN="$(jq -r .service_account_token ~/.config/1password.json)"
JSON="$(op item get "$ITEM" --vault Autumn --format json)"
KEY_ID="$(jq -r '.fields[] | select(.label=="username") | .value' <<<"$JSON")"
ISSUER="$(jq -r '.fields[] | select(.label=="Issuer ID") | .value' <<<"$JSON")"
KEY_DIR="$(mktemp -d)"; chmod 700 "$KEY_DIR"; trap 'rm -rf "$KEY_DIR"' EXIT
KEY="$KEY_DIR/AuthKey_$KEY_ID.p8"
op read "op://Autumn/$(jq -r .id <<<"$JSON")/$(jq -r '.files[0].name' <<<"$JSON")" >"$KEY"; chmod 600 "$KEY"
AUTH=(-allowProvisioningUpdates -authenticationKeyPath "$KEY" -authenticationKeyID "$KEY_ID" -authenticationKeyIssuerID "$ISSUER")

rm -rf "$OUT"; mkdir -p "$OUT"
echo "Archiving..."
xcodebuild -project Skyclerk.xcodeproj -scheme Skyclerk -configuration Release -destination 'generic/platform=iOS' \
  -archivePath "$OUT/Skyclerk.xcarchive" -derivedDataPath build/archive "${AUTH[@]}" archive >"$OUT/archive.log" 2>&1 \
  || { grep -E "error:" "$OUT/archive.log" >&2; exit 1; }

# App Store Connect raises the build number by itself when this one is taken.
echo "Uploading..."
xcodebuild -exportArchive -archivePath "$OUT/Skyclerk.xcarchive" -exportOptionsPlist scripts/ExportOptions.plist \
  -exportPath "$OUT/export" "${AUTH[@]}" >"$OUT/export.log" 2>&1 \
  || { grep -E "error:" "$OUT/export.log" | cut -c1-900 >&2; exit 1; }
echo "Uploaded. The build shows in TestFlight after Apple has processed it."
