//
// EntryDraftTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// What the add screens send.
@MainActor
struct EntryDraftTests {
    /// Expenses are negative, whatever was typed.
    @Test func sign() {
        let draft = EntryDraft(kind: .expense)
        draft.amountText = "12.50"
        #expect(draft.request(accountID: 7, locale: Locale(identifier: "en_US")).amount == Decimal(string: "-12.5"))
        #expect(draft.request(accountID: 7).category == Category(id: 0, name: "", kind: .expense))
    }

    /// Typing over a picked contact makes it a new one.
    @Test func pickThenType() {
        let draft = EntryDraft(kind: .income)
        draft.pick(Contact(id: 5, name: "", firstName: "Sam", lastName: "Rivera"))
        #expect(draft.contactText == "Sam Rivera" && draft.contact.id == 5)
        draft.contactText = "Someone Else"
        #expect(draft.contact == Contact(id: 0, name: "Someone Else"))
    }

    /// The chosen day is kept and the clock is filled in.
    @Test func dayAndTime() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let day = try #require(ServerDate.parse("2026-03-05T12:00:00-08:00"))
        let now = try #require(ServerDate.parse("2026-12-22T21:15:30-08:00"))
        #expect(ServerDate.string(from: EntryDraft.combine(day: day, time: now, calendar: calendar)) == "2026-03-06T05:15:30.000Z")
    }
}
