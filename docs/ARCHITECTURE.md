# Architecture

One `AppModel` owns everything shared. Screens read it with `@Environment(AppModel.self) private var app` and take no other dependencies.

| Folder | Holds |
|---|---|
| `Skyclerk/App` | `AppModel` and its actions, `Router`, `LayoutClass`, `LaunchOptions`, `EntryDraft`, root view |
| `Skyclerk/Core` | API client and endpoints, models, session, stores, purchases, ping, photos, location, sample data |
| `Skyclerk/DesignSystem` | `Theme`, `Typography`, `Metrics`, `Motion`, components, charts, overlays, gallery |
| `Skyclerk/Features/Shell` | Bottom bar, sidebar, sheets, the Add chooser, and `Screens.swift`, which maps routes to screens |
| `Skyclerk/Features/<Area>` | One file per screen: `Dashboard`, `Ledger`, `SnapClerk`, `More`, `Auth`, `Paywall` |

A screen that is not built yet is a placeholder in its final file. Build a screen by replacing that file's body; the router and `Screens.swift` already point at it.

## Layout classes

The window's width decides the layout, never the device. Read it with `@Environment(\.layoutClass) private var layout`.

| Class | Width | Shell | Seen on |
|---|---|---|---|
| `.compact` | under 600 | bottom bar, one column | iPhone, closed Duo (466), iPad Slide Over |
| `.medium` | 600 to 899 | bottom bar, side hero or two columns | open Duo, iPad portrait, iPad split |
| `.wide` | 900 and up | sidebar, side hero or two columns | iPad landscape |

`layout.usesSidebar`, `layout.columns` (1 or 2). Most screens only need `Columns { … }`, which stacks on compact and sits side by side otherwise. Check every screen at 402, 466, 834 and 1194 points wide, light and dark.

## The screen scaffold

Every screen is a `Screen`. It draws the dark hero with the headline, scrolls the page under it, caps its width, and keeps the bottom buttons above the bar and the keyboard.

```swift
struct ContactsScreen: View {
    var body: some View {
        Screen("Contacts", headline: "Who you deal with.", trailing: "42 people") {
            SearchField(text: $search)          // the hero: sits on the slate, under the headline
        } content: {
            RowGroup { … }                       // the page: paper
        } bottom: {
            Button("New contact") { app.router.push(.newContact) }.buttonStyle(.pill(.main, size: .big))
        }
    }
}
```

- `title` is the plain name: VoiceOver and the tests read it (identifier `screen-title`). `headline:` is the sentence the eye reads in its place. `trailing:` is the quiet word at the top right.
- `hero:`, `content:` and `bottom:` are each optional. Leave `hero:` out when the headline is all the hero needs, and `bottom:` out when the screen has no action of its own.
- `tone: .sun` makes the hero highlighter yellow (Snap!Clerk). Inside a hero the environment's `surface` is `.hero` or `.sun`, and components take their colours from it; text you add there uses `Theme.heroInk` or `surface.ink`, not `Theme.ink`.
- `placement: .side` stands the hero in a column on the left on medium and wide windows, where it stays while the page scrolls.
- `width`: `.form` (560), `.regular` (760), `.wide` (1120, for `Columns`).
- `scrolls: false` when the content scrolls itself. `hidesHeadline: true` when the hero brings its own headline, as the Dashboard does. `showsKeys: false` hides the bottom buttons while they have nothing to do.
- **The business name is at the top left of a place's first screen.** With several accounts it is a button that opens the switcher (identifier `account-switcher`), otherwise plain text (`account-name`). On a wide window the sidebar has it instead. The shell provides it as `\.switchAccount`.
- **Back is a link at the top left of the hero.** A pushed screen gets Back (identifier `back`) and a sheet gets Cancel or Close (identifier `close`) without any code. The swipe from the left edge works too. Never add another back control.
- The bottom bar shows on a place's first screen only. Buttons in `bottom:` there are kept clear of the raised Add dot.
- Signed-out screens use `AuthLayout("Sign in", headline: "Welcome back.") { fields } bottom: { buttons }`.

## Routes, places and sheets

`app.router` holds the flow (`.signedOut`, `.home`, `.paywall`), the place (`.dashboard`, `.ledger`, `.snapClerk`, `.more`), one stack per place, and one sheet.

