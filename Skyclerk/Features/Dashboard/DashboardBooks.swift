//
// DashboardBooks.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Everything the Dashboard shows, worked out from what the server sent.
struct DashboardBooks: Equatable, Sendable {
    /// How many months the profit trend covers.
    static let trendLength = 13
    /// How many expense categories "Where it went" lists.
    static let topExpenseCount = 5

    var year: Int
    /// This year's income.
    var income: Decimal
    /// This year's expenses, as a positive amount.
    var expense: Decimal
    /// This year's profit, negative for a loss.
    var profit: Decimal
    /// The last thirteen months, oldest first, ending with the current one.
    var trend: [PeriodTotals]
    /// This year's largest expense categories, largest first, as positive amounts.
    var topExpenses: [NamedAmount]
    /// The latest lines of the log.
    var activities: [Activity]
    /// Whether the account has no entries at all, so the welcome stands in for the charts.
    var isFirstRun: Bool


    /// The months to ask the server for: twelve months back for the trend, and on to the end of this year so the year's
    /// total agrees with the ledger's.
    static func range(today: Date, calendar: Calendar = .current) -> ReportRange {
        let thisMonth = calendar.dateInterval(of: .month, for: today)?.start ?? today
        let start = calendar.date(byAdding: .month, value: 1 - trendLength, to: thisMonth) ?? thisMonth
        return ReportRange(start: start, end: yearRange(today: today, calendar: calendar).end)
    }

    /// The whole of this year, which is what the headline and "Where it went" cover.
    static func yearRange(today: Date, calendar: Calendar = .current) -> ReportRange {
        guard let year = calendar.dateInterval(of: .year, for: today) else { return ReportRange(start: today, end: today) }
        return ReportRange(start: year.start, end: calendar.date(byAdding: .day, value: -1, to: year.end) ?? today)
    }

    /// Builds the Dashboard from the monthly totals, this year's categories, the latest log lines and whether any entry exists.
    init(months rows: [PeriodTotals], categories: [NamedAmount], activities: [Activity], hasEntries: Bool, today: Date,
         calendar: Calendar = .current) {
        let months = PeriodTotals.everyMonth(in: Self.range(today: today, calendar: calendar), from: rows, calendar: calendar)
        let current = String(ServerDate.day(from: today, timeZone: calendar.timeZone).prefix(7))
        let thisYear = months.filter { $0.period.prefix(4) == current.prefix(4) }
        year = Int(current.prefix(4)) ?? 0
        income = thisYear.map(\.income).reduce(0, +)
        expense = -thisYear.map(\.expense).reduce(0, +)
        profit = thisYear.map(\.profit).reduce(0, +)
        trend = Array(months.filter { $0.period <= current }.suffix(Self.trendLength))
        topExpenses = categories.filter { $0.amount < 0 }.sorted { ($0.amount, $0.name) < ($1.amount, $1.name) }
            .prefix(Self.topExpenseCount).map { NamedAmount(name: $0.name, amount: -$0.amount) }
        self.activities = activities
        isFirstRun = !hasEntries
    }

    // MARK: The headline

    /// The stretch of time the headline adds up.
    enum Span: String, CaseIterable, Sendable, Identifiable {
        case month
        case quarter
        case year

        var id: String { rawValue }

        /// The word in the chooser.
        var title: String { rawValue.capitalized }

        /// How the headline ends.
        var words: String { "this \(rawValue)." }
    }

    /// Income, expenses (positive) and profit of the current month, quarter or year.
    func totals(for span: Span) -> (income: Decimal, expense: Decimal, profit: Decimal) {
        guard span != .year, let current = trend.last, let month = current.month else { return (income, expense, profit) }
        let quarter = (month - 1) / 3
        let months = span == .month ? [current] : trend.filter { $0.year == current.year && (($0.month ?? 0) - 1) / 3 == quarter }
        return (months.map(\.income).reduce(0, +), -months.map(\.expense).reduce(0, +), months.map(\.profit).reduce(0, +))
    }

    /// How the headline starts: "You made", "You lost", or "You broke even" when there is nothing to show a figure for.
    static func lead(profit: Decimal) -> String { profit > 0 ? "You made" : profit < 0 ? "You lost" : "You broke even" }

    /// The whole headline in one sentence, as VoiceOver reads it: "You made $2,176.12 this year."
    func headline(for span: Span, in account: Account?) -> String {
        let profit = totals(for: span).profit
        guard profit != 0 else { return "\(Self.lead(profit: profit)) \(span.words)" }
        return "\(Self.lead(profit: profit)) \(Money.text(profit, in: account, sign: .none)) \(span.words)"
    }

    /// One sentence about how this month is going, picked from what is most worth knowing.
    func insight(in account: Account?) -> String {
        guard let month = trend.last else { return "" }
        let earlier = trend.dropLast().last
        /// An amount without sign or cents, as it reads in a sentence.
        func money(_ amount: Decimal) -> String { Money.text(abs(amount), in: account, sign: .none, cents: false) }

        if !month.hasEntries {
            let nothing = "Nothing in the books for \(month.monthName) yet."
            guard let earlier, earlier.hasEntries else { return nothing }
            return "\(nothing) \(Self.ended(earlier, money: money))"
        }
        let others = trend.dropLast().filter { $0.year == month.year && $0.hasEntries }
        if month.profit > 0, !others.isEmpty, others.allSatisfy({ $0.profit < month.profit }) {
            return "\(month.monthName) is your best month of \(month.year) so far, \(money(month.profit)) ahead."
        }
        if let earlier, earlier.hasEntries, month.profit > earlier.profit {
            return "\(month.monthName) is running \(money(month.profit - earlier.profit)) better than \(earlier.monthName)."
        }
        if month.profit < 0 {
            return "\(month.monthName) has cost \(money(month.profit)) more than it brought in so far."
        }
        let ahead = month.profit == 0 ? "\(month.monthName) is breaking even so far." : "\(month.monthName) is \(money(month.profit)) ahead so far."
        guard let earlier, earlier.hasEntries else { return ahead }
        return "\(ahead) \(Self.ended(earlier, money: money))"
    }

    /// How a finished month turned out, as a sentence.
    private static func ended(_ month: PeriodTotals, money: (Decimal) -> String) -> String {
        if month.profit == 0 { return "\(month.monthName) broke even." }
        return "\(month.monthName) ended \(money(month.profit)) \(month.profit > 0 ? "ahead" : "behind")."
    }

    /// "Good morning, Jane." for the time of day. Without a name it greets nobody in particular.
    static func greeting(name: String, at date: Date, calendar: Calendar = .current) -> String {
        let hour = calendar.component(.hour, from: date)
        let words = hour < 5 ? "Good evening" : hour < 12 ? "Good morning" : hour < 17 ? "Good afternoon" : "Good evening"
        let name = name.trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? "\(words)." : "\(words), \(name)."
    }
}

extension PeriodTotals {
    private static let monthNames = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
                                     "November", "December"]

    /// Whether anything was booked in the period.
    var hasEntries: Bool { income != 0 || expense != 0 }

    /// "December". English, like every date the app writes. Empty when the period is not a month.
    var monthName: String {
        guard let month, (1...12).contains(month) else { return "" }
        return Self.monthNames[month - 1]
    }

    /// "Dec", for the foot of a chart.
    var shortMonthName: String { String(monthName.prefix(3)) }

    /// "D", for the foot of a chart with many months.
    var monthLetter: String { String(monthName.prefix(1)) }

    /// "December 2026", for the head of a readout.
    var monthAndYear: String { "\(monthName) \(year)" }
}
