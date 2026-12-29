//
// GalleryPages.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import SwiftUI

/// Buttons in every variant, size and state, on every surface, and the rows of words.
struct GalleryButtons: View {
    @State private var choice = 0

    private static let kinds = [Segment(0, "All"), Segment(1, "Income"), Segment(2, "Expenses")]

    var body: some View {
        Screen("Buttons", headline: "Press them.", width: .wide) {
            VStack(alignment: .leading, spacing: 12) {
                WordTabs(selection: $choice, segments: Self.kinds, style: .bigLoop)
                WordTabs(selection: $choice, segments: Self.kinds, style: .loop)
                variants
            }
            .padding(.top, 12)
        } content: {
            Columns {
                VStack(alignment: .leading, spacing: Metrics.sectionGap) {
                    GalleryBlock("Big") {
                        Button {} label: { Label("Snap a receipt", systemImage: "camera.fill") }.buttonStyle(.pill(.main, size: .big))
                        Button("Create a free account") {}.buttonStyle(.pill(.plain, size: .big))
                    }
                    GalleryBlock("Regular") {
                        variants
                        HStack(spacing: 10) {
                            Button("Off") {}.buttonStyle(.pill(.main)).disabled(true)
                            Button("Off") {}.buttonStyle(.pill(.plain)).disabled(true)
                            IconButton("line.3.horizontal.decrease", label: "Filter") {}
                        }
                    }
                    GalleryBlock("Small") {
                        HStack(spacing: 10) {
                            Button("Switch") {}.buttonStyle(.pill(.plain, size: .small))
                            Button("Invite") {}.buttonStyle(.pill(.main, size: .small))
                            IconButton("trash", label: "Delete", variant: .danger, size: .small) {}
                        }
                    }
                }
                VStack(alignment: .leading, spacing: Metrics.sectionGap) {
                    GalleryBlock("Rows of words") {
                        WordTabs(selection: $choice, segments: Self.kinds)
                        WordTabs(selection: $choice, segments: Self.kinds, style: .loop)
                    }
                    GalleryBlock("Links") {
                        HStack(spacing: 20) {
                            Button("Forgot password?") {}.buttonStyle(.link)
                            Button {} label: { Label("Reports", systemImage: "arrow.right") }.buttonStyle(.link)
                        }
                    }
                    GalleryBlock("Load more") {
                        LoadMoreButton {}
                        LoadMoreButton(isLoading: true) {}
                    }
                    GalleryBlock("On the yellow field") { GalleryField(.sun) { variants } }
                }
            }
        } bottom: {
            Button("Edit") {}.buttonStyle(.pill(.main, size: .big))
            Button("Delete") {}.buttonStyle(.pill(.danger, size: .big))
        }
    }

    /// The three variants beside each other. They pick their colours from the surface.
    private var variants: some View {
        HStack(spacing: 10) {
            Button { } label: { Label("Main", systemImage: "plus") }.buttonStyle(.pill(.main))
            Button("Plain") {}.buttonStyle(.pill(.plain))
            Button("Danger") {}.buttonStyle(.pill(.danger))
        }
    }
}

/// Every kind of field, as the lines of a form.
struct GalleryForms: View {
    @State private var email = "jane@example.com"
    @State private var password = "secret"
    @State private var empty = ""
    @State private var amount = "420.00"
    @State private var note = "Paid by check. Second half is due in January."
    @State private var search = ""
    @State private var isOn = true
    @State private var isOff = false

    var body: some View {
        Screen("Fields", headline: "Fill in the lines.", width: .wide) {
            SearchField(text: $search, prompt: "Search names, categories, labels").padding(.top, 16)
        } content: {
            Columns {
                VStack(alignment: .leading, spacing: Metrics.sectionGap) {
                    GalleryBlock("Typed") {
                        RuledStack {
                            TextEntryField("Email address", text: $email, kind: .email)
                            TextEntryField("Password", text: $password, kind: .password)
                            TextEntryField("Name", text: $empty, prompt: "First and last name", kind: .name, problem: "Please provide a name.")
                            AmountField(text: $amount, kind: .income)
                            NoteField(text: $note)
                        }
                    }
                    GalleryBlock("Search on the page") { SearchField(text: $search) }
                }
                VStack(alignment: .leading, spacing: Metrics.sectionGap) {
                    GalleryBlock("Chosen") {
                        RuledStack {
                            PickerRow("Contact", value: "Acme Design") {}
                            PickerRow("Labels", value: nil, placeholder: "Add labels") {}
                            DateRow(date: GallerySample.day(15)) {}
                        }
                    }
                    GalleryBlock("Ticked") {
                        RuledStack {
                            ToggleRow("Email me a weekly summary", detail: "Every Monday morning", isOn: $isOn)
                            ToggleRow("Remember this device", isOn: $isOff)
                            CheckboxRow("Tax Deductible", isOn: $isOn)
                            CheckboxRow("Client A", isOn: $isOff)
                        }
                        HStack(spacing: 14) { CheckMark(isOn: true, isRound: true); CheckMark(isOn: false, isRound: true) }
                    }
                }
            }
        }
    }
}

