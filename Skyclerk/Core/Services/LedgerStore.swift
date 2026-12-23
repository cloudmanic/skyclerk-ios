//
// LedgerStore.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// The ledger rows the Ledger and Search tabs share, plus the profit and loss total.
@MainActor
@Observable
final class LedgerStore {
    private(set) var entries: [LedgerEntry] = []
    private(set) var profitAndLoss = ProfitAndLoss.empty
    private(set) var isLastPage = false
    /// False until the first answer arrives, so a screen can tell "empty" from "not loaded yet".
    private(set) var hasLoaded = false
    /// The filter behind the ALL, INCOME and EXPENSES buttons.
    private(set) var kind: EntryKind?
    /// The search in effect, as opposed to the text being typed.
    private(set) var search = ""

    /// Whether to show the "Load More..." button.
    var canLoadMore: Bool { !isLastPage && !entries.isEmpty }

    @ObservationIgnored private var page = 1
    @ObservationIgnored private var isLoadingMore = false
    /// Counts reloads so an answer to an outdated question is dropped.
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private let api: SkyclerkAPI

    /// Creates an empty store.
    init(api: SkyclerkAPI) { self.api = api }

    /// Loads the first page and the total again. Failures keep what is on screen; the ping deals with a lost session.
    func reload() async {
        generation += 1
        let current = generation
        async let total = try? api.profitAndLoss()
        async let first = try? api.ledger(page: 1, kind: kind, search: search)
        let (newTotal, newPage) = await (total, first)
        guard current == generation else { return }
        if let newTotal { profitAndLoss = newTotal }
        if let newPage {
            entries = newPage.items
            isLastPage = newPage.isLastPage
            page = 1
            hasLoaded = true
        }
    }

    /// Appends the next page. Ignores taps while one is loading.
    func loadMore() async {
        guard canLoadMore, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        let current = generation
        guard let next = try? await api.ledger(page: page + 1, kind: kind, search: search),
              current == generation else { return }
        page += 1
        // Rows shift between pages when entries are added elsewhere, so a page can repeat some.
        let known = Set(entries.map(\.id))
        entries += next.items.filter { !known.contains($0.id) }
        isLastPage = next.isLastPage
    }

    /// Sets the filter and search used by the next reload.
    func setQuery(kind: EntryKind?, search: String) {
        self.kind = kind
        self.search = search
    }

    /// Empties the list but keeps the filter and search, for an account switch.
    func clearRows() {
        generation += 1
        entries = []
        profitAndLoss = .empty
        isLastPage = false
        hasLoaded = false
        page = 1
    }

    /// Forgets everything, for a sign-out.
    func reset() {
        clearRows()
        kind = nil
        search = ""
    }
}
