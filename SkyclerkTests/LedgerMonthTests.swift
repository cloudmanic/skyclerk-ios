//
// LedgerMonthTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The months of the list and the words in its rows.
struct LedgerMonthTests {
    private let zone = TimeZone(identifier: "America/Los_Angeles")!

    /// An entry on a moment.
    private func entry(_ id: Int, _ date: String, _ amount: Decimal, category: String = "Sales") -> LedgerEntry {
        LedgerEntry(id: id, date: ServerDate.parse(date)!, amount: amount, contact: Contact(id: 1, name: "Acme"),
                    category: Category(id: 1, name: category, kind: .income))
    }

    /// Rows are split by month in the user's time zone, and the last month has a sum only when all rows are here.
    @Test func groups() {
        let rows = [entry(3, "2026-12-22T12:00:00-08:00", 420), entry(2, "2026-12-01T07:59:00Z", -20.5), entry(1, "2025-12-05T12:00:00-08:00", 5)]
        let now = ServerDate.parse("2026-12-23T12:00:00-08:00")!
        let months = LedgerMonth.group(rows, isComplete: false, now: now, timeZone: zone)
        #expect(months.map(\.id) == ["2026-12", "2026-11", "2025-12"])
        #expect(months.map(\.name) == ["December", "November", "December"] && months.map(\.isCurrent) == [true, false, false])
        #expect(months.map(\.net) == [420, Decimal(string: "-20.5"), nil])
        #expect(LedgerMonth.group(rows, isComplete: true, now: now, timeZone: zone).last?.net == 5)
        #expect(LedgerMonth.group([], isComplete: true).isEmpty)
    }

    /// The second line of a row, the sentence on the detail card and the counts.
    @Test func words() {
        let now = ServerDate.parse("2026-12-23T12:00:00-08:00")!
        let sale = entry(1, "2026-12-22T16:05:00-08:00", 420)
        #expect(EntryWords.meta(sale, timeZone: zone) == "Tue 22 · Sales")
        #expect(EntryWords.meta(entry(1, "2026-12-22T16:05:00-08:00", 420, category: ""), timeZone: zone) == "Tue 22")
        #expect(EntryWords.sentence(sale, now: now, timeZone: zone) == "earned on Tue, Dec 22")
        #expect(EntryWords.sentence(entry(1, "2025-12-22T16:05:00-08:00", -4), now: now, timeZone: zone) == "spent on Mon, Dec 22, 2025")
        #expect(EntryWords.day(sale.date, timeZone: zone) == "Tue, Dec 22, 2026")
        #expect(EntryWords.moment(sale.date, timeZone: zone).replacing("\u{202F}", with: " ") == "Dec 22, 2026 at 4:05 PM")
        #expect(EntryWords.count(1) == "1 entry" && EntryWords.count(1204) == "1,204 entries")
    }
}
