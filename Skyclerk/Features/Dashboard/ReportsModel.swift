//
// ReportsModel.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// The four reports the Reports screen offers.
enum ReportKind: String, CaseIterable, Identifiable, Sendable {
    case category
    case label
    case incomeByContact
    case expenseByContact

    var id: String { rawValue }

    /// The report's name, as the web app calls it.
    var title: String {
        switch self {
        case .category: "Profit & Loss by Category"
        case .label: "Profit & Loss by Label"
        case .incomeByContact: "Income by Contact"
        case .expenseByContact: "Expense by Contact"
        }
    }

    /// What a row of the report is named after, which heads the table and the first column of the file.
    var nameTitle: String {
        switch self {
        case .category: "Category"
        case .label: "Label"
        case .incomeByContact, .expenseByContact: "Contact"
        }
    }

    /// The server's report behind it.
    var report: NamedReport {
        switch self {
        case .category: .category
        case .label: .label
        case .incomeByContact: .incomeByContact
        case .expenseByContact: .expensesByContact
        }
    }

    /// What the sum of the rows is called, or nil when they do not add up to anything: an entry can carry several
    /// labels, so its amount is counted once per label.
    var totalTitle: String? {
        switch self {
        case .category: "Profit"
        case .label: nil
        case .incomeByContact: "Total income"
        case .expenseByContact: "Total expenses"
        }
    }

    /// The name of the exported file.
    var fileName: String {
        switch self {
        case .category: "skyclerk-profit-and-loss-by-category.csv"
        case .label: "skyclerk-profit-and-loss-by-label.csv"
        case .incomeByContact: "skyclerk-income-by-contact.csv"
        case .expenseByContact: "skyclerk-expense-by-contact.csv"
        }
    }
}

/// One report's rows, in the order the screen shows them.
struct ReportTable: Equatable, Sendable {
    /// One bar of the chart.
    struct Bar: Equatable, Sendable, Identifiable {
        var name: String
        /// The amount as booked, negative for money spent.
        var amount: Decimal
        /// How far the bar reaches, from -1 to 1 of the chart's height. Below zero it points down.
        var reach: Double

        var id: String { name }
        /// Whether the bar is drawn in red.
        var isLoss: Bool { amount < 0 }
    }

    var kind: ReportKind
    /// Money that came in first, largest first, then money that went out, largest first.
    var rows: [NamedAmount]
    /// The sum of the rows, or nil when the report has none to show.
    var total: Decimal?

    var isEmpty: Bool { rows.isEmpty }

    /// Orders the server's rows, which come by name, and adds them up.
    init(kind: ReportKind, rows: [NamedAmount]) {
        self.kind = kind
        let gains = rows.filter { $0.amount >= 0 }.sorted { ($1.amount, $0.name) < ($0.amount, $1.name) }
        let losses = rows.filter { $0.amount < 0 }.sorted { ($0.amount, $0.name) < ($1.amount, $1.name) }
        self.rows = gains + losses
        total = kind.totalTitle == nil ? nil : rows.map(\.amount).reduce(0, +)
    }

    /// The bars of the chart: the first rows of the table, as many as fit. Expenses by contact stand up instead of
    /// hanging down, since a chart of nothing but expenses has no income to hang below.
    func bars(limit: Int) -> [Bar] {
        let shown = rows.count <= limit ? rows : Array(rows.sorted { abs($0.amount) > abs($1.amount) }.prefix(limit))
        let names = Set(shown.map(\.name))
        let top = shown.map { abs(NSDecimalNumber(decimal: $0.amount).doubleValue) }.max() ?? 0
        return rows.filter { names.contains($0.name) }.map { row in
            let size = top > 0 ? NSDecimalNumber(decimal: row.amount).doubleValue / top : 0
            return Bar(name: row.name, amount: row.amount, reach: kind == .expenseByContact ? abs(size) : size)
        }
    }

    /// The rows as a file: the name and the amount as booked, under a header line.
    var csv: String {
        CSV.text([[kind.nameTitle, "Amount"]] + rows.map { [$0.name, CSV.amount($0.amount)] })
    }

    /// The file the Export key shares.
    var file: ReportFile { ReportFile(name: kind.fileName, text: csv) }
}

/// What the Reports screen shows: the chosen report for the chosen days.
@MainActor
@Observable
final class ReportsModel {
    var kind = ReportKind.category
    var range: ReportRange
    /// The loaded report, or nil while there is none to show.
    private(set) var table: ReportTable?
    /// Why the report could not be loaded, or nil.
    private(set) var errorMessage: String?

    /// The account the table belongs to, so another account's rows never show under this one's name.
    @ObservationIgnored private var accountID: Int?
    /// The days the table covers.
    @ObservationIgnored private var loadedRange: ReportRange?
    /// Counts loads so an answer to an outdated question is dropped.
    @ObservationIgnored private var generation = 0

    /// Starts on this year so far, the range the web app opens with.
    init(today: Date = Date(), calendar: Calendar = .current) {
        range = ReportPreset.thisYear.range(today: today, calendar: calendar)
    }

    /// Whether the table on screen answers the chosen report and days. While it does not, the screen shows it is loading.
    var isCurrent: Bool { table?.kind == kind && loadedRange == range }

    /// Loads the chosen report. Rows of another report, range or account leave the screen first.
    func load(from app: AppModel) async {
        generation += 1
        let current = generation
        let (kind, range) = (kind, range)
        if accountID != app.session.accountID || table?.kind != kind {
            accountID = app.session.accountID
            table = nil
        }
        errorMessage = nil
        do {
            let rows = try await app.api.report(kind.report, range)
            guard current == generation else { return }
            table = ReportTable(kind: kind, rows: rows)
            loadedRange = range
        } catch {
            guard current == generation, !(error is CancellationError) else { return }
            table = nil
            errorMessage = error.userMessage
        }
    }
}
