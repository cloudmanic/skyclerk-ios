//
// LedgerScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Every entry, grouped by month, with search and filters. A wide window shows a tapped entry beside the list,
/// and gives the list the whole width while none is open. The entry can grow over the list and shrink back.
struct LedgerScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var chosenID: Int?
    /// Whether the entry covers the list, for a closer look at it.
    @State private var isExpanded = false

    /// The most an entry gets beside the list. The list takes the rest, since its rows have more to line up.
    private static let entryWidth: CGFloat = 420

    var body: some View {
        let shownID = shownID
        let isExpanded = isExpanded && shownID != nil
        GeometryReader { geometry in
            let room = geometry.size.width
            let paneWidth = min(Self.entryWidth, room / 2)
            HStack(spacing: 0) {
                // One list in every case, so turning the device, closing the entry or shrinking it keeps its place.
                LedgerList(chosenID: shownID, isAlone: shownID == nil, onOpen: open)
                    .frame(maxWidth: .infinity)
                    .allowsHitTesting(!isExpanded)
                    .accessibilityHidden(isExpanded)
                if shownID != nil { Color.clear.frame(width: paneWidth) }
            }
            .overlay(alignment: .trailing) {
                if let shownID { pane(shownID, width: isExpanded ? room : paneWidth, isExpanded: isExpanded) }
            }
        }
        .motion(Motion.quick, value: shownID != nil)
        .motion(Motion.quick, value: isExpanded)
        .background(Theme.paper.ignoresSafeArea())
        .onAppear(perform: loadIfNeeded)
        // The next entry opens beside the list, where it was tapped.
        .onChange(of: shownID == nil) { _, isClosed in if isClosed { self.isExpanded = false } }
    }

    /// The entry over the trailing part of the window, or over all of it when expanded.
    private func pane(_ id: Int, width: CGFloat, isExpanded: Bool) -> some View {
        HStack(spacing: 0) {
            Theme.rule2.frame(width: Metrics.Border.rule2).ignoresSafeArea().opacity(isExpanded ? 0 : 1)
            EntryDetailScreen(entryID: id)
                .environment(\.screenContext, .pane)
                .environment(\.leaveScreen, LeaveAction { chosenID = nil })
                .environment(\.paneSize, PaneSize(isExpanded: isExpanded) { self.isExpanded.toggle() })
                // The entry lays itself out by its own width: as on a phone when narrow, in two columns when not.
                .environment(\.layoutClass, width < 600 ? .compact : .medium)
                .id(id)
        }
        .frame(width: width)
        .background(Theme.paper.ignoresSafeArea())
        .transition(.move(edge: .trailing))
    }

    /// The entry beside the list: the one tapped, while it is listed and the window has room for both.
    private var shownID: Int? {
        guard layout == .wide, app.ledger.entries.contains(where: { $0.id == chosenID }) else { return nil }
        return chosenID
    }

    /// Shows an entry beside the list, or on top of it when there is no room.
    private func open(_ entry: LedgerEntry) {
        if layout == .wide { chosenID = entry.id } else { app.router.push(.entry(id: entry.id)) }
    }

    /// Loads the ledger if the start of the app could not.
    private func loadIfNeeded() {
        guard !app.ledger.hasLoaded, !app.ledger.isLoading, app.session.accountID != nil else { return }
        Task { await app.ledger.reload() }
    }
}

/// The list side of the Ledger: totals, search, filters and the months.
private struct LedgerList: View {
    /// The row to mark, when its entry is shown beside the list.
    var chosenID: Int?
    /// Whether the list has the window to itself, so its rows may run wider.
    var isAlone: Bool
    var onOpen: (LedgerEntry) -> Void

    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    /// Whether the list's own column is narrower than a phone, as it is beside an entry on a small wide window.
    @State private var isTight = false
    @State private var search = ""
    /// The last search sent from here, to tell it from one changed elsewhere.
    @State private var sentSearch = ""
    /// The ticked rows, or nil when not selecting.
    @State private var selection: EntrySelection?
    @State private var isLoadingMore = false
    /// How many filter changes are on their way. Old rows are dimmed meanwhile, since they answer another question.
    @State private var pending = 0

    /// Below this width a row has no room for the day column beside a name and an amount.
    private static let tightWidth: CGFloat = 360

    private var ledger: LedgerStore { app.ledger }
    private var isFirstRun: Bool { ledger.hasLoaded && ledger.entries.isEmpty && ledger.filter.isEmpty && ledger.errorMessage == nil }

