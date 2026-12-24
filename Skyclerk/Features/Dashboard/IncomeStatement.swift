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

    /// The statement as plain text, with the amounts lined up on the right for a fixed-width face.
    func text(business: String, account: Account?, calendar: Calendar = .current) -> String {
        /// An amount in the account's currency.
        func money(_ amount: Decimal) -> String { Money.text(amount, in: account, sign: .minus) }
        var lines: [(String, String)] = []
        lines.append(("INCOME", ""))
        lines += income.map { ($0.name, money($0.amount)) }
        lines.append(("Total income", money(totalIncome)))
        lines.append(("", ""))
        lines.append(("EXPENSES", ""))
        lines += expenses.map { ($0.name, money($0.amount)) }
        lines.append(("Total expenses", money(totalExpenses)))
        lines.append(("", ""))
        lines.append(("PROFIT", money(profit)))
        let nameWidth = lines.map(\.0.count).max() ?? 0
        let amountWidth = lines.map(\.1.count).max() ?? 0
        let body = lines.map { name, amount -> String in
            guard !amount.isEmpty else { return name }
            return name.padding(toLength: nameWidth, withPad: " ", startingAt: 0) + "  "
                + String(repeating: " ", count: amountWidth - amount.count) + amount
        }
        let head = [business, "Income Statement", range.text(calendar: calendar)].filter { !$0.isEmpty }
        return (head + [""] + body).joined(separator: "\n")
    }
}

/// What the Income Statement screen shows: the statement for the chosen days.
@MainActor
@Observable
final class IncomeStatementModel {
    var range: ReportRange
    /// The loaded statement, or nil while there is none to show.
    private(set) var statement: IncomeStatement?
    /// Why the statement could not be loaded, or nil.
    private(set) var errorMessage: String?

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
}