```swift
app.router.open(.ledger)                  // go to a place; again on the open place returns to its first screen
app.router.push(.contact(id: 4))          // on top of the current screen
app.router.push(.entry(id: 9), in: .ledger)
app.router.back() ; app.router.popToRoot()
app.openAddChooser() ; app.addEntry(.income) ; app.editEntry(id: 9) ; app.snapReceipt()   // sheets
app.router.dismissSheet()
```

Routes: `reports`, `incomeStatement`, `activity`, `entry(id:)`, `receipt(id:)`, `profile`, `password`, `accountSettings`, `users`, `contacts`, `contact(id:)`, `newContact`, `categoriesAndLabels`, `billing`, `support`, `paywall`, `login`, `register`, `forgotPassword`. Sheets: `addChooser`, `entryEditor(.add(kind))`, `entryEditor(.edit(id:))`, `ledgerFilter`, `snapReceipt`.

**Add a route:** a case in `Route` (`App/Router.swift`), its place in `Route.place` if it is not under More, its screen in `Route.screen` (`Features/Shell/Screens.swift`), and a name in `LaunchTarget` (`App/LaunchTarget.swift`) with a line in `ShellTests`.
**Add a sheet:** a case in `Sheet`, its screen in `Sheet.screen`, its height in `SheetHost` (`Features/Shell/HomeShell.swift`), a name in `LaunchTarget`. A form sets `app.sheetHasChanges` while it holds something unsaved, and back to false in `onDisappear`.
**Add a choice to the icon's menu** (long press on the Home Screen): an item under `UIApplicationShortcutItems` in `project.yml`, a case in `QuickAction` with the same type, and what it opens in `AppModel+QuickActions.swift`.

Sheets are drawn by the app, not the system, so overlays always sit above them. A sheet's content is a normal `Screen`. Only one sheet is open at a time: a sheet that needs a second screen shows it in place of its own content, with `.step { showsStep = false }` to give it a Back key.

## Components

`make gallery` shows every one in every state. Use them as they are; if one does not fit, change the component, not the screen.

**Pen and highlighter** (`Pen.swift`, `Figure.swift`)

```swift
Text("December").marked()                         // a swipe of highlighter behind it; .marked(Theme.blush) for another ink
Text("Year").looped(isChosen)                     // a pen loop around it
PenLoop() ; PenArrow(from: .topLeading, bend: .top, to: .bottomTrailing) ; PenUnderline(color: Theme.sun)
PenSign(.tick)                                    // tick, cross, wait, tally
HandNote("best month yet")                        // a short remark in handwriting
Figure("$2,176.12")                               // the one big number of a screen, on the highlighter, cents raised
FigureField(text: $draft.amountText)              // the same number while it is typed, in a hero
AddDot(size: 60)
```

**Buttons** (`Buttons.swift`)

```swift
Button("Save entry") { … }.buttonStyle(.pill(.main, size: .big))    // main, plain, danger · big, regular, small
Button { … } label: { Label("Add income", systemImage: "plus") }.buttonStyle(.pill())
IconButton("trash", label: "Delete", variant: .danger, size: .small) { … }   // label is for VoiceOver
Button { … } label: { Label("All categories", systemImage: "arrow.right") }.buttonStyle(.link)   // the arrow is drawn in pen
WordTabs(selection: $kind, segments: [Segment(0, "All"), Segment(1, "Income")])   // style: .marker, .loop, .bigLoop
LoadMoreButton(isLoading: store.isLoading) { … }
```

Big buttons fill the width and belong at the bottom of a screen; one main button per screen. `fills:` overrides the default. A main button is dark on paper and yellow on a slate hero.

**Sharing** (`ShareSheet.swift`)

```swift
ShareLink(item: table.file) { … }                 // a file the app writes itself
Button("PDF") { … }.shareSheet(file: $model.pdf)  // a file that is fetched first: the sheet opens once it is set
```

**Groups** (`Cards.swift`)

```swift
RowGroup("December", detail: "2026", tone: .current) { trailing } content: { rows }   // serif heading, firm rule, thin rules between rows
RowGroup("Settings") { rows }                     // no title gives rows only
RuledStack { fields }                             // thin rules between form lines, no heading
Slip { … }                                        // warm paper with a strip: notes, hints, things that need a second look
view.sheetBox()                                   // a one-off square sheet with a thin rule, e.g. around a picture
```

There are no cards. Sections stand directly on the paper under a `SectionLabel` or inside a `RowGroup`.

**Rows** (`Rows.swift`)

