//
// GalleryView.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import SwiftUI

/// Every component in every state, and a sample page that puts them together.
/// Open it with `SKYCLERK_GALLERY=1`, or straight on a page with `SKYCLERK_GALLERY=<page>`.
struct GalleryView: View {
    /// The pages of the gallery. The raw value is the name `SKYCLERK_GALLERY` takes.
    enum Page: String, CaseIterable, Identifiable {
        case sample, keys, cards, rows, forms, charts, states, overlays

        var id: String { rawValue }

        /// The page the launch options name. The names of single overlays open the overlays page.
        static var launch: Page {
            let name = LaunchOptions.gallery ?? ""
            if ["picker", "pick-one", "date", "dialog", "loading", "toast"].contains(name) { return .overlays }
            return Page(rawValue: name) ?? .sample
        }
    }

    @State private var page = Page.launch
    @Environment(\.layoutClass) private var layout
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                SegmentedKeys(selection: $page, segments: Page.allCases.map { Segment($0, $0.rawValue.capitalized) })
                    .padding(.horizontal, Metrics.gutter)
                    .padding(.vertical, 8)
            }
            Group {
                switch page {
                case .sample: sample
                case .keys: GalleryKeys()
                case .cards: GalleryCards()
                case .rows: GalleryRows()
                case .forms: GalleryForms()
                case .charts: GalleryCharts()
                case .states: GalleryStates()
                case .overlays: GalleryOverlays()
                }
            }
        }
        .background(Theme.paper.ignoresSafeArea())
    }

    /// The sample page inside the real shell pieces, so the whole board can be compared.
    private var sample: some View {
        HStack(spacing: 0) {
            if layout.usesSidebar { Sidebar() }
            GallerySample()
                .safeAreaPadding(.bottom, layout.usesSidebar ? 0 : Metrics.barHeight)
                .environment(\.showsBottomBar, !layout.usesSidebar)
        }
        .overlay(alignment: .bottom) { if !layout.usesSidebar { BottomBar() } }
    }
}

/// A titled block of a gallery page.
private struct Block<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    /// Creates a block.
    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title).textInset()
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6)
    }
}

/// Keys in every variant, size and state.
private struct GalleryKeys: View {
    @State private var filter = "all"

    var body: some View {
        Screen("Keys", trailing: "press them") {
            Block("Big, for the bottom of a screen") {
                Button {} label: { Label("Snap a receipt", systemImage: "camera") }.buttonStyle(.key(.sun, size: .big))
                HStack(spacing: 10) {
                    IconKey("arrow.left", label: "Back", size: .big) {}
                    Button("Delete") {}.buttonStyle(.key(.danger, size: .big))
                    Button("Save entry") {}.buttonStyle(.key(.sun, size: .big))
                }
                HStack(spacing: 10) {
                    Button("Plain") {}.buttonStyle(.key(.plain, size: .big))
                    Button("Ink") {}.buttonStyle(.key(.ink, size: .big))
                }
            }
            Block("Regular, inside the page") {
                HStack(spacing: 10) {
                    Button("Sun") {}.buttonStyle(.key(.sun))
                    Button("Plain") {}.buttonStyle(.key(.plain))
                    Button("Ink") {}.buttonStyle(.key(.ink))
                    Button("Danger") {}.buttonStyle(.key(.danger))
                }
                HStack(spacing: 10) {
                    Button {} label: { Label("Add income", systemImage: "plus") }.buttonStyle(.key(.plain))
                    Button("Disabled") {}.buttonStyle(.key(.sun)).disabled(true)
                    IconKey("line.3.horizontal.decrease", label: "Filter") {}
                }
            }
            Block("Small, inside a row") {
                HStack(spacing: 10) {
                    Button("Snap again") {}.buttonStyle(.key(.plain, size: .small))
                    Button("Invite") {}.buttonStyle(.key(.sun, size: .small))
                    IconKey("trash", label: "Delete", variant: .danger, size: .small) {}
                    IconKey("square.and.pencil", label: "Edit", size: .small) {}
                }
            }
            Block("Segmented keys and links") {
                SegmentedKeys(selection: $filter, segments: [Segment("all", "All"), Segment("in", "Income"), Segment("out", "Expense")])
                SegmentedKeys(selection: $filter, segments: [Segment("all", "This year"), Segment("in", "Last year"), Segment("out", "All time")], fills: true)
                HStack(spacing: 20) {
                    Button("Forgot password?") {}.buttonStyle(.link)
                    Button {} label: { Label("Reports", systemImage: "arrow.right") }.buttonStyle(.link)
                }
                .textInset()
            }
            Block("Load more") {
                LoadMoreKey {}
                LoadMoreKey(isLoading: true) {}
            }
        } bottom: {
            Button {} label: { Label("The bottom action", systemImage: "checkmark") }.buttonStyle(.key(.sun, size: .big))
        }
        .environment(\.screenContext, .pushed)
    }
}

