//
// MonthStoryTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Which month the Dashboard's chart circles, and how it reads a month out.
@MainActor
struct MonthStoryTests {
    /// The pen starts on the month with the highest gain, and on none when no month gained.
    @Test func bestMonth() {
        let months = [PeriodTotals(period: "2026-10", income: 500, expense: -100, profit: 400),
                      PeriodTotals(period: "2026-11", income: 900, expense: -100, profit: 800),
                      PeriodTotals(period: "2026-12", income: 0, expense: -50, profit: -50)]
        #expect(MonthStory.best(of: months) == 1)
        #expect(MonthStory.best(of: [PeriodTotals(period: "2026-12", income: 0, expense: -50, profit: -50)]) == nil)
        #expect(MonthStory.best(of: []) == nil)
    }

    /// VoiceOver hears a month as money in, money out and what was left, with a loss called a loss.
    @Test func readout() {
        let gain = PeriodTotals(period: "2026-11", income: 2400, expense: -1910.7, profit: 489.3)
        #expect(MonthStory.sentence(gain, in: nil) == "In $2,400.00, out $1,910.70, profit $489.30")
        let loss = PeriodTotals(period: "2026-01", income: 100, expense: -350, profit: -250)
        #expect(MonthStory.sentence(loss, in: nil) == "In $100.00, out $350.00, loss $250.00")
    }

    /// The figure parts its cents from the rest, wherever the currency puts its sign.
    @Test func figureParts() {
        #expect(Figure.split("$2,176.12") == ("$2,176", ".12"))
        #expect(Figure.split("1.240,20\u{a0}€") == ("1.240\u{a0}€", ",20"))
        #expect(Figure.split("$2,176") == ("$2,176", ""))
        #expect(Figure.split("¥1,240") == ("¥1,240", ""))
    }
}
