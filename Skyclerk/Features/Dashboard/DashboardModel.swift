//
// DashboardModel.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// Loads what the Dashboard shows and keeps it while the screen is alive.
@MainActor
@Observable
final class DashboardModel {
    /// Nil until the first answer arrives.
    private(set) var books: DashboardBooks?
    /// Why nothing could be shown, or nil. A failed reload keeps what is on screen and says nothing.
    private(set) var errorMessage: String?

    /// The account the books belong to, so another account's never sit under this one's name.
    @ObservationIgnored private var accountID: Int?
    /// Counts loads so an answer to an outdated question is dropped.
    @ObservationIgnored private var generation = 0

    /// Whether the first answer is still on its way.
    var isLoading: Bool { books == nil && errorMessage == nil }

    /// Loads the months, this year's categories, the latest log lines and whether the account has entries, all at once.
    func load(from app: AppModel, today: Date = Date(), calendar: Calendar = .current) async {
        generation += 1
        let current = generation
        if accountID != app.session.accountID {
            accountID = app.session.accountID
            books = nil
        }
        if books == nil { errorMessage = nil }
        let api = app.api
        do {
            async let months = api.profitAndLoss(DashboardBooks.range(today: today, calendar: calendar))
            async let categories = api.report(.category, DashboardBooks.yearRange(today: today, calendar: calendar))
            async let log = api.activities(page: 1, limit: 10)
            async let summary = api.ledgerSummary(kind: nil)
            let (newMonths, newCategories, newLog, newSummary) = try await (months, categories, log, summary)
            guard current == generation else { return }
            books = DashboardBooks(months: newMonths, categories: newCategories, activities: newLog.items,
                                   hasEntries: !newSummary.years.isEmpty, today: today, calendar: calendar)
            errorMessage = nil
        } catch {
            guard current == generation, books == nil, !(error is CancellationError) else { return }
            errorMessage = error.userMessage
        }
    }
}
