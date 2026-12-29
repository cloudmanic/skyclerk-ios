//
// IncomeStatement.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// Income and expenses by category for a range of days, with their totals and the profit.
struct IncomeStatement: Equatable, Sendable {
    var range: ReportRange
    /// Categories that brought money in, by name.
    var income: [NamedAmount]
    /// Categories that cost money, by name, as positive amounts.
    var expenses: [NamedAmount]

    var totalIncome: Decimal { income.map(\.amount).reduce(0, +) }
    var totalExpenses: Decimal { expenses.map(\.amount).reduce(0, +) }
    var profit: Decimal { totalIncome - totalExpenses }
    var isEmpty: Bool { income.isEmpty && expenses.isEmpty }

    /// Splits the profit and loss by category into its two halves. A category above zero is income, the rest are
    /// expenses, as on the web.
    init(range: ReportRange, rows: [NamedAmount]) {
        self.range = range
        let sorted = rows.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        income = sorted.filter { $0.amount > 0 }
        expenses = sorted.filter { $0.amount <= 0 }.map { NamedAmount(name: $0.name, amount: -$0.amount) }
    }

    /// The statement as a file: one line per category, then the totals, each with its section in front.
    var csv: String {
        var rows = [["Section", "Category", "Amount"]]
        rows += income.map { ["Income", $0.name, CSV.amount($0.amount)] }
        rows.append(["Income", "Total income", CSV.amount(totalIncome)])
        rows += expenses.map { ["Expenses", $0.name, CSV.amount($0.amount)] }
        rows.append(["Expenses", "Total expenses", CSV.amount(totalExpenses)])
        rows.append(["Profit", "", CSV.amount(profit)])
        return CSV.text(rows)
    }

    /// The file the share key hands over.
    var file: ReportFile { ReportFile(name: "skyclerk-income-statement.csv", text: csv) }

    /// The name of the PDF for some days, the same one the server gives it.
    static func pdfName(for range: ReportRange, calendar: Calendar = .current) -> String {
        let start = ServerDate.day(from: range.start, timeZone: calendar.timeZone)
        return "income-statement-\(start)-to-\(ServerDate.day(from: range.end, timeZone: calendar.timeZone)).pdf"
    }
}

/// What the Income Statement screen shows: the statement for the chosen days.
@MainActor
@Observable
final class IncomeStatementModel {
    /// The chosen days. Other days make a PDF that is on its way the wrong one.
    var range: ReportRange { didSet { if range != oldValue { pdfRange = nil } } }
    /// The loaded statement, or nil while there is none to show.
    private(set) var statement: IncomeStatement?
    /// Why the statement could not be loaded, or nil.
    private(set) var errorMessage: String?
    /// The days a PDF is being fetched for, or nil. The screen runs `fetchPDF` for as long as it is set.
    private(set) var pdfRange: ReportRange?
    /// The fetched PDF on this device, until the share sheet has it.
    var pdf: URL?

    /// The account the statement belongs to, so another account's never shows under this one's name.
    @ObservationIgnored private var accountID: Int?
    /// Counts loads so an answer to an outdated question is dropped.
    @ObservationIgnored private var generation = 0

    /// Starts on this year so far, the range the web app opens with.
    init(today: Date = Date(), calendar: Calendar = .current) {
        range = ReportPreset.thisYear.range(today: today, calendar: calendar)
    }

    /// Whether the statement on screen is for the chosen days.
    var isCurrent: Bool { statement?.range == range }
    var isFetchingPDF: Bool { pdfRange != nil }

    /// Loads the profit and loss by category for the chosen days and turns it into the statement.
    func load(from app: AppModel) async {
        generation += 1
        let current = generation
        let range = range
        if accountID != app.session.accountID {
            accountID = app.session.accountID
            statement = nil
        }
        errorMessage = nil
        do {
            let rows = try await app.api.report(.category, range)
            guard current == generation else { return }
            statement = IncomeStatement(range: range, rows: rows)
        } catch {
            guard current == generation, !(error is CancellationError) else { return }
            statement = nil
            errorMessage = error.userMessage
        }
    }

    /// Asks for the PDF of the days on screen.
    func requestPDF() { pdfRange = range }

    /// Downloads the PDF that was asked for and hands it to the share sheet, or says why there is none.
    func fetchPDF(from app: AppModel) async {
        guard let range = pdfRange else { return }
        do {
            let data = try await app.api.incomeStatementPDF(range)
            let file = try ReportFile.save(data, as: IncomeStatement.pdfName(for: range))
            guard !Task.isCancelled else { return }
            pdf = file
            pdfRange = nil
        } catch {
            guard !Task.isCancelled else { return }
            pdfRange = nil
            await app.overlays.message("Oops!", error.userMessage)
        }
    }
}