    var body: some View {
        if isFirstRun, pending == 0 {
            FirstEntryScreen()
        } else {
            Screen("Ledger", headline: "Every dollar,\nline by line.", trailing: ledger.totalCount.map(EntryWords.count),
                   width: layout == .wide && isAlone ? .wide : .regular,
                   showsKeys: selection != nil) {
                if ledger.hasLoaded { summary }
            } content: {
                if ledger.hasLoaded { controls }
                results
            } bottom: {
                deleteKeys
            }
            .refreshable { await app.reloadLists() }
            .onGeometryChange(for: Bool.self) { $0.size.width < Self.tightWidth } action: { isTight = $0 }
            .motion(Motion.quick, value: selection == nil)
            .task(id: search) {
                // A short pause in typing counts as asking.
                try? await Task.sleep(for: .milliseconds(500))
                if !Task.isCancelled { runSearch() }
            }
            .onChange(of: ledger.filter.search, initial: true) { _, text in
                guard text != sentSearch else { return }
                search = text
                sentSearch = text
            }
            .onChange(of: ledger.entries) { _, entries in selection?.keep(only: entries) }
            .onChange(of: app.session.accountID) { endSelecting() }
        }
    }

    // MARK: Totals, search and filters

    /// What the hero adds to the headline: the totals of what is listed, and the ways to list less.
    private var summary: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let totals = ledger.totals {
                TotalsStrip([.init("came in", totals.income, sign: .none, flow: .incoming),
                             .init("went out", totals.expense, sign: .none, flow: .outgoing),
                             .init("profit", totals.profit, isHighlighted: true)])
                    .opacity(pending > 0 ? 0.5 : 1)
            }
            HStack(spacing: 10) {
                SearchField(text: $search, prompt: isTight ? "Search" : "Search by name", onSubmit: runSearch)
                filterKey
            }
            // Another list would drop the ticks, so searching waits until selecting is over.
            .disabled(selection != nil)
            .opacity(selection == nil ? 1 : 0.45)
        }
        .padding(.top, 16)
    }

    /// What stands between the hero and the rows: the type of entries, or the count of ticked ones while selecting.
    @ViewBuilder private var controls: some View {
        if selection != nil {
            SelectionStrip(selection: Binding { selection ?? EntrySelection() } set: { selection = $0 }, entries: ledger.entries,
                           hasMore: ledger.canLoadMore)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                // Large text needs a line for the words alone, and then they scroll rather than lose letters.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) {
                        kindTabs
                        Spacer(minLength: 10)
                        selectKey
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        ScrollView(.horizontal, showsIndicators: false) { kindTabs }.scrollClipDisabled()
                        selectKey
                    }
                }
                if !ledger.filter.isEmpty { activeFilters }
            }
        }
    }

    /// All, income or expenses.
    private var kindTabs: some View {
        let kind = Binding { ledger.filter.kind } set: { new in apply { $0.switchKind(to: new) } }
        return WordTabs(selection: kind, segments: [Segment(nil, "All"), Segment(.income, "Income"), Segment(.expense, "Expenses")])
    }

    private var filterKey: some View {
        let count = ledger.filter.choiceCount
        return Button { app.router.present(.ledgerFilter) } label: {
            Label(count == 0 ? "Filter" : "Filter · \(count)", systemImage: "line.3.horizontal.decrease")
        }
        .buttonStyle(.pill(count == 0 ? .plain : .main))
        .fixedSize()
        .accessibilityLabel(count == 0 ? "Filter" : "Filter, \(count) chosen")
        .accessibilityIdentifier("ledger-filter")
    }

    private var selectKey: some View {
        Button("Select") { selection = EntrySelection() }
            .buttonStyle(.link)
            .fixedSize()
            .disabled(ledger.entries.isEmpty)
            .opacity(ledger.entries.isEmpty ? 0.45 : 1)
            .accessibilityIdentifier("ledger-select")
    }

    /// How many entries match, and the filters as chips that can be taken away one by one.
    private var activeFilters: some View {
        let filter = ledger.filter
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(pending > 0 ? "Looking…" : "Showing \(EntryWords.count(ledger.totalCount ?? ledger.entries.count))")
                    .type(Typography.smallStrong)
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier("ledger-showing")
                Spacer(minLength: 8)
                Button("Clear all", action: clearFilters).buttonStyle(.link).accessibilityIdentifier("ledger-clear")
            }
            if filter.choiceCount > 0 {
                WrapRow(spacing: 8, lineSpacing: 0) {
                    if let year = filter.year { FilterChip(String(year)) { apply { $0.year = nil } } }
                    if let category = filter.category { FilterChip(category.name) { apply { $0.category = nil } } }
                    ForEach(filter.labels) { label in FilterChip(label.name) { apply { $0.toggle(label) } } }
                }
            }
        }
    }

    /// The keys at the bottom while selecting.
    @ViewBuilder private var deleteKeys: some View {
        let count = selection?.count ?? 0
        Button("Cancel", action: endSelecting)
            .buttonStyle(.pill(.plain, size: .big, fills: false))
            .accessibilityIdentifier("ledger-select-cancel")
        Button { Task { await deleteSelected() } } label: { Label(count == 0 ? "Delete" : "Delete \(count)", systemImage: "trash") }
            .buttonStyle(.pill(.danger, size: .big))
            .disabled(count == 0)
            .accessibilityIdentifier("ledger-delete")
    }

    // MARK: Rows

    /// The months, or what stands in for them.
    @ViewBuilder private var results: some View {
        if let message = ledger.errorMessage {
            ErrorState(message) { Task { await ledger.reload() } }
        }
        if !ledger.hasLoaded {
            if ledger.errorMessage == nil { LoadingState("Loading your ledger…") }
        } else if ledger.entries.isEmpty {
            if pending > 0 { LoadingState("Looking…") } else if ledger.errorMessage == nil {
                EmptyState(icon: "magnifyingglass", title: "Nothing matches", message: "No entry fits this search and these filters.",
                           actionTitle: "Clear filters", action: clearFilters)
            }
        } else {
            // Not lazy: a lazy stack corrects its guess of the months' heights with an empty gap above the title.
            VStack(spacing: Metrics.sectionGap) {
                ForEach(LedgerMonth.group(ledger.entries, isComplete: ledger.isLastPage)) { month in
                    MonthRows(month: month, chosenID: chosenID, selection: selection, showsDay: !isTight, onTap: tap)
                }
            }
            .opacity(pending > 0 ? 0.5 : 1)
            footer
        }
    }

    /// How far down the list goes, and the key for more.
    private var footer: some View {
        VStack(spacing: 10) {
            if ledger.canLoadMore {
                LoadMoreButton(isLoading: isLoadingMore) {
                    Task {
                        isLoadingMore = true
                        await ledger.loadMore()
                        isLoadingMore = false
                    }
                }
            }
            if let total = ledger.totalCount, total >= ledger.entries.count {
                Text("Viewing 1–\(ledger.entries.count) of \(total)")
                    .type(Typography.small)
                    .foregroundStyle(Theme.ink2)
                    .accessibilityIdentifier("ledger-viewing")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 2)
    }

    // MARK: Actions

    /// Opens a row, or ticks it while selecting.
    private func tap(_ entry: LedgerEntry) {
        guard selection != nil else { return onOpen(entry) }
        Haptics.select()
        selection?.toggle(entry.id)
    }

    /// Changes the filter and marks the rows as outdated until the answer is here.
    private func apply(_ change: @escaping (inout LedgerFilter) -> Void) {
        pending += 1
        Task {
            await ledger.apply(change)
            pending -= 1
        }
    }

    /// Sends what is typed, unless it is what the list already shows.
    private func runSearch() {
        let text = search.trimmingCharacters(in: .whitespaces)
        guard text != ledger.filter.searchText else { return }
        sentSearch = text
        apply { $0.search = text }
    }

    /// Shows everything again.
    private func clearFilters() {
        search = ""
        sentSearch = ""
        apply { $0 = LedgerFilter() }
    }

    /// Leaves the selecting mode.
    private func endSelecting() { selection = nil }

    /// Deletes the ticked entries once the user is sure.
    private func deleteSelected() async {
        guard let chosen = selection, !chosen.isEmpty,
              await app.overlays.confirm("Delete \(EntryWords.count(chosen.count))?", chosen.question, confirm: "Delete", isDestructive: true) else { return }
        let ids = ledger.entries.map(\.id).filter(chosen.contains)
        do {
            try await app.overlays.withLoading("Deleting…") { try await app.api.deleteLedgerEntries(ids: ids) }
            endSelecting()
            Haptics.success()
            app.overlays.toast("\(EntrySelection.phrase(ids.count)) deleted.")
        } catch {
            await app.overlays.message("Oops!", error.userMessage)
        }
        // The list comes first, so an entry shown beside it is gone before it would load again. Some may be deleted even after an error.
        await app.reloadLists()
        app.booksChanged()
    }
}

