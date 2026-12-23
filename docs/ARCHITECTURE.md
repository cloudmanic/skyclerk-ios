# Architecture

One `AppModel` owns everything shared. Screens read it with `@Environment(AppModel.self) private var app` and take no other dependencies.

| Folder | Holds |
|---|---|
| `Skyclerk/App` | `AppModel` and its actions, `Router`, `EntryDraft`, root view, launch options |
| `Skyclerk/Core` | API client and endpoints, models, session, stores, purchases, ping, analytics, photos, location, sample data |
| `Skyclerk/DesignSystem` | Colors, gradients, metrics, shared components, Ionic look-alike overlays, gallery |
| `Skyclerk/Features` | One file per screen, plus private helper views |

## Add or open a route

1. Add a case to `Route` in `App/Router.swift` and its view to `Route.screen` in `App/RootView.swift`.
2. Open with `app.router.push(.ledgerDetail(id: 4))`, leave with `app.router.back()` or `popToRoot()`.

`router.root` is `.signedOut`, `.home` or `.paywall`; the actions below change it. There is no navigation bar and no swipe back: every pushed screen has a `BackFooter`. Open the add screens with `app.addEntry(.income)`, which also starts a fresh `app.draft`.

## Call the API

`app.api` has one async throwing method per call (`Core/Services/SkyclerkAPI+*.swift`). It adds the active account and the analytics event.

```swift
do { labels = try await app.api.labels() }
catch { await app.overlays.message("Oops!", error.userMessage) }
```

`error.userMessage` is never empty. For the "Ledger Errors" alert use `(error as? APIError)?.bulletedMessage`. A new call needs an `Endpoint` in `Core/Networking`, a method in `SkyclerkAPI`, and a line in `RequestTests`. The server reads keys case-sensitively and ignores wrong ones silently.

## Alerts, toasts, loading, date picker

All on `app.overlays`; each call returns the answer, or nil when the user backs out.

```swift
await overlays.message("Title", "Text", button: "Ok")
if await overlays.confirm("Title", "Text", cancel: "No", confirm: "Yes") { … }
let texts = await overlays.prompt("Ledger Note", fields: [AlertField(placeholder: "…", text: note)], confirm: "Add Note")
let id = await overlays.pickOne("Categories", options: items.map { PickerOption(value: $0.id, label: $0.name) }, selected: current)
let ids = await overlays.pickMany("Labels", options: options, selected: chosen)
let file = try await overlays.withLoading("Uploading Image...") { try await app.api.uploadFile(image) }
if let day = await overlays.pickDate(app.draft.date) { app.draft.setDay(day) }
overlays.toast("Saved.")          // 2 seconds; pass duration: for others
```

Photos: `.photoSource(isPresented: $asks) { image in … }` shows the system sheet and returns an upload-ready `UploadImage`.

## Session, account and shared data

- `app.session`: token, user id, `accountID`, email. Only `AppModel` writes it.
- `app.user`, `app.accounts`, `app.activeAccount`, `app.hasSeveralAccounts`.
- `app.ledger`: `entries`, `profitAndLoss`, `canLoadMore`, `loadMore()`. The Ledger and Search tabs share it. `app.receipts` is the same for Snap!Clerk.
- `app.home`: selected tab, header mode, search text.
- `app.draft`: the entry being added. Change `draft.labels` only when the user saves the Labels screen.
- `app.purchases`: `prices`, `buy(_:)`, `restore()`. `app.location.current()`: position or nil.

## Actions that reload

Call these instead of reloading by hand.

| Action | What it does |
|---|---|
| `logIn`, `register`, `logOut` | Switch flow; the first two throw. After a failed `register` call `challenge.reset()` |
| `forgetSession()` | Login and Register call it when they open |
| `ledgerEntryCreated()`, `ledgerEntryDeleted()` | Back to Home, clear filter and search, reload, toast |
| `submitReceipt(_:)` | Back to Home, "Uploading..." row, toast, upload, reload |
| `openLedgerTab()`, `filterLedger(_:)`, `runSearch()` | Set the query and reload |
| `reloadLists()` | Pull to refresh |
| `switchAccount(to:)`, `accountRenamed(_:)` | Account changes |
| `leavePaywall()` | Back from either paywall. Only offer it when `Billing.isTrial` |

Closing an account always ends in `logOut()`, even when others remain. The ping runs every 10 seconds while the app is active and is the only thing that signs a user out or forces the paywall, and it forces the paywall only on accounts without a payment processor.

## Look

