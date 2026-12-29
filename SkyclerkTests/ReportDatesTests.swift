//
// ReportDatesTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The days a report covers: the quick ranges and moving either end.
struct ReportDatesTests {
    /// Each quick range, seen from a day in the middle of a month.
    @Test func presets() {
        let today = Sample.date("2026-03-15T17:30:00Z")
        let ranges = ReportPreset.allCases.map { $0.range(today: today, calendar: Sample.calendar) }
        #expect(ranges == [Sample.range("2026-03-01", "2026-03-15"), Sample.range("2026-02-01", "2026-02-28"),
                           Sample.range("2026-01-01", "2026-03-15"), Sample.range("2025-01-01", "2025-12-31")])
        #expect(ReportPreset.allCases.map(\.title) == ["This month", "Last month", "This year", "Last year"])
        #expect(ReportPreset.allCases.map { $0.label(today: today, calendar: Sample.calendar) } == ["Mar", "Feb", "2026", "2025"])
    }

    /// Last month in January is last year's December.
    @Test func lastMonthAcrossTheYear() {
        let range = ReportPreset.lastMonth.range(today: Sample.date("2026-01-09"), calendar: Sample.calendar)
        #expect(range == Sample.range("2025-12-01", "2025-12-31"))
    }

    /// Moving one end past the other takes the other along, so the range never runs backwards.
    @Test func endsFollowEachOther() {
        var range = Sample.range("2026-01-01", "2026-03-15")
        range.setStart(Sample.date("2026-02-10T15:00:00Z"), calendar: Sample.calendar)
        #expect(range == Sample.range("2026-02-10", "2026-03-15"))
        range.setStart(Sample.date("2026-04-02"), calendar: Sample.calendar)
        #expect(range == Sample.range("2026-04-02", "2026-04-02"))
        range.setEnd(Sample.date("2026-03-01"), calendar: Sample.calendar)
        #expect(range == Sample.range("2026-03-01", "2026-03-01"))
        range.setEnd(Sample.date("2026-03-20"), calendar: Sample.calendar)
        #expect(range == Sample.range("2026-03-01", "2026-03-20"))
    }

    /// The head of a report names both days.
    @Test func text() {
        #expect(Sample.range("2026-01-01", "2026-12-24").text(calendar: Sample.calendar) == "Jan 1, 2026 – Dec 24, 2026")
    }
}
