#!/bin/bash
#
# set-billing.sh
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Flip billing state for every account a user belongs to (paywall testing).
source "$(cd "$(dirname "$0")" && pwd)/env.sh"

usage() { echo "usage: set-billing.sh <email> <Trial|Active|Delinquent|Expired> [None|Apple|Stripe]" >&2; exit 1; }

EMAIL="$1"; STATUS="$2"; PROC="${3:-}"
# The email goes into SQL, so only plain address characters are allowed.
[[ "$EMAIL" =~ ^[A-Za-z0-9._+-]+@[A-Za-z0-9.-]+$ ]] || usage
case "$STATUS" in
  Trial) EXPIRE="datetime('now','+15 days')" ;;
  Expired) EXPIRE="datetime('now','-1 day')" ;;
  Active|Delinquent) EXPIRE="trial_expire" ;;
  *) usage ;;
esac
case "$PROC" in
  "") SET_PROC="payment_processor" ;;
  None) SET_PROC="'None'" ;;
  Apple) SET_PROC="'Apple In-App'" ;;
  Stripe) SET_PROC="'Stripe'" ;;
  *) usage ;;
esac

WHERE="id IN (SELECT a.billing_id FROM accounts a JOIN acct_to_users au ON au.account_id = a.id JOIN users u ON u.id = au.user_id WHERE u.email = '$EMAIL')"
N=$(/usr/bin/sqlite3 "$DB" ".timeout 5000" "UPDATE billings SET status='$STATUS', payment_processor=$SET_PROC, trial_expire=$EXPIRE, updated_at=datetime('now') WHERE $WHERE; SELECT changes();")
[ "$N" != "0" ] || { echo "no billing row for $EMAIL" >&2; exit 1; }
/usr/bin/sqlite3 -header -column "$DB" "SELECT id, status, payment_processor, trial_expire FROM billings WHERE $WHERE;"