- Colors `Palette`, gradients `ButtonGradient`, sizes `Metrics`, animation `IonicMotion`. Text: `.ionicFont(16, .semibold)`; `tight: true` adds the hybrid's -0.03em. Pick images as `Image(.tags)`.
- Small offsets on texts and pictures (0.34 pt is one pixel) line them up with the hybrid, because browsers place text slightly lower than iOS.
- `FormPage(background:) { … } footer: { BackFooter { … } }`, `FormCard`, `FormTitle`, `FormField`, `FormTextField`, `PickerField`, `DateField`, `TileButton`, `GrayIconButton`, `LoadMoreButton`, `HomeHeader`, `FooterBar`, `LedgerColumnHeader`, `AccountNameHeader`.
- Buttons: `GradientButtonStyle` (big, bordered) and `SmallButtonStyle` (footer, Logout, Delete).
- `.darkTextShadow()`, `.lightTextShadow()`, `.insetShadow(…)`, `.pageBackground(…)`.

`make gallery` shows them all. Measurements in the code are for the 402 x 874 iPhone 17 Pro.

## Build, run, test

```bash
xcrun simctl create "Skyclerk-Home" "iPhone 17 Pro"   # one simulator per worktree
make typecheck                                        # fastest check
make demo SIMULATOR=Skyclerk-Home                     # signed in to sample data, no network
make run SIMULATOR=Skyclerk-Home SERVER=local         # http://127.0.0.1:9090
make screenshot SIMULATOR=Skyclerk-Home SHOT=/tmp/home.png
make test ; make uitest ; make uitest SERVER=local
make test ONLY=SkyclerkTests/StoreTests
```

`SIMULATOR_ID=<UDID>` works in place of the name. `make run` without `SERVER` uses production, with real data. Run `make generate` after adding files if you build from Xcode. In a new worktree, `Secrets.swift` is copied from the main checkout.

### Launch options

Debug builds read these from the environment; Release builds ignore them (`App/LaunchOptions.swift`). Debug builds also allow plain http on the local network.

| Variable | Effect |
|---|---|
| `SKYCLERK_SERVER_URL`, `SKYCLERK_CLIENT_ID` | Another server and its OAuth client. Each server has its own saved session |
| `SKYCLERK_TURNSTILE_TOKEN` | Skips the security-check widget and sends this token |
| `SKYCLERK_EMAIL`, `SKYCLERK_PASSWORD` | Signs in at launch |
| `SKYCLERK_RESET=1` | Forgets the saved session |
| `SKYCLERK_DEMO_BILLING=Expired/None` | Subscription status and payment processor of the sample account |
| `SKYCLERK_DEMO_HOLD=GET /oauth/me` | Makes the sample server answer this request only after ten seconds |
| `SKYCLERK_SHOW_LINKS=1` | Shows the address of an outside page instead of opening it |
| `SKYCLERK_SCREEN` | Opens `add-income`, `add-expense`, `labels`, `upload-receipt` or `ledger/<id>` at launch |
| `SKYCLERK_DEMO=1`, `SKYCLERK_SIGNED_OUT=1`, `SKYCLERK_GALLERY=1` | Sample data, starting on the intro, the gallery |

`SERVER=local` sets the URL, the client id `abc123wootsmobile` and the token `local-test-token`; `SERVER=http://host:port` works too, and `CLIENT_ID=` and `TURNSTILE_TOKEN=` override the rest. `SKYCLERK_EMAIL` and `SKYCLERK_PASSWORD` in your shell are passed on. Without the token the widget runs with the site key the server returns, on a page that claims that server's address.

### Tests

Unit tests use `Make.app(StubTransport…)`. UI tests subclass `SkyclerkUITestCase`: `try launch(signedIn: true)`, `element("identifier")`, `scrollTo(_:)`, `attachScreenshot("Name")`. They run on sample data unless `SERVER` is given; then `launch(signedIn: true)` needs the email and password above.

The local server is in `tools/local-backend`: `./start.sh` runs it and `./reset.sh` gives it fresh sample data (see its README). `make uitest SERVER=local` signs in as its seeded user `tester@example.com`; tests that write make their own users, and only on this Mac.

The billing tests set a user's subscription with `tools/local-backend/set-billing.sh`. For another server, `BILLING_SCRIPT=<path>` names a script called with `<email> <status> <None|Apple|Stripe>`; without one they skip.

`make shots SHOTS=/tmp/shots` saves every picture the last run attached as `<name>.png`. Give each `attachScreenshot` its own name, or one overwrites the other.

The purchase test skips itself on the run that first installs the app on a simulator, because iOS then still answers from the real App Store. Run `make test` again to include it.
