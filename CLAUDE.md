# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Native SwiftUI iOS app (iOS 18+, Swift 6, iPhone portrait only) for Skyclerk bookkeeping. It is a rewrite of the Ionic app in `../skyclerk-mobile`, and the UI is meant to match that app closely. The backend is the Go API in `../app.skyclerk.com/backend`; read its controllers when you need the exact shape of a request or response.

## Commands

```bash
make typecheck      # Fastest check: type-checks every Swift file, no full build
make build          # xcodegen generate + simulator build (prints the last 20 lines)
make build-quiet    # Same build, but only errors, warnings and the result
make run            # Build, install and launch on the simulator
make logs           # Stream the app's logs from the booted simulator
make lint           # Type-check with warnings as errors (always exits 0, so read the output)
```

There is no test target.

SourceKit/editor diagnostics are often wrong here. Trust `make typecheck` or `make build`.

## Project setup

- `project.yml` is the source of truth for the Xcode project and for `Info.plist` values. Edit it, not the `.xcodeproj` or `Info.plist`; `xcodegen generate` rewrites both.
- `Skyclerk.xcodeproj/project.pbxproj` is committed (the README says otherwise). After adding, renaming or removing a Swift file, run `make generate` and commit the project change with it.
- The app does not compile without the gitignored `Skyclerk/Services/Secrets.swift`. Create it with `cp Secrets.example.swift Skyclerk/Services/Secrets.swift`. A new secret goes in both files and is exposed through `AppEnvironment` in `Environment.swift`.
- The server URL is hardcoded to production (`https://app.skyclerk.com`) in `Environment.swift`, so running the app reads and writes real data.

## Architecture

**Root switch.** `SkyclerkApp` shows `HomeView` or `IntroView` based on `AuthService.shared.isAuthenticated`. Logging in or out means changing that flag, not navigating.

**Session state lives in `UserDefaults`**: `access_token`, `account_id`, `user_id`, `user_email`. `APIService` reads the token and account ID on every request. Switching accounts therefore means writing `account_id` and reloading the data, as `HomeView` does.

**Request path.** View → singleton resource service (`LedgerService.shared`, etc.) → `APIService.shared`. Resource services build URLs with `APIService.shared.accountURL("ledger")`, which gives `/api/v3/{accountId}/ledger`. `/oauth/token`, `/oauth/me` and `/register` are not account-scoped. `/oauth/token` returns no account ID, so login also calls `/oauth/me` and uses the first account.

**Pagination** comes from the `X-Last-Page` response header. Use `getPaginated`, not `get`, for paged lists.

**Views own their screen state** in `@State` and call services with async/await; there is no view-model layer. Pickers in `Views/Components` are sheets that hand the choice back through a closure or binding.

**Concurrency.** Services that publish state are `@MainActor ObservableObject`. The others are plain classes with `nonisolated(unsafe) static let shared`.

## JSON conventions

- The API uses snake_case keys. Model properties are PascalCase and need a `CodingKeys` enum to map them.
- Request bodies need the exact snake_case key too. The backend reads many of them with `gjson.Get`, which is case-sensitive, so a wrong key is silently read as empty. Some comments in `APIService.swift` and `MeService.swift` say the API uses PascalCase; they are wrong.
- Some names differ from the JSON to avoid type clashes: `LedgerLabel` (SwiftUI has `Label`), `LedgerDate`, `LedgerContact`, `LedgerCategory`, `categoryType` and `fileType`.
- Dates arrive as ISO 8601 with or without fractional seconds. Parsing must handle both.

## Not finished

- `PaywallView` purchase buttons are placeholders; StoreKit is not integrated.
- `PingService` (subscription status polling) exists, but nothing calls `startPinging()` and no view observes `shouldShowPaywall`.

## Styling

Use the `Color.app*` palette, `Color(hex:)`, `.appBackground()`, `.darkToolbar()` and the currency/date helpers in `Utilities/Extensions.swift` instead of new inline versions.