/// Every kind of row.
struct GalleryRows: View {
    var body: some View {
        Screen("Rows", headline: "Every dollar, line by line.", width: .wide) {
            TotalsStrip([.init("in", 12851.60), .init("out", -10675.48), .init("entries", text: "31")]).padding(.top, 14)
        } content: {
            Columns {
                VStack(spacing: Metrics.sectionGap) {
                    RowGroup("Ledger rows") {
                        LedgerRow(name: "Acme Design", amount: 123.45, date: Date(), meta: "Consulting")
                        LedgerRow(name: "Northwind Traders", amount: 420, date: GallerySample.day(12), meta: "Sales", labels: ["Client A"], isOpen: true)
                        LedgerRow(name: "Bluebird Coffee", amount: -14.75, date: GallerySample.day(11), meta: "Meals",
                                  labels: ["Client A", "Tax Deductible", "Travel", "Marketing"], attachments: 2)
                        LedgerRow(name: "A Very Long Business Name That Has To Be Cut Off Somewhere", amount: -12345.67, meta: "Office Supplies")
                    }
                    RowGroup("Rows that lead somewhere") {
                        NavRow("Profile", icon: "person") {}
                        NavRow("Billing", subtitle: "Monthly plan", icon: "creditcard", value: "Active") {}
                        NavRow("Without an icon") {}
                    }
                }
                VStack(spacing: Metrics.sectionGap) {
                    RowGroup("Plain rows") {
                        ListRow("Being read right now", subtitle: "Snapped today") { ReceiptThumb(.reading) } trailing: { PenWord("Pending", .blue) }
                        ListRow("Office Depot", subtitle: "Dec 15 · filed") { Avatar(name: "Office Depot") } trailing: { MoneyText(-63.18) }
                        ListRow("Too dark to read", subtitle: "Dec 9 · not filed") { ReceiptThumb(.unreadable) } trailing: {
                            Button("Snap again") {}.buttonStyle(.pill(.plain, size: .small))
                        }
                        ListRow("Only text", subtitle: "And a quiet second line")
                    }
                    GalleryBlock("Facts") {
                        RuledStack {
                            InfoRow("Category", "Sales")
                            InfoRow("Labels") { HStack(spacing: 9) { LabelChip("Marketing"); LabelChip("Client A") } }
                            InfoRow("Receipt", nil, placeholder: "None attached")
                        }
                    }
                }
            }
        }
    }
}

/// What rows and text stand in: groups, ruled stacks, slips and sheets.
struct GalleryGroups: View {
    var body: some View {
        Screen("Groups", headline: "Rules, not boxes.", width: .wide) {
            Columns {
                VStack(spacing: Metrics.sectionGap) {
                    RowGroup("December", detail: "2026", tone: .current) { Tag("3 new") } content: {
                        ListRow("The current group", subtitle: "Its heading is under the highlighter")
                    }
                    RowGroup("November", detail: "2026") {
                        Button {} label: { Label("All of it", systemImage: "arrow.right") }.buttonStyle(.link).frame(height: 24)
                    } content: {
                        ListRow("A past group", subtitle: "With a link at the end of its heading")
                        ListRow("Another row", subtitle: "Parted by a thin rule")
                    }
                    RowGroup { ListRow("A group without a heading") }
                }
                VStack(alignment: .leading, spacing: Metrics.sectionGap) {
                    GalleryBlock("Ruled stack") {
                        RuledStack {
                            InfoRow("Contact", "Acme Design")
                            InfoRow("Date", "Tue, Dec 15, 2026")
                        }
                    }
                    GalleryBlock("Slip") {
                        Slip {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Note").type(Typography.labelSmall).foregroundStyle(Theme.ink2)
                                Text("Invoice 1043, second half").type(Typography.slip).foregroundStyle(Theme.ink)
                            }
                        }
                    }
                    GalleryBlock("Sheet") {
                        HStack(spacing: 12) {
                            ForEach(["Invoice 1043.pdf", "Deposit slip.jpg"], id: \.self) { name in
                                Text(name).type(Typography.meta).foregroundStyle(Theme.ink).padding(10)
                                    .frame(maxWidth: .infinity, minHeight: 76, alignment: .bottomLeading)
                                    .sheetBox()
                            }
                        }
                    }
                }
            }
        }
    }
}

/// Charts.
struct GalleryCharts: View {
    private static let letters = ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"]