/// Cards, marks and the sign.
private struct GalleryCards: View {
    var body: some View {
        Screen("Cards", trailing: "and marks", width: .wide) {
            Columns {
                VStack(spacing: 14) {
                    HangingSign(top: "2026 profit & loss", big: "$2,176", bottom: "In $12,851 · Out $10,675")
                    HangingSign(top: "2026 profit & loss", big: "\u{2212}$840", bottom: "In $3,200 · Out $4,040", tone: .loss, width: 240)
                    Block("Paper card") {
                        PaperCard {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionLabel("Where it went")
                                Text("Most content sits on a white card with an ink border.").type(Typography.body)
                                HStack(spacing: 6) { LabelChip("Client A"); LabelChip("Tax Deductible"); LabelChip("Travel") }
                            }
                        }
                    }
                    Block("Note card") {
                        NoteCard {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack { Text("Too dark to read").type(Typography.bodyStrong); Spacer(); Stamp("Rejected", .red) }
                                Text("A warm card for notes and things that need a second look.").type(Typography.small)
                            }
                        }
                    }
                }
                VStack(spacing: 14) {
                    Block("Till card") {
                        TillCard {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    SectionLabel("2026 so far")
                                    Spacer()
                                    Button {} label: { Label("Reports", systemImage: "arrow.right") }.buttonStyle(.link).frame(height: 22)
                                }
                                MoneyText(2176.12, sign: .negative, tone: .inherit, style: Typography.moneyBig).foregroundStyle(Theme.sun)
                                HStack(spacing: 14) {
                                    MoneyText(420, style: Typography.money)
                                    MoneyText(-14.75, style: Typography.money)
                                    MoneyText(-840, tone: .result, style: Typography.money)
                                }
                                Text("Text on the till is pale, labels are sky.").type(Typography.small)
                            }
                        }
                    }
                    Block("Snap counter") {
                        SnapCounter(used: 3, limit: 100, period: "December")
                        SnapCounter(used: 128, limit: nil, period: "December")
                    }
                    Block("Stamps, chips, tags, avatars") {
                        PaperCard {
                            VStack(alignment: .leading, spacing: 14) {
                                HStack(spacing: 12) { Stamp("Pending", .blue); Stamp("Processed", .green, lands: true); Stamp("Rejected", .red) }
                                HStack(spacing: 8) { LabelChip("Client A"); LabelChip("Marketing"); Tag("Current"); Tag("3 new") }
                                HStack(spacing: 8) {
                                    ForEach(["Acme Design", "Cascade Hosting", "Jane Doe", "Delta Airlines", "Office Depot", "Marcus Lee", "Bluebird Coffee"], id: \.self) {
                                        Avatar(name: $0)
                                    }
                                }
                                HStack(spacing: 10) {
                                    Avatar(name: "Acme Design", size: .large)
                                    Avatar(name: "Jane Doe", size: .small)
                                    ReceiptThumb(.plain); ReceiptThumb(.reading); ReceiptThumb(.unreadable)
                                }
                            }
                        }
                    }
                    Block("Money") {
                        PaperCard {
                            VStack(alignment: .leading, spacing: 6) {
                                MoneyText(420, style: Typography.moneyHuge).minimumScaleFactor(0.5)
                                HStack(spacing: 16) { MoneyText(123.45); MoneyText(-1200); MoneyText(-63.18, tone: .result); MoneyText(0) }
                            }
                        }
                    }
                }
            }
        }
    }
}

