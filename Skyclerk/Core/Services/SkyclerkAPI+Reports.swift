//
// SkyclerkAPI+Reports.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Reports and the activity log.
extension SkyclerkAPI {
    /// Loads income, expenses and profit by month, quarter or year. Periods without entries are missing;
    /// `PeriodTotals.everyMonth(in:from:)` fills them in for a chart.
    func profitAndLoss(_ range: ReportRange, by group: ReportGroup = .month,
                       order: ReportOrder = .ascending) async throws -> [PeriodTotals] {
        try await client.send(.profitAndLoss(range, by: group, order: order, accountID: accountID()))
    }

    /// Loads totals by category, label or contact, ordered by name. Sort them again to show the largest first.
    func report(_ report: NamedReport, _ range: ReportRange, order: ReportOrder = .ascending) async throws -> [NamedAmount] {
        try await client.send(.report(report, range, order: order, accountID: accountID()))
    }

    /// Loads the income statement as a PDF, laid out by the server.
    func incomeStatementPDF(_ range: ReportRange) async throws -> Data {
        let data = try await client.send(.incomeStatementPDF(range, accountID: accountID()))
        // A web page can come back with a 200 too, and must not be shared under a PDF's name.
        guard data.starts(with: Data("%PDF".utf8)) else { throw APIError.invalidResponse }
        return data
    }

    /// Loads one page of the account's log, latest first.
    func activities(page: Int = 1, limit: Int = 25) async throws -> Page<Activity> {
        try await client.sendPage(.activities(page: page, limit: limit, accountID: accountID()))
    }
}
