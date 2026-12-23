#!/bin/bash
#
# start.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Start the local backend detached. Safe to run repeatedly.
source "$(cd "$(dirname "$0")" && pwd)/env.sh"

# Already ours and running: nothing to do.
if [ -f "$PIDFILE" ] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null && lsof -a -p "$(cat "$PIDFILE")" -iTCP:$PORT -sTCP:LISTEN >/dev/null 2>&1; then
  echo "$BASE"; exit 0
fi

# Someone else owns the port: report it, never kill it.
if lsof -nP -iTCP:$PORT -sTCP:LISTEN >/dev/null 2>&1; then
  echo "port $PORT is taken by another process; not starting" >&2
  lsof -nP -iTCP:$PORT -sTCP:LISTEN >&2
  exit 1
fi

# First run on this Mac: fetch and patch the backend.
[ -d "$W/src" ] || "$W/setup.sh" || exit 1

mkdir -p "$W/data" "$W/cache/tmp" "$W/store" "$W/bin"
[ -x "$W/bin/skyclerk-local" ] || (cd "$W/src" && CGO_ENABLED=1 go build -o "$W/bin/skyclerk-local" .) || exit 1

# Clean environment (no real secrets can leak in), own session so it outlives the caller,
# and a sandbox that refuses every non-loopback connection.
cd "$W" || exit 1
nohup perl -MPOSIX -e 'POSIX::setsid(); exec @ARGV' \
  env -i PATH=/usr/bin:/bin HOME="$W/data" TMPDIR="$W/cache/tmp" \
  APP_ENV=local HTTP_PORT=$PORT HTTP_LOG_REQUESTS=true TRIAL_DAY_COUNT=15 \
  SITE_URL="$BASE" SITE_DOMAIN=127.0.0.1 APP_URL="$BASE" LOCAL_IP=127.0.0.1 \
  DB_PATH="$DB" CACHE_DIR="$W/cache" STORE_DIR="$W/store" FONT_PATH="$W/fonts" \
  OBJECT_BASE_URL="$BASE/local-files" MAIL_DRIVER=none WEB_DIR="$W/web" \
  ENCRYPTION_KEY=local-only-encryption-key-32char STRIPE_SECRET_KEY=sk_test_local_dummy \
  TURNSTILE_SITE_KEY=1x00000000000000000000AA TURNSTILE_SECRET_KEY=local-dummy \
  /usr/bin/sandbox-exec -p '(version 1)(allow default)(deny network-outbound (remote ip "*:*"))(allow network-outbound (remote ip "localhost:*"))' \
  "$W/bin/skyclerk-local" >>"$LOG" 2>&1 </dev/null &
echo $! >"$PIDFILE"

# Wait for it to answer.
for _ in $(seq 1 50); do
  if curl -sf -o /dev/null "$BASE/registration-config"; then
    # The hybrid app's dev OAuth client.
    /usr/bin/sqlite3 "$DB" ".timeout 5000" "INSERT INTO applications (created_at, updated_at, name, client_id, secret, grant_type) SELECT datetime('now'), datetime('now'), 'Local Mobile', '$CLIENT_ID', 'local', 'password' WHERE NOT EXISTS (SELECT 1 FROM applications WHERE client_id = '$CLIENT_ID');"
    # The web app's OAuth client, when setup-web.sh has built the web app.
    WEB_CLIENT="$(cat "$W/web/.client_id" 2>/dev/null)"
    if [[ "$WEB_CLIENT" =~ ^[A-Za-z0-9]+$ ]]; then
      /usr/bin/sqlite3 "$DB" ".timeout 5000" "INSERT INTO applications (created_at, updated_at, name, client_id, secret, grant_type) SELECT datetime('now'), datetime('now'), 'Local Web', '$WEB_CLIENT', 'local', 'password' WHERE NOT EXISTS (SELECT 1 FROM applications WHERE client_id = '$WEB_CLIENT');"
    fi
    echo "$BASE"; exit 0
  fi
  sleep 0.2
done
echo "server did not come up; see $LOG" >&2
exit 1
