# Local test server

A copy of the Skyclerk backend that runs on this Mac only. Use it for all app testing; never test against production.

| | |
|---|---|
| Base URL | `http://127.0.0.1:9090` |
| OAuth client id | `abc123wootsmobile` |
| User with data | `tester@example.com` / `local-test-pass-1` |
| Empty user | `empty@example.com` / `local-test-pass-1` |
| Turnstile token | `local-test-token` |

## Run

    ./start.sh     # first run copies and patches the backend; safe to repeat
    ./stop.sh
    ./reset.sh     # wipes the database and files, restarts, seeds again
    ./setup.sh     # copy the backend again after it changed
    ./set-billing.sh tester@example.com Expired          # Trial|Active|Delinquent|Expired
    ./set-billing.sh tester@example.com Active Apple     # optional None|Apple|Stripe

Needs Go, Python 3, ImageMagick (`magick`) and the backend checked out at `../app.skyclerk.com` beside this repo (or `BACKEND=<path to backend> ./setup.sh`). The backend repo is only read.

Then `make run SERVER=local` and `make uitest SERVER=local`.

## Seed data

- "Rebuild Test Co": 32 entries (two pages) over about three months; 4 labels; entries with 1, 2 and 4 attachments, one of them a PDF; 2 entries with a location; 3 pending Snap!Clerk receipts.
- "Second Account LLC": 3 entries.
- `empty@example.com`: no entries or contacts.
- Dates count back from the day of seeding.

## How it differs from production

`patch.py` changes the copy in `src/` only:

1. No cron jobs.
2. Listens on 127.0.0.1, plain http.
3. Files live in `store/` and are served at `/local-files/...`; the links expire after 5 minutes, like production.
4. The security check accepts only `local-test-token`.
5. Email, Slack and Sendy do nothing.
6. Contacts always get an initials avatar; Gravatar is not asked.
7. PDF thumbnails come from macOS `sips`.

The server starts with an empty environment and a sandbox that blocks every connection off this Mac, so Stripe calls fail. No web app runs, so receipts stay Pending.