```swift
LedgerRow(name: "Acme Design", avatarURL: url, amount: -79, date: entry.date, meta: "Software", labels: ["Tax"], attachments: 1)
ListRow("Office Depot", subtitle: "Dec 15") { Avatar(name: "Office Depot") } trailing: { PenWord("Processed", .green) }
NavRow("Billing", subtitle: "Monthly plan", icon: "creditcard", value: "Active") { app.router.push(.billing) }
InfoRow("Category", "Sales") ; InfoRow("Label") { Tag("Client A") }
TotalsStrip([.init("came in", 100, sign: .none), .init("went out", 40, sign: .none), .init("made", 60, isHighlighted: true)])
ReceiptThumb(.reading)                            // plain, reading, unreadable
```

Wrap a `LedgerRow` or `ListRow` in `Button { … } label: { row }.buttonStyle(RowButtonStyle())` to make it open something.

**Marks** (`Marks.swift`)

```swift
SectionLabel("Where it went")
MoneyText(-14.75)                                 // "−$14.75"; income is green with a plus
PenWord("Pending", .blue) ; PenWord("Processed", .green, lands: true) ; PenWord("Rejected", .red)
Tag("Client A") ; LabelChip("3 new")
Avatar(name: "Acme Design", url: contact.avatarURL, size: .row)   // small, row, large; initials when there is no picture
SnapCounter(used: 3, limit: 100, period: "this month")
```

Money in a list is always a `MoneyText`.

**Fields** (`Inputs.swift`)

```swift
SearchField(text: $search) { Task { await app.filterLedger(kind: nil, search: search) } }
TextEntryField("Email address", text: $email, kind: .email, problem: form.problem(.email))   // text, name, email, password, newPassword, number
AmountField(text: $draft.amountText, kind: .expense)
NoteField(text: $note)
PickerRow("Category", value: draft.category?.name, placeholder: "Choose a category") { … }
DateRow(date: draft.date) { … }
ToggleRow("Weekly summary", detail: "Every Monday", isOn: $isOn) ; CheckboxRow("Tax Deductible", isOn: $isOn)
```

A field is a line of a form: its italic label in front, the value after it. A field's accessibility identifier is its label. Put fields in a `RuledStack` or a `RowGroup`.

**States** (`States.swift`)

```swift
EmptyState(icon: "book", title: "No entries yet", message: "…", actionTitle: "Add an entry") { app.addEntry(.income) }
LoadingState("Loading your ledger…")
ErrorState(error.userMessage) { Task { await reload() } }
```

**Charts** (`Charts/Charts.swift`)

```swift
MonthBars(months.map { .init($0.letter, $0.profit) }, note: "best month")   // gains up, losses down, one month circled in pen
CategoryBars([.init("Rent", 2400), .init("Software", 1243.70)])             // names on swipes; color: Theme.leaf for income
TrendLine(values)
```

**Layout**: `Columns { a ; b }` stacks on compact and sits side by side otherwise.

**Colour, type, motion**: `Theme.paper`, `.sheet`, `.panel`, `.ink`, `.ink2`, `.rule`, `.rule2`, `.pen`, `.sun`, `.green`, `.red`, `.blush`, `.leaf`, `.tag`, `.note`, and `.hero`, `.heroInk`, `.heroInk2`, `.heroPen` on a hero. Text is `Text("…").type(Typography.body)`. Serif: `display`, `title`, `headline`, `cardTitle`, `name`, `field`, `moneyBig`. Italic: `label`, `labelSmall`, `business`. Plain: `body`, `bodyStrong`, `small`, `meta`, `money`. Handwriting: `hand`, `handSmall`. Animate with `.motion(Motion.quick, value: x)` or `Motion.animate(Motion.sheet) { … }`, which respect Reduce Motion. `Haptics.success()`, `.warning()`, `.select()`.

## Overlays

All on `app.overlays`; each call returns the answer, or nil when the user backs out.

```swift
await overlays.message("Oops!", error.userMessage)
if await overlays.confirm("Delete entry?", "This entry will be gone for good.", confirm: "Delete", isDestructive: true) { … }
let texts = await overlays.prompt("Account name", fields: [AlertField(placeholder: "Account name", text: name)], confirm: "Update")
let id = await overlays.pickOne("Category", options: items.map { PickerOption(value: $0.id, label: $0.name) }, selected: current)
let ids = await overlays.pickMany("Labels", options: options, selected: chosen,
                                  addNew: AddNew("label") { name in await create(name) })   // nil when cancelled
let file = try await overlays.withLoading("Uploading image…") { try await app.api.uploadFile(image) }
if let day = await overlays.pickDate(draft.date) { draft.setDay(day) }
overlays.toast("Saved.")                          // 2 seconds; pass duration: for others
```

