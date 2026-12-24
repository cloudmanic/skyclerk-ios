//
// LedgerScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Every entry, grouped by month, with search and filters. A wide window shows the chosen entry beside the list.
struct LedgerScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var chosenID: Int?

    /// The list's share of a wide window; the entry gets the rest.
    private static let listWidth: CGFloat = 420

    var body: some View {
        let isSplit = layout == .wide && !app.ledger.entries.isEmpty
        HStack(spacing: 0) {
            // One list in both cases, so turning the device keeps its place.
            LedgerList(chosenID: isSplit ? shownID : nil, onOpen: open)
                .frame(maxWidth: isSplit ? Self.listWidth : .infinity)
            if isSplit, let shownID {
                Theme.line.frame(width: Metrics.Border.card).ignoresSafeArea()
                EntryDetailScreen(entryID: shownID)
                    .environment(\.screenContext, .embedded)
                    // The pane is as narrow as a phone, so the entry lays itself out as on one.
                    .environment(\.layoutClass, .compact)
                    .id(shownID)
            }
        }
        .background(Theme.paper.ignoresSafeArea())
        .onAppear(perform: loadIfNeeded)
    }

    /// The entry beside the list: the one tapped, or the first when that one is not listed.
    private var shownID: Int? {
        let entries = app.ledger.entries
        return entries.contains { $0.id == chosenID } ? chosenID : entries.first?.id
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
    var onOpen: (LedgerEntry) -> Void

    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var search = ""
    /// The last search sent from here, to tell it from one changed elsewhere.
    @State private var sentSearch = ""
    /// The ticked rows, or nil when not selecting.
    @State private var selection: EntrySelection?
    @State private var isLoadingMore = false
    /// How many filter changes are on their way. Old rows are dimmed meanwhile, since they answer another question.
    @State private var pending = 0

    private var ledger: LedgerStore { app.ledger }
    private var isFirstRun: Bool { ledger.hasLoaded && ledger.entries.isEmpty && ledger.filter.isEmpty && ledger.errorMessage == nil }

    var body: some View {
        if isFirstRun, pending == 0 {
            FirstEntryScreen()
        } else {
            Screen("Ledger", trailing: ledger.totalCount.map(EntryWords.count), width: .regular) {
                if ledger.hasLoaded { controls }
                results
            }
            .refreshable { await app.reloadLists() }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let selection { DeleteBar(selection: selection, onCancel: endSelecting) { Task { await deleteSelected() } } }
            }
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
        }
    }

    // MARK: Totals, search and filters

    /// Everything above the rows.
    @ViewBuilder private var controls: some View {
        if let totals = ledger.totals {
            TotalsStrip([.init("Income", totals.income), .init("Expenses", totals.expense),
                         .init(layout == .medium ? "Profit & Loss" : "Profit", totals.profit, isHighlighted: true)])
                .opacity(pending > 0 ? 0.5 : 1)
        }
        if selection != nil {
            SelectionStrip(selection: Binding { selection ?? EntrySelection() } set: { selection = $0 }, entries: ledger.entries)
        } else if layout == .medium {
            HStack(spacing: 10) {
                searchField
                kindKeys(fills: false)
                filterKey
                selectKey
            }
        } else {
            HStack(spacing: 10) {
                searchField
                filterKey
            }
            HStack(spacing: 10) {
                kindKeys(fills: true)
                selectKey
            }
        }
        if !ledger.filter.isEmpty, selection == nil { activeFilters }
    }

    private var searchField: some View {
        SearchField(text: $search, prompt: "Search by name", onSubmit: runSearch)
    }

    /// All, income or expenses.
    private func kindKeys(fills: Bool) -> some View {
        let kind = Binding { ledger.filter.kind } set: { new in apply { $0.switchKind(to: new) } }
        return SegmentedKeys(selection: kind, segments: [Segment(nil, "All"), Segment(.income, "Income"), Segment(.expense, "Expenses")],
                             fills: fills)
    }

    private var filterKey: some View {
        let count = ledger.filter.choiceCount
        return Button { app.router.present(.ledgerFilter) } label: {
            Label(count == 0 ? "Filter" : "Filter · \(count)", systemImage: "line.3.horizontal.decrease")
        }
        .buttonStyle(.key(count == 0 ? .plain : .ink))
        .fixedSize()
        .accessibilityLabel(count == 0 ? "Filter" : "Filter, \(count) chosen")
        .accessibilityIdentifier("ledger-filter")
    }

    private var selectKey: some View {
        Button("Select") { selection = EntrySelection() }
            .buttonStyle(.key())
            .fixedSize()
            .disabled(ledger.entries.isEmpty)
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
        .textInset()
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
            LazyVStack(spacing: 14) {
                ForEach(LedgerMonth.group(ledger.entries, isComplete: ledger.isLastPage)) { month in
                    MonthCard(month: month, chosenID: chosenID, selection: selection, onTap: tap)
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
                LoadMoreKey(isLoading: isLoadingMore) {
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
                    .foregroundStyle(Theme.mute)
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

/// One month of rows under its strip.
private struct MonthCard: View {
    var month: LedgerMonth
    var chosenID: Int?
    var selection: EntrySelection?
    var onTap: (LedgerEntry) -> Void

    var body: some View {
        GroupCard(month.name, detail: month.year, tone: month.isCurrent ? .current : .past) {
            if let net = month.net { MoneyText(net, tone: .inherit, style: Typography.moneySmall) }
        } content: {
            ForEach(month.entries) { row($0) }
        }
    }

    /// One entry, with a tick box while selecting.
    private func row(_ entry: LedgerEntry) -> some View {
        let isTicked = selection?.contains(entry.id) == true
        let isMarked = selection == nil ? entry.id == chosenID : isTicked
        return Button { onTap(entry) } label: {
            HStack(spacing: 0) {
                if selection != nil { CheckMark(isOn: isTicked).padding(.leading, 12) }
                LedgerRow(name: entry.contact.displayName, avatarURL: entry.contact.avatarURL, amount: entry.amount,
                          meta: EntryWords.meta(entry), labels: entry.labels.map(\.name), attachments: entry.files.count)
            }
            .background(isMarked ? Theme.note : .clear)
            .overlay(alignment: .leading) { if isMarked, selection == nil { Theme.sun.frame(width: 6) } }
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityAddTraits(isMarked ? .isSelected : [])
        .accessibilityIdentifier("entry-\(entry.id)")
    }
}

/// What stands in for the search while selecting: how many are ticked, and all or none.
private struct SelectionStrip: View {
    @Binding var selection: EntrySelection
    var entries: [LedgerEntry]

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(selection.isEmpty ? "Tap the entries to delete" : "\(selection.count) of \(entries.count) selected").type(Typography.name)
                if !selection.isEmpty { Text("Only entries on screen are counted.").type(Typography.meta).foregroundStyle(Theme.mute) }
            }
            .foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            Button(selection.hasAll(of: entries) ? "Select none" : "Select all") { selection.toggleAll(of: entries) }
                .buttonStyle(.key())
                .fixedSize()
                .accessibilityIdentifier("ledger-select-all")
        }
        .textInset()
        .frame(minHeight: 52)
    }
}

/// The keys at the bottom while selecting. They keep clear of the raised Add key, like every screen's own keys.
private struct DeleteBar: View {
    var selection: EntrySelection
    var onCancel: () -> Void
    var onDelete: () -> Void
    @Environment(\.showsBottomBar) private var showsBottomBar

    var body: some View {
        HStack(spacing: 10) {
            Button("Cancel", action: onCancel)
                .buttonStyle(.key(.plain, size: .big, fills: false))
                .accessibilityIdentifier("ledger-select-cancel")
            Button(action: onDelete) { Label(selection.isEmpty ? "Delete" : "Delete \(selection.count)", systemImage: "trash") }
                .buttonStyle(.key(.danger, size: .big))
                .disabled(selection.isEmpty)
                .accessibilityIdentifier("ledger-delete")
        }
        .frame(maxWidth: 560)
        .padding(.horizontal, Metrics.gutter)
        .padding(.top, 12)
        .padding(.bottom, showsBottomBar ? Metrics.addKeyRise + 2 : 10)
        .frame(maxWidth: .infinity)
        .background { Theme.paper.ignoresSafeArea(edges: .bottom) }
        .overlay(alignment: .top) { Theme.line.frame(height: Metrics.Border.card) }
        .transition(.move(edge: .bottom).combined(with: .opacity))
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
            .inkBox(radius: Metrics.Radius.avatar, width: Metrics.Border.chip)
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
        Screen("Ledger", trailing: "Page one", width: .form) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Your books start here.").type(Typography.headline).foregroundStyle(Theme.ink)
                Text("Every dollar in and out gets a line. Begin with the last thing you paid for, or the last time someone paid you.")
                    .type(Typography.body)
                    .foregroundStyle(Theme.ink2)
            }
            .textInset()
            .padding(.bottom, 4)
            GroupCard(Date().formatted(Date.FormatStyle(locale: Locale(identifier: "en_US")).month(.wide)), tone: .current) {
                ForEach([(130, 74), (96, 58), (150, 66)], id: \.0) { name, amount in blankRow(name: CGFloat(name), amount: CGFloat(amount)) }
            }
            .accessibilityHidden(true)
        } bottom: {
            Button { app.addEntry(.income) } label: { Label("Add income", systemImage: "plus") }
                .buttonStyle(.key(.sun, size: .big))
                .accessibilityIdentifier("first-income")
            Button { app.addEntry(.expense) } label: { Label("Add expense", systemImage: "minus") }
                .buttonStyle(.key(.plain, size: .big))
                .accessibilityIdentifier("first-expense")
        }
        .refreshable { await app.reloadLists() }
    }

    /// A row waiting to be written.
    private func blankRow(name: CGFloat, amount: CGFloat) -> some View {
        HStack(spacing: 11) {
            RoundedRectangle(cornerRadius: Metrics.Radius.avatar)
                .strokeBorder(Theme.dashed, style: StrokeStyle(lineWidth: Metrics.Border.chip, dash: [4, 4]))
                .frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 8) {
                Capsule().fill(Theme.hairline).frame(width: name, height: 9)
                Capsule().fill(Theme.hairline).frame(width: name * 0.6, height: 7)
            }
            Spacer(minLength: 8)
            Capsule().fill(Theme.hairline).frame(width: amount, height: 9)
        }
        .padding(.horizontal, 12)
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
