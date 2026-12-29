//
// DashboardBooksTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// What the Dashboard works out from the server's rows: the year, the chart series, the top expenses and the words.
struct DashboardBooksTests {
    /// Books for a day, from monthly rows of (period, income, expense).
    private func books(_ rows: [(String, Decimal, Decimal)], categories: [NamedAmount] = [], hasEntries: Bool = true,
                       today: String = "2026-12-23") -> DashboardBooks {
        DashboardBooks(months: rows.map { PeriodTotals(period: $0.0, income: $0.1, expense: $0.2, profit: $0.1 + $0.2) },
                       categories: categories, activities: [], hasEntries: hasEntries, today: Sample.date(today), calendar: Sample.calendar)
    }

    /// The server is asked for twelve months back and on to the end of the year.
    @Test func rangeCoversTheTrendAndTheYear() {
        let range = DashboardBooks.range(today: Sample.date("2026-03-15"), calendar: Sample.calendar)
        #expect(range == Sample.range("2025-03-01", "2026-12-31"))
        #expect(DashboardBooks.yearRange(today: Sample.date("2026-03-15"), calendar: Sample.calendar) == Sample.range("2026-01-01", "2026-12-31"))
    }

    /// The trend is thirteen months ending with this one, with empty months filled in.
    @Test func chartSeries() {
        let books = books([("2025-03", 10, 0), ("2025-12", 100, -40), ("2026-02", 50, -80), ("2026-06", 7, 0)], today: "2026-03-15")
        #expect(books.trend.count == 13)
        #expect(books.trend.first?.period == "2025-03" && books.trend.last?.period == "2026-03")
        #expect(books.trend.map(\.profit) == [10, 0, 0, 0, 0, 0, 0, 0, 0, 60, 0, -30, 0])
    }

    /// The year in the headline is this year only, and counts entries dated later in it, as the ledger's total does.
    @Test func yearTotals() {
        let books = books([("2025-12", 100, -40), ("2026-02", 50, -80), ("2026-06", 7, 0)], today: "2026-03-15")
        #expect(books.year == 2026)
        #expect(books.income == 57 && books.expense == 80 && books.profit == -23)
    }

    /// "Where it went" lists expenses only, largest first, as positive amounts, and no more than five.
    @Test func topExpenses() {
        let categories = [("Sales", 900), ("Rent", -2400), ("Meals", -30), ("Software", -1243.7), ("Travel", -400), ("Ads", -320),
                          ("Supplies", -10), ("Labor", -4800)].map { NamedAmount(name: $0.0, amount: Decimal($0.1)) }
        let top = books([], categories: categories).topExpenses
        #expect(top.map(\.name) == ["Labor", "Rent", "Software", "Travel", "Ads"])
        #expect(top.first?.amount == 4800)
    }

    /// An account without any entry is a first run, whatever the reports say.
    @Test func firstRun() {
        #expect(books([], hasEntries: false).isFirstRun)
        #expect(!books([], hasEntries: true).isFirstRun)
    }

    /// The headline says what was made or lost in the account's currency, and never shows a figure for nothing.
    @Test func headline() {
        let gain = books([("2026-11", 12851.60, -10675.48)])
        #expect(gain.headline(for: .year, in: nil) == "You made $2,176.12 this year.")
        let loss = books([("2026-11", 100, -1340.2)])
        #expect(loss.headline(for: .year, in: nil) == "You lost $1,240.20 this year.")
        #expect(loss.headline(for: .year, in: Sample.euros) == "You lost 1.240,20\u{a0}€ this year.")
        #expect(books([]).headline(for: .year, in: nil) == "You broke even this year.")
        #expect(DashboardBooks.Span.allCases.map(\.title) == ["Month", "Quarter", "Year"])
    }

    /// The month and the quarter are added up from the months up to today; the year also counts what is dated later.
    @Test func spans() {
        let books = books([("2025-11", 900, 0), ("2026-09", 500, -100), ("2026-10", 300, -50), ("2026-11", 200, -20), ("2026-12", 40, -10)],
                          today: "2026-11-15")
        let month = books.totals(for: .month)
        #expect(month.income == 200 && month.expense == 20 && month.profit == 180)
        let quarter = books.totals(for: .quarter)
        #expect(quarter.income == 500 && quarter.expense == 70 && quarter.profit == 430)
        let year = books.totals(for: .year)
        #expect(year.income == 1040 && year.expense == 180 && year.profit == 860)
    }

    /// The handwritten line under the totals says the most useful thing about this month.
    @Test func insight() {
        #expect(books([]).insight(in: nil) == "Nothing in the books for December yet.")
        #expect(books([("2026-11", 500, 0)]).insight(in: nil) == "Nothing in the books for December yet. November ended $500 ahead.")
        #expect(books([("2026-11", 0, -120)]).insight(in: nil) == "Nothing in the books for December yet. November ended $120 behind.")
        #expect(books([("2026-10", 900, 0), ("2026-11", 500, 0), ("2026-12", 1500, -342.63)]).insight(in: nil)
            == "December is your best month of 2026 so far, $1,157 ahead.")
        #expect(books([("2026-10", 900, 0), ("2026-11", 100, 0), ("2026-12", 400, 0)]).insight(in: nil)
            == "December is running $300 better than November.")
        #expect(books([("2026-11", 900, 0), ("2026-12", 80, -200)]).insight(in: nil)
            == "December has cost $120 more than it brought in so far.")
        #expect(books([("2026-11", 900, 0), ("2026-12", 85, 0)]).insight(in: nil)
            == "December is $85 ahead so far. November ended $900 ahead.")
        #expect(books([("2026-12", 85, 0)]).insight(in: nil) == "December is $85 ahead so far.")
        #expect(books([("2026-12", 85, -85)]).insight(in: nil) == "December is breaking even so far.")
        #expect(books([("2026-10", 0, -50), ("2026-12", 20, 0)]).insight(in: Sample.euros)
            == "December is your best month of 2026 so far, 20\u{a0}€ ahead.")
    }

    /// A month can only be the best of its own year: last December does not count against this January.
    @Test func bestMonthLooksAtThisYearOnly() {
        let books = books([("2025-12", 9000, 0), ("2026-01", 50, 0)], today: "2026-01-20")
        #expect(books.insight(in: nil) == "January is $50 ahead so far. December ended $9,000 ahead.")
    }

    /// The greeting follows the clock and works without a name.
    @Test func greeting() {
        let cases = [("03:00", "Good evening, Jane."), ("08:00", "Good morning, Jane."), ("13:00", "Good afternoon, Jane."),
                     ("19:30", "Good evening, Jane.")]
        for (time, text) in cases {
            #expect(DashboardBooks.greeting(name: "Jane", at: Sample.date("2026-12-23T\(time):00Z"), calendar: Sample.calendar) == text)
        }
        #expect(DashboardBooks.greeting(name: " ", at: Sample.date("2026-12-23T08:00:00Z"), calendar: Sample.calendar) == "Good morning.")
    }

    /// Month names for chart feet and readouts.
    @Test func monthNames() {
        let month = PeriodTotals(period: "2026-09", income: 1)
        #expect(month.monthName == "September" && month.shortMonthName == "Sep" && month.monthLetter == "S")
        #expect(month.monthAndYear == "September 2026" && month.hasEntries)
        #expect(PeriodTotals(period: "2026-Q3").monthName.isEmpty && !PeriodTotals(period: "2026-09").hasEntries)
    }
}