/// One month of rows under its name and what it came to.
private struct MonthRows: View {
    var month: LedgerMonth
    var chosenID: Int?
    var selection: EntrySelection?
    /// Whether a row has room for the day column. Without it the day joins the second line.
    var showsDay: Bool
    var onTap: (LedgerEntry) -> Void

    var body: some View {
        RowGroup(month.name, detail: month.year, tone: month.isCurrent ? .current : .past) {
            if let net = month.net { MoneyText(net, style: Typography.moneySmall) }
        } content: {
            ForEach(month.entries) { row($0) }
        }
    }

    /// One entry, with a tick box while selecting.
    private func row(_ entry: LedgerEntry) -> some View {
        let isTicked = selection?.contains(entry.id) == true
        let isMarked = selection == nil ? entry.id == chosenID : isTicked
        // A tick box takes the day column's place while selecting.
        let hasDay = showsDay && selection == nil
        return Button { onTap(entry) } label: {
            HStack(spacing: 10) {
                if selection != nil { CheckMark(isOn: isTicked) }
                LedgerRow(name: entry.contact.displayName, avatarURL: entry.contact.avatarURL, amount: entry.amount,
                          date: hasDay ? entry.date : nil, meta: hasDay ? entry.category.name : EntryWords.meta(entry),
                          labels: entry.labels.map(\.name), attachments: entry.files.count, isOpen: isMarked && selection == nil)
            }
            .background { if isMarked { Theme.sheet.padding(.horizontal, -8) } }
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityAddTraits(isMarked ? .isSelected : [])
        .accessibilityIdentifier("entry-\(entry.id)")
    }
}

/// What stands in for the type of entries while selecting: how many are ticked, and all or none.
private struct SelectionStrip: View {
    @Binding var selection: EntrySelection
    var entries: [LedgerEntry]
    /// Whether older entries are not loaded yet, and so cannot be ticked.
    var hasMore: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(selection.isEmpty ? "Tap the entries to delete" : "\(selection.count) of \(entries.count) selected").type(Typography.name)
                if hasMore { Text("Load more to pick older ones.").type(Typography.meta).foregroundStyle(Theme.ink2) }
            }
            .foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            Button(selection.hasAll(of: entries) ? "Select none" : "Select all") { selection.toggleAll(of: entries) }
                .buttonStyle(.pill(size: .small))
                .fixedSize()
                .accessibilityIdentifier("ledger-select-all")
        }
        .frame(minHeight: Metrics.minTap)
    }
}