Pickers search when the list is long, and `addNew` offers to create what was typed. Photos: `.photoSource(isPresented: $asks) { image in … }` shows the system sheet and returns an upload-ready `UploadImage`.

## Call the API

`app.api` has one async throwing method per call (`Core/Services/SkyclerkAPI+*.swift`). It adds the active account and the analytics event.

```swift
do { labels = try await app.api.labels() }
catch { await app.overlays.message("Oops!", error.userMessage) }
```

`error.userMessage` is never empty. A new call needs an `Endpoint` in `Core/Networking`, a method in `SkyclerkAPI`, and a line in `RequestTests`. The server reads keys case-sensitively and ignores wrong ones silently.

## Shared data and actions

- `app.session`: token, user id, `accountID`, email. Only `AppModel` writes it.
- `app.user`, `app.accounts` (the starred ones first, then by name; use it for every list of accounts), `app.activeAccount`, `app.hasSeveralAccounts`, `app.isSwitchingAccount`.
- `app.ledger`: `entries`, `filter`, `totals` (income, expense, profit for the filter), `summary` (categories, labels and years with counts), `totalCount`, `profitAndLoss` (this year), `hasLoaded`, `isLoading`, `errorMessage`, `canLoadMore`, `loadMore()`. Change the filter with `await app.ledger.apply { $0.year = 2026 }`; it holds `kind`, `search`, `category`, `labels` and `year`.
- `app.receipts`: `receipts`, `usage`, `hasLoaded`, `errorMessage`, `canLoadMore`, `loadMore()`.
- `app.draft`: the entry being added; `app.addEntry(_:)` starts a fresh one.
- `app.purchases`: `prices`, `buy(_:)`, `restore()`. `app.location.current()`: position or nil.
- `app.booksVersion`: goes up when the books change. A screen that shows them loads with `.task(id: app.booksVersion) { await load() }`. After changing a contact, category, label or the currency, call `app.booksChanged()`.

Everything else a screen loads itself, into its own `@State`, from `app.api` (`Core/Services/SkyclerkAPI+*.swift` has the full list):

| Area | Calls |
|---|---|
| Sign-up | `forgotPassword(email:)`, `contactSupport(…)`; registering goes through `app.register(firstName:lastName:email:password:company:turnstileToken:)` |
| Account | `account()`, `updateAccount { $0.currency = "EUR" }`, `createAccount(name:)`, `starAccount(id:isStarred:)` (screens call `app.toggleStar(accountID:)`), `clearAccount()`, `deleteAccount()` (returns the accounts left; hand them to `app.accountClosed(left:)`), `billing()`, `billingHistory()` |
| People | `users()`, `invites()`, `inviteUser(…)`, `removeUser(id:)`, `removeInvite(id:)`, `updateProfile(…)`, `changePassword(…)` |
| Ledger | `ledgerEntry(id:)`, `createLedgerEntry(_:)`, `updateLedgerEntry(_:)` (build the request with `LedgerEntryRequest(editing:accountID:)`, then load the entry again for working file links), `deleteLedgerEntry(id:)`, `deleteLedgerEntries(ids:)`, `ledgerHistory(id:)` |
| Lists | `contacts(search:page:limit:)`, `contact(id:)`, `createContact`, `updateContact`, `deleteContact(id:)`, `categories()`, `categories(_ kind:)`, `createCategory(name:kind:)`, `renameCategory(_:to:)`, `deleteCategory(id:)`, `labels()`, `createLabel(name:)`, `renameLabel(_:to:)`, `deleteLabel(id:)` |
| Files | `uploadFile(_: UploadFile)` for a chosen image or PDF (wrap it in `UploadProgress.$report.withValue { share in … }` to follow it), `uploadFile(_: UploadImage)` for a prepared photo |
| Snap!Clerk | `receiptUsage()`, `receipts(page:)`; sending goes through `app.submitReceipt(_:)` with `ReceiptUpload(image:…)` or `ReceiptUpload(file:…)` |
| Reports | `profitAndLoss(_ range:by:order:)` gives `[PeriodTotals]` (`PeriodTotals.everyMonth(in:from:)` fills empty months); `report(.category / .label / .incomeByContact / .expensesByContact, range)` gives `[NamedAmount]`, sorted by name; `incomeStatementPDF(_ range)` gives the file as `Data`; `activities(page:limit:)` |

