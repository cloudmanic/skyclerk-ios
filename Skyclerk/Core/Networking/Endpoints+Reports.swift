//
// Endpoints+Reports.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension Endpoint where Response == ProfitAndLoss {
    /// Loads this year's profit and loss.
    static func profitAndLoss(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/reports/pnl-current-year")
    }
}

extension Endpoint where Response == [PeriodTotals] {
    /// Income, expenses and profit by month, quarter or year. Periods without entries are missing.
    static func profitAndLoss(_ range: ReportRange, by group: ReportGroup, order: ReportOrder, accountID: Int,
                              calendar: Calendar = .current) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/reports/pnl", query: range.query(calendar: calendar) + [
            URLQueryItem(name: "group", value: group.rawValue),
            URLQueryItem(name: "sort", value: order.rawValue),
        ])
    }
}

/// The reports that add up entries by a name. Raw values are the last part of the path.
enum NamedReport: String, Sendable, CaseIterable {
    /// Income and expense categories in one list, told apart only by the sign of the amount.
    case category = "pnl-category"
    case label = "pnl-label"
    case incomeByContact = "income-by-contact"
    case expensesByContact = "expenses-by-contact"
}

extension Endpoint where Response == [NamedAmount] {
    /// Totals by category, label or contact, ordered by name.
    static func report(_ report: NamedReport, _ range: ReportRange, order: ReportOrder, accountID: Int,
                       calendar: Calendar = .current) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/reports/\(report.rawValue)",
                 query: range.query(calendar: calendar) + [URLQueryItem(name: "sort", value: order.rawValue)])
    }
}

extension Endpoint where Response == Data {
    /// The income statement as a PDF.
    static func incomeStatementPDF(_ range: ReportRange, accountID: Int, calendar: Calendar = .current) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/reports/income-statement", query: range.query(calendar: calendar), accepts: "application/pdf")
    }
}

extension Endpoint where Response == [Activity] {
    /// One page of the account's log, latest first.
    static func activities(page: Int, limit: Int, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/activities", query: [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "limit", value: String(limit)),
        ])
    }

    /// The log of one entry, latest first.
    static func activities(ledgerID: Int, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/activities", query: [URLQueryItem(name: "ledger_id", value: String(ledgerID))])
    }
}