/// A filter in effect. A tap takes it away.
private struct FilterChip: View {
    var text: String
    var action: () -> Void

    /// Creates a chip.
    init(_ text: String, action: @escaping () -> Void) {
        self.text = text
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(text).type(Typography.smallStrong).lineLimit(1)
                Image(systemName: "xmark").font(.system(size: 10, weight: .black))
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 10)
            .frame(minHeight: 32)
            .sheetBox()
            .frame(minHeight: Metrics.minTap)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityLabel("Remove filter \(text)")
        .accessibilityIdentifier("filter-\(text)")
    }
}

/// The Ledger before its first entry: an empty page with the two keys that start it.
private struct FirstEntryScreen: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Screen("Ledger", headline: "Your books start here.", trailing: "Page one", width: .form) {
            Text("Every dollar in and out gets a line. Begin with the last thing you paid for, or the last time someone paid you.")
                .type(Typography.body)
                .foregroundStyle(Theme.heroInk2)
                .padding(.top, 12)
        } content: {
            RowGroup(Date().formatted(Date.FormatStyle(locale: Locale(identifier: "en_US")).month(.wide)), tone: .current) {
                ForEach([(130, 74), (96, 58), (150, 66)], id: \.0) { name, amount in blankRow(name: CGFloat(name), amount: CGFloat(amount)) }
            }
            .accessibilityHidden(true)
        } bottom: {
            Button("Add income") { app.addEntry(.income) }
                .buttonStyle(.pill(.main, fills: true))
                .accessibilityIdentifier("first-income")
            Button("Add expense") { app.addEntry(.expense) }
                .buttonStyle(.pill(.plain, fills: true))
                .accessibilityIdentifier("first-expense")
        }
        .refreshable { await app.reloadLists() }
    }

    /// A row waiting to be written.
    private func blankRow(name: CGFloat, amount: CGFloat) -> some View {
        HStack(spacing: 11) {
            RoundedRectangle(cornerRadius: Metrics.Radius.avatar)
                .strokeBorder(Theme.dashed, style: StrokeStyle(lineWidth: Metrics.Border.button, dash: [4, 3]))
                .frame(width: 34, height: 34)
            VStack(alignment: .leading, spacing: 8) {
                Rectangle().fill(Theme.rule).frame(width: name, height: 9)
                Rectangle().fill(Theme.rule).frame(width: name * 0.6, height: 7)
            }
            Spacer(minLength: 8)
            Rectangle().fill(Theme.rule).frame(width: amount, height: 9)
        }
        .frame(minHeight: 58)
    }
}

extension AppModel {
    /// Opens the Ledger with only this filter in effect, for "show all like this".
    func showLedger(_ filter: LedgerFilter) async {
        if router.place != .ledger { router.open(.ledger) }
        router.popToRoot()
        await ledger.apply { $0 = filter }
    }
}
