//
// ActivityRowTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// How a line of the log reads as a row, and where a tap on it leads.
struct ActivityRowTests {
    /// An entry shows its contact and amount, says who did what, and opens the entry while it exists.
    @Test func entries() {
        let added = ActivityLine(Sample.activity())
        #expect(added.title == "Acme Design" && added.amount == Decimal(string: "123.45") && added.detail == "Added by Jane")
        #expect(added.stamp == "Income" && added.stampTone == .green && added.front == .contact("Acme Design"))
        #expect(added.target == .entry(41) && !added.isDeleted && !added.titleIsSentence)

        let changed = ActivityLine(Sample.activity(action: "expense", change: "update", amount: "-79", user: ""))
        #expect(changed.detail == "Changed" && changed.stamp == "Expense" && changed.stampTone == .red && changed.amount == -79)

        let deleted = ActivityLine(Sample.activity(action: "expense", change: "delete", amount: "-5", opens: false))
        #expect(deleted.detail == "Deleted by Jane" && deleted.isDeleted && deleted.target == nil)
    }

    /// A receipt says what became of it and leads to Snap!Clerk.
    @Test func receipts() {
        let sent = ActivityLine(Sample.activity(action: "snapclerk", change: "create", name: "", amount: "0", ledger: 0, opens: false, receipt: 13))
        #expect(sent.title == "Receipt sent in" && sent.detail == "By Jane" && sent.amount == nil)
        #expect(sent.stamp == "Snap!Clerk" && sent.stampTone == .blue && sent.front == .receipt(isRejected: false) && sent.target == .snapClerk)

        let processed = ActivityLine(Sample.activity(action: "snapclerk", change: "update", name: "", amount: "0", ledger: 41, receipt: 13))
        #expect(processed.title == "Receipt turned into an entry" && processed.front == .receipt(isRejected: false) && processed.detail.isEmpty)

        let rejected = ActivityLine(Sample.activity(action: "snapclerk", change: "update", name: "", amount: "0", ledger: 0, opens: false, receipt: 13))
        #expect(rejected.title == "Receipt could not be read" && rejected.front == .receipt(isRejected: true) && rejected.target == .snapClerk)
    }

    /// Anything the app has no row for falls back on the server's own sentence.
    @Test func unknownLines() {
        let contact = ActivityLine(Sample.activity(action: "contact", name: "", amount: "0", ledger: 0, opens: false, message: "Jane added a contact."))
        #expect(contact.title == "Jane added a contact." && contact.titleIsSentence && contact.stamp == "Contacts")
        #expect(contact.detail == "By Jane" && contact.target == nil && contact.front == .icon("person.crop.square"))

        let other = ActivityLine(Sample.activity(action: "mystery", name: "", amount: "0", user: "", ledger: 0, opens: false, message: ""))
        #expect(other.title == "Something changed" && other.stamp == "Other" && other.detail.isEmpty)

        let nameless = ActivityLine(Sample.activity(name: "", message: "Jane created an income ledger entry of 5.00 from ."))
        #expect(nameless.titleIsSentence && nameless.amount == nil && nameless.target == .entry(41))
    }

    /// A list grouped by day shows the time; a short list of the latest shows the day once it is not today.
    @Test func time() {
        let now = Sample.date("2026-12-23T20:00:00Z")
        let locale = Locale(identifier: "en_US")
        /// The text for a moment, with narrow spaces made plain.
        func text(_ moment: String, day: Bool) -> String {
            ActivityLine.time(Sample.date(moment), day: day, now: now, calendar: Sample.calendar, locale: locale)
                .replacingOccurrences(of: "\u{202f}", with: " ")
        }
        #expect(text("2026-12-23T16:12:00Z", day: false) == "4:12 PM")
        #expect(text("2026-12-22T09:05:00Z", day: false) == "9:05 AM")
        #expect(text("2026-12-23T16:12:00Z", day: true) == "4:12 PM")
        #expect(text("2026-12-22T09:05:00Z", day: true) == "Yesterday")
        #expect(text("2026-12-05T09:05:00Z", day: true) == "Dec 5")
        #expect(text("2025-11-30T09:05:00Z", day: true) == "Nov 30, 2025")
    }
}