    /// A year of bars from twelve results.
    private static func year(_ values: [Double]) -> [MonthBars.Month] { zip(letters, values).map { MonthBars.Month($0, $1) } }

    var body: some View {
        Screen("Charts", headline: "How the year went.", width: .wide) {
            Columns {
                VStack(spacing: Metrics.sectionGap) {
                    GalleryBlock("Month bars, a mixed year") {
                        MonthBars(Self.year([-410, -180, 60, -70, 150, 210, -40, 240, 300, 320, 500, 1157]), note: "best month yet")
                    }
                    GalleryBlock("Only gains, year not over") { MonthBars(Self.year([120, 300, 260, 410, 0, 0, 0, 0, 0, 0, 0, 0]), note: "best so far") }
                    GalleryBlock("Only losses") { MonthBars(Self.year([-120, -300, -260, -90, -40, -10, 0, 0, 0, 0, 0, 0])) }
                }
                VStack(spacing: Metrics.sectionGap) {
                    GalleryBlock("Category bars, money out") {
                        CategoryBars([.init("Contract Labor", 4800), .init("Rent", 2400), .init("Software", 1243.70),
                                      .init("Meals and Entertainment", 310.25), .init("Bank Fees", 12)])
                    }
                    GalleryBlock("Category bars, money in") {
                        CategoryBars([.init("Sales", 8075.50), .init("Consulting", 4651.10), .init("Other Income", 125)], color: Theme.leaf)
                    }
                    GalleryBlock("Trend line") { TrendLine([-410, -590, -530, -600, -450, -240, -280, -40, 260, 580, 1080, 2176]) }
                }
            }
        }
    }
}

/// What a screen shows when it has nothing, is loading or failed.
struct GalleryStates: View {
    var body: some View {
        Screen("States", headline: "Nothing here yet.", width: .wide) {
            Columns {
                GalleryBlock("Empty") {
                    EmptyState(icon: "book", title: "No entries yet", message: "Add your first income or expense and it shows up here.",
                               actionTitle: "Add an entry") {}
                    EmptyState(icon: "magnifyingglass", title: "Nothing matches “taxi”")
                }
                VStack(spacing: Metrics.sectionGap) {
                    GalleryBlock("Loading") { LoadingState("Loading your ledger…") }
                    GalleryBlock("Error") { ErrorState("We could not reach the server. Please check your connection.") {} }
                }
            }
        }
    }
}

/// The overlays drawn in place, and buttons that show the real ones.
struct GalleryOverlays: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Screen("Overlays", headline: "A word in between.", width: .wide) {
            Columns {
                VStack(spacing: 10) {
                    ToastBar(text: "Your ledger entry has been saved.")
                    DialogCard(model: AlertModel(title: "Delete entry?", message: "This entry will be gone for good.",
                                                 buttons: ["Cancel", "Delete"], cancelIndex: 0, isDestructive: true))
                    LoadingCard(text: "Saving entry…")
                }
                GalleryBlock("Show the real ones") {
                    Button("Message") { Task { await app.overlays.message("Oops!", "Something did not work. Please try again.") } }
                    Button("Confirm") { Task { await confirm() } }
                    Button("Ask for a name") { Task { await prompt() } }
                    Button("Pick one") { Task { await pickOne() } }
                    Button("Pick many, with add new") { Task { await pickMany() } }
                    Button("Pick a date") { Task { _ = await app.overlays.pickDate(Date()) } }
                    Button("Loading") { Task { await app.overlays.withLoading("Uploading receipt…") { try? await Task.sleep(for: .seconds(2)) } } }
                    Button("Toast") { app.overlays.toast("Your ledger entry has been saved.") }
                }
                .buttonStyle(.pill())
            }
        }
        .task {
            switch LaunchOptions.gallery {
            case "picker": await pickMany()
            case "pick-one": await pickOne()
            case "date": _ = await app.overlays.pickDate(GallerySample.day(15))
            case "dialog": await confirm()
            case "prompt": await prompt()
            case "loading": await app.overlays.withLoading("Uploading receipt…") { try? await Task.sleep(for: .seconds(30)) }
            case "toast": app.overlays.toast("Your ledger entry has been saved.", duration: .seconds(30))
            default: break
            }
        }
    }

    private static let categories = ["Advertising", "Bank Fees", "Contract Labor", "Insurance", "Meals", "Office Supplies", "Rent",
                                     "Software", "Travel Costs", "Utilities"]

    /// Shows a question whose yes cannot be taken back.
    private func confirm() async {
        _ = await app.overlays.confirm("Delete entry?", "This entry will be gone for good.", confirm: "Delete", isDestructive: true)
    }

    /// Shows a dialog with a field.
    private func prompt() async {
        _ = await app.overlays.prompt("Account name", fields: [AlertField(placeholder: "Account name", text: "Juniper Studio")], confirm: "Update")
    }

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
