# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## ⚠️ THIS REPO IS PUBLIC AND OPEN SOURCE

Everyone on the internet can read every file, every commit, every branch, and every pull request and comment here. A push cannot be taken back: assume it is copied the moment it lands.

Never put any of these in code, comments, tests, docs, commit messages or pull requests:

- Secrets: API keys, tokens, passwords, client secrets, signing keys, provisioning files. Real values go in the gitignored `Skyclerk/App/Secrets.swift` or in 1Password.
- Customer or user data: real names, emails, account ids, ledger data, receipts, or screenshots that show them. Use made-up data such as `tester@example.com`.
- Private business details: revenue, customer counts, internal plans, server names, incident details, or weak points of the backend.
- Personal details of anyone on the team.

Before every commit and push, read the diff with a stranger in mind. If unsure about a line, leave it out and ask.

## What this is

Native SwiftUI app (iOS 18+, Swift 6) for Skyclerk bookkeeping. One universal app: iPhone, iPad and foldables, every orientation, iPad multitasking, light and dark. The layout follows the window's width, never the device. The backend is the Go API in `../app.skyclerk.com/backend`; read its controllers for the exact shape of a request or response.

The app has its own look: a printed paper form marked up by hand. Each screen opens with a dark slate hero and a heavy serif headline, the page below is paper with thin rules, one thing is highlighted in yellow and one is circled or noted in blue pen. It is built only from the pieces in `Skyclerk/DesignSystem`; `make gallery` shows them all.

Read `docs/ARCHITECTURE.md` before changing code: it shows the layout classes, how to add a route or a sheet, every component with an example, the overlays, the shared actions, and the rules of the look.

## Commands

```bash
make help        # All targets
make typecheck   # Fastest check, no simulator
make build       # Generate the project and build for the simulator
make demo        # Run on built-in sample data, no network
make gallery     # Run the component gallery
make run SERVER=local   # Run against http://127.0.0.1:9090
make test        # Unit tests; ONLY=SkyclerkTests/ShellTests for one suite
make uitest      # UI tests on sample data; SERVER=local for the local server
make testflight  # Archive the Release build and upload it to TestFlight
scripts/shot.sh phone /tmp/a.png ledger dark   # Picture of a screen: phone, duo or pad
```

- **Run everything that builds or uses a simulator through `scripts/with-sim.sh`**, for example `scripts/with-sim.sh make test`. It makes parallel checkouts take turns. `make typecheck` needs no lock, and `scripts/shot.sh` takes it itself.
- Pick a simulator with `SIMULATOR=<name>` or `SIMULATOR_ID=<UDID>`; the default is one named `Skyclerk-Main`.
- `make run` without `SERVER` talks to production, with real data.
- The local server lives in `tools/local-backend` (`./start.sh`, `./reset.sh`). Test only against it, never against production.
- Editor diagnostics are often wrong here. Trust `make typecheck` or `make build`.

## Project setup

- `project.yml` is the source of truth. The `.xcodeproj` and the `Info*.plist` files are generated and not committed.
- `Skyclerk/App/Secrets.swift` is gitignored; `Secrets.example.swift` is the template. A new secret goes in both.
- No third-party packages.

## Rules

- Strict concurrency, no `nonisolated(unsafe)`. Shared state is `@Observable @MainActor` and reached through `AppModel`.
- Swift names are camelCase; request and response keys are mapped in `CodingKeys`. The backend reads keys case-sensitively and treats a wrong one as empty, so cover new requests in `RequestTests`.
- Categories are sent with type "1" (expense) or "2" (income). Anything else corrupts them.
- Never log tokens, headers, queries or bodies.
- Every function has a doc comment. Comments say why, briefly, and never tell history.
- Every file starts with the project header.
- Screens use `Screen` and the design system's components. No system `List`, `Form`, navigation bar, tab view, `.sheet` or `.alert`, and no colours, fonts or sizes of their own.
- Check a changed screen at all three widths (`phone`, `duo`, `pad` and iPad landscape), light and dark, before calling it done.
- The main action sits low on the screen. Nothing is reachable only by a long press, double tap or swipe.
