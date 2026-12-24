//
// LedgerStore.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// The ledger as filtered by the user: rows, totals and the lists to filter by. Also this year's profit and loss, whatever the filter.
@MainActor
@Observable
final class LedgerStore {
    private(set) var entries: [LedgerEntry] = []
    private(set) var profitAndLoss = ProfitAndLoss.empty
    private(set) var isLastPage = false
    /// False until the first answer arrives, so a screen can tell "empty" from "not loaded yet".
    private(set) var hasLoaded = false
    /// The filter in effect, as opposed to a search still being typed.
    private(set) var filter = LedgerFilter()
    /// Income, expenses and profit for the filter, or nil while they are not known.
    private(set) var totals: LedgerTotals?
    /// What the filter lists offer, with counts.
    private(set) var summary = LedgerSummary.empty
    /// How many entries match the filter on all pages, or nil while that is not known.
    private(set) var totalCount: Int?
    /// Whether the first page is on its way.
    private(set) var isLoading = false
    /// Why the last reload brought no rows, or nil when it worked.
    private(set) var errorMessage: String?

    var kind: EntryKind? { filter.kind }
    var search: String { filter.search }

    /// Whether to show the "Load More..." button.
    var canLoadMore: Bool { !isLastPage && !entries.isEmpty }

    @ObservationIgnored private var page = 1
    @ObservationIgnored private var isLoadingMore = false
    /// Counts reloads so an answer to an outdated question is dropped.
    @ObservationIgnored private var generation = 0
    /// The filter the totals belong to.
    @ObservationIgnored private var totalsFilter = LedgerFilter()
    @ObservationIgnored private let api: SkyclerkAPI

    /// Creates an empty store.
    init(api: SkyclerkAPI) { self.api = api }

    /// Loads the first page, the totals and the filter lists again. Failures keep what is on screen; the ping deals with a
    /// lost session. Totals of another filter are the exception, because they would be wrong next to this one.
    func reload() async {
        generation += 1
        let current = generation
        let filter = filter
        isLoading = true
        async let year = try? api.profitAndLoss()
        async let first = firstPage(filter)
        async let sums = try? api.ledgerTotals(filter: filter)
        async let lists = try? api.ledgerSummary(kind: filter.kind)
        let (newYear, newPage, newTotals, newSummary) = await (year, first, sums, lists)
        guard current == generation else { return }
        isLoading = false
        if let newYear { profitAndLoss = newYear }
        if let newSummary { summary = newSummary }
        switch newPage {
        case let .success(newPage):
            entries = newPage.items
            isLastPage = newPage.isLastPage
            totalCount = newPage.total
            page = 1
            hasLoaded = true
            errorMessage = nil
            // The totals do not say when the server skipped a search without results.
            if entries.isEmpty {
                totals = .zero
            } else if newTotals != nil || totalsFilter != filter {
                totals = newTotals
            }
            totalsFilter = filter
        case let .failure(error):
            if totalsFilter != filter { totals = nil }
            errorMessage = error is CancellationError ? nil : error.userMessage
        }
    }

    /// Loads the first page and keeps the reason when that fails.
    private func firstPage(_ filter: LedgerFilter) async -> Result<Page<LedgerEntry>, any Error> {
        do { return .success(try await api.ledger(page: 1, filter: filter)) } catch { return .failure(error) }
    }

    /// Appends the next page. Ignores taps while one is loading.
    func loadMore() async {
        guard canLoadMore, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        let current = generation
        guard let next = try? await api.ledger(page: page + 1, filter: filter),
              current == generation else { return }
        page += 1
        // Rows shift between pages when entries are added elsewhere, so a page can repeat some.
        let known = Set(entries.map(\.id))
        entries += next.items.filter { !known.contains($0.id) }
        isLastPage = next.isLastPage
    }

    /// Changes the filter and loads what matches. The caller gets the current filter to change, so one part can be set
    /// without repeating the others: `await ledger.apply { $0.year = 2026 }`.
    func apply(_ change: (inout LedgerFilter) -> Void) async {
        change(&filter)
        await reload()
    }

    /// Sets the type and search used by the next reload, and drops the rest of the filter.
    func setQuery(kind: EntryKind?, search: String) {
        filter = LedgerFilter(kind: kind, search: search)
    }

    /// Empties the list for an account switch. The filter stays, except for the category and labels, which belong to the
    /// account.
    func clearRows() {
        generation += 1
        filter.category = nil
        filter.labels = []
        totals = nil
        summary = .empty
        totalCount = nil
        isLoading = false
        errorMessage = nil
        entries = []
        profitAndLoss = .empty
        isLastPage = false
        hasLoaded = false
        page = 1
    }

    /// Forgets everything, for a sign-out.
    func reset() {
        clearRows()
        filter = LedgerFilter()
    }
}