Money is written in the account's currency: `MoneyText` does it by itself, and plain text uses `Money.text(amount, in: app.activeAccount, sign:cents:)`. `Currency.all` is the list for the currency picker.

Things the server does that a screen must allow for: categories and contacts in use cannot be deleted (it answers with a message); it does not stop anyone from removing the owner or themselves from an account, so the screen must; reports come sorted by name.

Call these instead of reloading or navigating by hand.

| Action | What it does |
|---|---|
| `logIn`, `register`, `logOut()` | Switch flow; the first two throw. After a failed `register` call `challenge.reset()` |
| `forgetSession()` | Login and Register call it when they open |
| `refresh()` | Loads the user and the lists again |
| `reloadLists()` | Pull to refresh |
| `filterLedger(kind:search:)` | Sets the ledger's filter and reloads |
| `showLedger(_:)` | Opens the Ledger with a filter, such as one label |
| `entryCreated()`, `entryUpdated()`, `entryDeleted()` | Close the editor or leave the entry, reload, toast |
| `submitReceipt(_:)` | Closes the sheet, opens Snap!Clerk, toast, uploads in the background |
| `perform(_:)` | Carries out a choice from the icon's menu: asks before unsaved work is lost, asks which account when there are several, then opens the form |
| `pickAccount()`, `switchAccount(to:)`, `accountRenamed(_:)`, `accountClosed(left:)` | Account changes. Offer the switcher only when `hasSeveralAccounts`. A switch closes the entries and receipts that are open |
| `toggleStar(accountID:)` | Turns an account's star on or off: the lists change at once, and go back with a message when the server refuses |
| `subscriptionUpdated()`, `leavePaywall()` | Back from either paywall. Offer leaving only when `Billing.isTrial` |

Closing an account opens another of the user's accounts when one is left, and signs out otherwise. The ping runs every 10 seconds while the app is active and is the only thing that signs a user out or forces the paywall, and it forces the paywall only on accounts without a payment processor.

## Rules of the look

The app is a printed paper form that someone has marked up with a highlighter and a blue pen.

Do:

- Start every screen with the slate hero and a heavy serif headline that says something. The page under it is paper with thin rules and square corners.
- Put the main action low, as a button in `bottom:`. Everything is reachable by a visible tap.
- Highlight one thing per screen: the figure, the current month, or the chosen filter. Circle or note one thing in pen. Marks mean something; they are never decoration.
- Serif for headlines, names, values and main buttons; italic serif for quiet labels; the system face for running text and money in lists; handwriting for short human remarks only.
- Design dark mode: the page goes to deep slate, the hero stays slate, pen and money colours lighten. Use `Theme` colours and it follows.
- Use the width on medium and wide windows: a side hero, `Columns`, or a list with its detail. Do not stretch one list across an iPad.
- Give icon-only controls a label, keep taps 44 pt, and check the screen at the largest text size.

Don't:

- No system `List`, `Form`, navigation bar, toolbar, tab view, `.sheet` or `.alert`.
- No cards, rounded boxes, shadows, gradients or blurs.
- No hex colours, `.font(.system(…))` for text or magic paddings in a screen.
- Nothing hidden behind a long press, double tap or swipe alone.
- No second highlighted figure on a screen, and no handwriting for anything the user must read to use the app.

## Build, run, test

```bash
make typecheck                                   # fastest check, no simulator
scripts/with-sim.sh make test                    # unit tests
scripts/with-sim.sh make uitest ONLY=SkyclerkUITests/SmokeTests
scripts/shot.sh phone /tmp/a.png ledger dark     # build, launch on sample data, save a picture
GALLERY=rows scripts/shot.sh pad /tmp/b.png      # a gallery page: sample, type, colours, pen, buttons, forms, rows, groups, charts, states, overlays
SIGNED_OUT=1 scripts/shot.sh duo /tmp/c.png login
```

Every command that builds or uses a simulator goes through `scripts/with-sim.sh`, which makes parallel checkouts take turns; `scripts/shot.sh` takes the lock itself. `shot.sh` devices are `phone`, `duo` (closed, the narrowest window with a side inset) and `pad` (portrait, medium). `SKIP_BUILD=1` reuses the last build. Any `SKYCLERK_*` variable in the shell is handed to the app.

Only a test can turn the simulator, so pictures of the wide layout come from `SmokeTests.testSidebarOnAWideWindow`:

