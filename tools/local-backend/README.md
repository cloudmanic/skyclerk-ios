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
    ./setup-web.sh # build the web app; after a restart it is at http://127.0.0.1:9090
    ./set-billing.sh tester@example.com Expired          # Trial|Active|Delinquent|Expired
    ./set-billing.sh tester@example.com Active Apple     # optional None|Apple|Stripe

Needs Go, Python 3, ImageMagick (`magick`) and the backend checked out at `../app.skyclerk.com` beside this repo (or `BACKEND=<path to backend> ./setup.sh`). The backend repo is only read.

Then `make run SERVER=local` and `make uitest SERVER=local`.

## Web app and phone app together

After `./setup-web.sh` and a restart, the server also serves the web app at `http://127.0.0.1:9090`. Sign in there with the same users. The web app and the phone app then share one set of data.

`./setup-web.sh` needs the web app at `../app.skyclerk.com/frontend` (or `FRONTEND=<path>`). It downloads Node 16 into `node16/`, because the web app does not build on current Node.

`./reset.sh` makes the phone app's saved session invalid. Start the app once with `SIMCTL_CHILD_SKYCLERK_RESET=1 SKYCLERK_EMAIL=tester@example.com SKYCLERK_PASSWORD=local-test-pass-1 make run SERVER=local` to sign in again.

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
8. The web app is served from `web/`, not from a fixed server folder.

The server starts with an empty environment and a sandbox that blocks every connection off this Mac, so Stripe calls fail. The admin app does not run, so receipts stay Pending.