/// Rows and the containers they sit in.
private struct GalleryRows: View {
    var body: some View {
        Screen("Rows", trailing: "2026 so far", width: .wide) {
            TotalsStrip([.init("Income", 12851.60), .init("Expense", -10675.48), .init("Profit", 2176.12, isHighlighted: true)])
            Columns {
                VStack(spacing: 14) {
                    GroupCard("December", detail: "2026", tone: .current) { Tag("Current") } content: {
                        LedgerRow(name: "Acme Design", amount: 123.45, meta: "Wed 23 · Consulting")
                        LedgerRow(name: "Acme Design", amount: 420, meta: "Tue 22 · Sales", labels: ["Client A"])
                        LedgerRow(name: "Bluebird Coffee", amount: -14.75, meta: "Mon 21 · Meals", labels: ["Client A", "Tax Deductible", "Travel", "Marketing"])
                    }
                    GroupCard("November", detail: "2026") {
                        LedgerRow(name: "Cascade Hosting", amount: -79, meta: "Fri 20 · Software", labels: ["Tax Deductible"], attachments: 1)
                        LedgerRow(name: "Marcus Lee", amount: -1200, meta: "Mon 14 · Contract Labor", labels: ["Marketing"], attachments: 2)
                        LedgerRow(name: "A Very Long Business Name That Has To Be Cut Off Somewhere", amount: -12345.67, meta: "Mon 2 · Office Supplies")
                    }
                }
                VStack(spacing: 14) {
                    GroupCard("Receipts") {
                        ListRow("Being read right now", subtitle: "Snapped today") { ReceiptThumb(.reading) } trailing: { Stamp("Pending", .blue) }
                        ListRow("Office Depot", subtitle: "Dec 15 · Office Supplies") { Avatar(name: "Office Depot") } trailing: {
                            VStack(alignment: .trailing, spacing: 4) { MoneyText(-63.18); Stamp("Processed", .green) }
                        }
                        ListRow("Too dark to read", subtitle: "Snapped Dec 9") { ReceiptThumb(.unreadable) } trailing: {
                            Button("Snap again") {}.buttonStyle(.key(.plain, size: .small))
                        }
                        .background(Theme.note)
                    }
                    GroupCard("Settings") {
                        NavRow("Profile", icon: "person") {}
                        NavRow("Billing", subtitle: "Monthly plan", icon: "creditcard", value: "Active") {}
                        NavRow("Plain row without an icon") {}
                    }
                    PaperCard {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(spacing: 13) {
                                Avatar(name: "Acme Design", size: .large)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Acme Design").type(Typography.cardTitle)
                                    Text("paid you on Tuesday, Dec 22").type(Typography.small).foregroundStyle(Theme.mute)
                                }
                            }
                            MoneyText(420, style: Typography.moneyHuge).minimumScaleFactor(0.5).padding(.vertical, 14)
                            InfoRow("Category", "Sales")
                            InfoRow("Label") { LabelChip("Client A") }
                            InfoRow("Receipt", nil, placeholder: "None attached")
                        }
                    }
                }
            }
        }
    }
}

/// Fields.
private struct GalleryForms: View {
    @State private var email = "jane@example.com"
    @State private var password = "secret"
    @State private var empty = ""
    @State private var amount = "420.00"
    @State private var note = "Paid by check. Second half is due in January."
    @State private var search = ""
    @State private var isOn = true
    @State private var isOff = false

    var body: some View {
        Screen("Fields", width: .wide) {
            Columns {
                VStack(spacing: 14) {
                    SearchField(text: $search)
                    PaperCard {
                        VStack(spacing: 14) {
                            TextEntryField("Email address", text: $email, kind: .email)
                            TextEntryField("Password", text: $password, kind: .password)
                            TextEntryField("Name", text: $empty, prompt: "First and last name", kind: .name, problem: "Please provide a name.")
                        }
                    }
                    PaperCard {
                        VStack(spacing: 14) {
                            AmountField(text: $amount, kind: .income)
                            AmountField(text: $empty, kind: .expense)
                        }
                    }
                }
                VStack(spacing: 14) {
                    PaperCard {
                        VStack(spacing: 14) {
                            PickerRow("Contact", value: "Acme Design") {}
                            PickerRow("Category", value: nil, placeholder: "Choose a category") {}
                            DateRow(date: Date(timeIntervalSince1970: 1_798_000_000)) {}
                            NoteField(text: $note)
                        }
                    }
                    PaperCard {
                        VStack(spacing: 6) {
                            ToggleRow("Email me a weekly summary", detail: "Every Monday morning", isOn: $isOn)
                            RowRule()
                            ToggleRow("Remember this device", isOn: $isOff)
                            RowRule()
                            CheckboxRow("Tax Deductible", isOn: $isOn)
                            CheckboxRow("Client A", isOn: $isOff)
                        }
                    }
                }
            }
        }
    }
}

/// Charts.
private struct GalleryCharts: View {
    private static let letters = ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"]

    var body: some View {
        Screen("Charts", width: .wide) {
            Columns {
                VStack(spacing: 14) {
                    Block("Month bars, a mixed year") {
                        TillCard { MonthBars(zip(Self.letters, [-410, -180, 60, -70, 150, 210, -40, 240, 300, 320, 500, 1157]).map { .init($0, $1) }) }
                    }
                    Block("Month bars, only gains, year not over") {
                        TillCard { MonthBars(zip(Self.letters, [120, 300, 260, 410, 0, 0, 0, 0, 0, 0, 0, 0]).map { .init($0, $1) }) }
                    }
                    Block("Month bars, only losses") {
                        TillCard { MonthBars(zip(Self.letters, [-120, -300, -260, -90, -40, -10, 0, 0, 0, 0, 0, 0]).map { .init($0, $1) }) }
                    }
                }
                VStack(spacing: 14) {
                    Block("Category bars") {
                        PaperCard {
                            CategoryBars([.init("Contract Labor", 4800), .init("Rent", 2400), .init("Software", 1243.70),
                                          .init("Meals and Entertainment", 310.25), .init("Bank Fees", 12)])
                        }
                    }
                    Block("Trend line") {
                        TillCard {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionLabel("Profit, month by month")
                                TrendLine([-410, -590, -530, -600, -450, -240, -280, -40, 260, 580, 1080, 2176])
                            }
                        }
                        PaperCard {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionLabel("Expenses")
                                TrendLine([900, 1100, 800, 950, 700, 1020, 640, 880], color: Theme.slate)
                            }
                        }
                    }
                }
            }
        }
    }
}

