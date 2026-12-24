//
// Reports.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The days a report covers, both included.
struct ReportRange: Sendable, Equatable {
    var start: Date
    var end: Date

    /// January 1 of a year up to a day in it, which is what reports show first.
    static func yearToDate(_ today: Date = Date(), calendar: Calendar = .current) -> ReportRange {
        ReportRange(start: calendar.dateInterval(of: .year, for: today)?.start ?? today, end: today)
    }

    /// The query the server understands. Its reports stop when the end day begins, so the day after is sent.
    func query(calendar: Calendar = .current) -> [URLQueryItem] {
        let dayAfter = calendar.date(byAdding: .day, value: 1, to: end) ?? end
        return [URLQueryItem(name: "start", value: ServerDate.day(from: start, timeZone: calendar.timeZone)),
                URLQueryItem(name: "end", value: ServerDate.day(from: dayAfter, timeZone: calendar.timeZone))]
    }
}

/// How the profit and loss report is split up.
enum ReportGroup: String, Sendable, CaseIterable {
    case month
    case quarter
    case year
}

/// The order of a report. Reports by name are ordered by that name, never by amount.
enum ReportOrder: String, Sendable {
    case ascending = "asc"
    case descending = "desc"
}

/// Income, expenses and profit of one month, quarter or year.
struct PeriodTotals: Decodable, Sendable, Equatable, Identifiable {
    /// "2026-12", "2026-Q4" or "2026".
    var period: String
    var income: Decimal
    /// Zero or negative.
    var expense: Decimal
    var profit: Decimal

    var id: String { period }
    var year: Int { Int(period.prefix(4)) ?? 0 }
    /// 1 to 12, only when split by month.
    var month: Int? { period.count == 7 ? Int(period.suffix(2)) : nil }

    enum CodingKeys: String, CodingKey {
        case income, expense, profit
        case period = "date"
    }

    /// Creates totals directly.
    init(period: String, income: Decimal = 0, expense: Decimal = 0, profit: Decimal = 0) {
        self.period = period
        self.income = income
        self.expense = expense
        self.profit = profit
    }

    /// Rounds the amounts to cents.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        period = try values.value(.period, default: "")
        income = try values.cents(.income)
        expense = try values.cents(.expense)
        profit = try values.cents(.profit)
    }

    /// One row for each month of the range, oldest first. The server leaves out months without entries,
    /// which would make a chart skip them.
    static func everyMonth(in range: ReportRange, from rows: [PeriodTotals], calendar: Calendar = .current) -> [PeriodTotals] {
        let known = Dictionary(rows.map { ($0.period, $0) }, uniquingKeysWith: { first, _ in first })
        var result: [PeriodTotals] = []
        var day = calendar.dateInterval(of: .month, for: range.start)?.start ?? range.start
        while day <= range.end {
            let period = String(ServerDate.day(from: day, timeZone: calendar.timeZone).prefix(7))
            result.append(known[period] ?? PeriodTotals(period: period))
            guard let next = calendar.date(byAdding: .month, value: 1, to: day) else { break }
            day = next
        }
        return result
    }
}

/// A category, label or contact with its total. Expenses are negative.
struct NamedAmount: Decodable, Sendable, Equatable, Identifiable {
    var name: String
    var amount: Decimal

    /// The server groups by name, so a name comes only once.
    var id: String { name }

    enum CodingKeys: String, CodingKey { case name, amount }

    /// Creates a total directly.
    init(name: String, amount: Decimal) {
        self.name = name
        self.amount = amount
    }

    /// Rounds the amount to cents.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        name = try values.value(.name, default: "")
        amount = try values.cents(.amount)
    }
}