```bash
scripts/with-sim.sh make uitest SIMULATOR=Skyclerk-Pad ONLY=SkyclerkUITests/SmokeTests/testSidebarOnAWideWindow
make shots SHOTS=/tmp/wide                       # saves every picture the last test run attached
```

`make run` without `SERVER` uses production, with real data; use `make demo` or `SERVER=local`. Run `make generate` after adding or removing files. In a new worktree, `Secrets.swift` is copied from the main checkout.

### Launch options

Debug builds read these from the environment; Release builds ignore them (`App/LaunchOptions.swift`).

| Variable | Effect |
|---|---|
| `SKYCLERK_DEMO=1`, `SKYCLERK_SIGNED_OUT=1` | Sample data; starting on the intro |
| `SKYCLERK_SCREEN` | Opens a screen at launch, see below |
| `SKYCLERK_GALLERY` | `1` or a page name shows the gallery; `dialog`, `picker`, `pick-one`, `date`, `loading`, `toast` open that overlay |
| `SKYCLERK_LOOK=light/dark` | Shows the app that way whatever the simulator is set to; UI tests use it |
| `SKYCLERK_SERVER_URL`, `SKYCLERK_CLIENT_ID` | Another server and its OAuth client. Each server has its own saved session |
| `SKYCLERK_TURNSTILE_TOKEN` | Skips the security-check widget and sends this token |
| `SKYCLERK_EMAIL`, `SKYCLERK_PASSWORD` | Signs in at launch |
| `SKYCLERK_RESET=1` | Forgets the saved session |
| `SKYCLERK_DEMO_BILLING=Expired/None` | Subscription status and payment processor of the sample account |
| `SKYCLERK_DEMO_ACCOUNTS=1` | A sample user with one account instead of two |
| `SKYCLERK_DEMO_STARS=2` | The ids of the sample accounts that start with a star, such as `1,2` |
| `SKYCLERK_DEMO_BOOKS=empty/hard` | Other sample books: an account without entries (a first run), or a year with a loss, a huge amount, very long names and euros |
| `SKYCLERK_DEMO_HOLD=GET /oauth/me` | Makes the sample server answer this request only after ten seconds |
| `SKYCLERK_SHOW_LINKS=1` | Shows the address of an outside page instead of opening it |

`SKYCLERK_SCREEN` takes: `dashboard`, `ledger`, `ledger-filter`, `snapclerk`, `more`, `reports`, `income-statement`, `activity`, `entry/<id>`, `add`, `add-income`, `add-expense`, `edit/<id>`, `snap-receipt`, `receipt/<id>`, `profile`, `password`, `account`, `users`, `contacts`, `contact/<id>`, `contact/new`, `categories`, `billing`, `support`, `paywall`, and with `SKYCLERK_SIGNED_OUT=1` also `login`, `register`, `forgot-password`.

`SERVER=local` sets the URL, the client id `abc123wootsmobile` and the token `local-test-token`; `SERVER=http://host:port` works too.

### Tests

Unit tests use `Make.app(StubTransport…)`. UI tests subclass `SkyclerkUITestCase`: `try launch(signedIn: true)`, `element("identifier")`, `scrollTo(_:)`, `attachScreenshot("Name")`. They run on sample data unless `SERVER` is given; then `launch(signedIn: true)` needs the email and password above.

Identifiers the shell provides: `tab-dashboard`, `tab-ledger`, `tab-add`, `tab-snapClerk`, `tab-more`, `add-income`, `add-expense`, `snap-receipt`, `back`, `close`, `screen-title`, `logout`, `toast`, `loading`, `dialog`, `dialog-title`, `dialog-message`, `dialog-button-0…`, `picker`, `picker-confirm`, `picker-cancel`, `picker-add`, `date-picker`, `date-confirm`, `load-more`, `account-switcher`, `account-name`. A `NavRow`'s identifier is its title.

The local server is in `tools/local-backend`: `./start.sh` runs it and `./reset.sh` gives it fresh sample data (see its README). `make uitest SERVER=local` signs in as its seeded user `tester@example.com`; tests that write make their own users, and only on this Mac. The billing tests set a user's subscription with `tools/local-backend/set-billing.sh`.

The icon's menu also has to work while the app is not running. iOS then starts it without a test's variables, so that test skips itself unless the simulator was booted with them: `SIMCTL_CHILD_SKYCLERK_DEMO=1 xcrun simctl boot <UDID>`.

The purchase test skips itself on the run that first installs the app on a simulator, because iOS then still answers from the real App Store. Run `make test` again to include it.