/// What lists show when they have nothing, are loading or failed.
private struct GalleryStates: View {
    var body: some View {
        Screen("States", width: .wide) {
            Columns {
                VStack(spacing: 14) {
                    Block("Empty") {
                        EmptyState(icon: "book", title: "No entries yet", message: "Add your first income or expense and it shows up here.",
                                   actionTitle: "Add an entry") {}
                        EmptyState(icon: "magnifyingglass", title: "Nothing matches “taxi”")
                    }
                }
                VStack(spacing: 14) {
                    Block("Loading") { PaperCard { LoadingState("Loading your ledger…") } }
                    Block("Error") { ErrorState("We could not reach the server. Please check your connection.") {} }
                    Block("Placeholder") { PlaceholderNote() }
                }
            }
        }
    }
}

/// The overlays drawn in place, and keys that show the real ones.
private struct GalleryOverlays: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Screen("Overlays", width: .wide) {
            Columns {
                VStack(spacing: 6) {
                    ToastBar(text: "Your ledger entry has been saved.")
                    DialogCard(model: AlertModel(title: "Delete entry?", message: "This entry will be gone for good.",
                                                 buttons: ["Cancel", "Delete"], cancelIndex: 0, isDestructive: true))
                    DialogCard(model: AlertModel(title: "Account name", buttons: ["Cancel", "Update"], cancelIndex: 0,
                                                 fields: [AlertField(placeholder: "Account name", text: "Juniper Studio")]))
                    LoadingCard(text: "Saving entry…")
                }
                VStack(alignment: .leading, spacing: 12) {
                    Block("Show the real ones") {
                        Button("Message") { Task { await app.overlays.message("Oops!", "Something did not work. Please try again.") } }
                            .buttonStyle(.key())
                        Button("Confirm") { Task { _ = await app.overlays.confirm("Log out?", "You will need your password to get back in.", confirm: "Log out") } }
                            .buttonStyle(.key())
                        Button("Pick one") { Task { await pickOne() } }.buttonStyle(.key())
                        Button("Pick many, with add new") { Task { await pickMany() } }.buttonStyle(.key())
                        Button("Pick a date") { Task { _ = await app.overlays.pickDate(Date()) } }.buttonStyle(.key())
                        Button("Loading") { Task { await app.overlays.withLoading("Uploading receipt…") { try? await Task.sleep(for: .seconds(2)) } } }
                            .buttonStyle(.key())
                        Button("Toast") { app.overlays.toast("Your ledger entry has been saved.") }.buttonStyle(.key(.sun))
                    }
                }
            }
        }
        .task {
            switch LaunchOptions.gallery {
            case "picker": await pickMany()
            case "pick-one": await pickOne()
            case "date": _ = await app.overlays.pickDate(Date(timeIntervalSince1970: 1_798_000_000))
            case "dialog": _ = await app.overlays.confirm("Delete entry?", "This entry will be gone for good.", confirm: "Delete", isDestructive: true)
            case "loading": await app.overlays.withLoading("Uploading receipt…") { try? await Task.sleep(for: .seconds(30)) }
            case "toast": app.overlays.toast("Your ledger entry has been saved.", duration: .seconds(30))
            default: break
            }
        }
    }

    private static let categories = ["Advertising", "Bank Fees", "Contract Labor", "Insurance", "Meals", "Office Supplies", "Rent",
                                     "Software", "Travel Costs", "Utilities"]

    /// Shows the single-choice picker.
    private func pickOne() async {
        let options = Self.categories.map { PickerOption(value: $0, label: $0) }
        _ = await app.overlays.pickOne("Category", options: options, selected: "Meals")
    }

    /// Shows the multi-choice picker, which can also add what is typed.
    private func pickMany() async {
        let options = ["Client A", "Marketing", "Tax Deductible", "Travel"].map { PickerOption(value: $0, label: $0) }
        _ = await app.overlays.pickMany("Labels", options: options, selected: ["Client A"],
                                        addNew: AddNew("label") { PickerOption(value: $0, label: $0) })
    }
}
#endif
