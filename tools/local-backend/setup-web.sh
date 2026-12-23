#!/bin/bash
#
# setup-web.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Build the web app from the backend repo's frontend/ so the local server can serve it at its own address.
# The frontend repo is only read; the copy and its packages live in web-src/.
source "$(cd "$(dirname "$0")" && pwd)/env.sh"

FRONTEND="${FRONTEND:-$W/../../../app.skyclerk.com/frontend}"
[ -f "$FRONTEND/angular.json" ] || { echo "web app not found at $FRONTEND; set FRONTEND=<path>" >&2; exit 1; }

# The web app's Angular version builds on Node 16 and not on current Node.
NODE_VERSION=v16.20.2
if [ ! -x "$W/node16/bin/node" ]; then
  mkdir -p "$W/node16"
  curl -fsSL "https://nodejs.org/dist/$NODE_VERSION/node-$NODE_VERSION-darwin-arm64.tar.gz" | tar -xz --strip-components 1 -C "$W/node16" || exit 1
fi
export PATH="$W/node16/bin:$PATH"

mkdir -p "$W/web-src"
rsync -a --delete --exclude '/node_modules/' --exclude '/dist/' "$FRONTEND/" "$W/web-src/"
cd "$W/web-src" || exit 1
[ -d node_modules ] || npm ci --no-audit --no-fund >"$W/web-build.log" 2>&1 || { echo "npm ci failed; see $W/web-build.log" >&2; exit 1; }

# The development environment of the web app already points at this server's address.
rm -rf "$W/web"
node_modules/.bin/ng build --output-path "$W/web" >>"$W/web-build.log" 2>&1 || { echo "web build failed; see $W/web-build.log" >&2; exit 1; }

# start.sh registers this OAuth client, so the web app can sign in.
sed -n 's/.*client_id: *"\([^"]*\)".*/\1/p' src/environments/environment.ts | head -1 >"$W/web/.client_id"
echo "web app built in $W/web; restart the server (./stop.sh; ./start.sh) and open $BASE"
