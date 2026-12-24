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
    private let us = Locale(identifier: "en_US")

    /// A saved expense with everything filled in.
    private var saved: LedgerEntry {
        LedgerEntry(id: 41, date: Date(timeIntervalSince1970: 1_790_000_000), amount: -45.67, note: "Paper", latitude: 45.5, longitude: -122.6,
                    contact: Contact(id: 5, name: "", firstName: "Sam", lastName: "Rivera"), category: Category(id: 6, name: "Supplies", kind: .expense),
                    labels: [LedgerLabel(id: 2, name: "Office")], files: [Attachment(id: 9, name: "a.jpg")], addedByID: 3)
    }

    /// Expenses are negative, whatever was typed, and missing parts go out empty so the server can name them.
    @Test func sign() {
        let draft = EntryDraft(kind: .expense)
        draft.amountText = "12.50"
        let request = draft.request(accountID: 7, locale: us)
        #expect(request.amount == Decimal(string: "-12.5") && request.id == 0 && request.addedByID == 0)
        #expect(request.category == Category(id: 0, name: "", kind: .expense) && request.contact == Contact(id: 0, name: ""))
        let income = EntryDraft(kind: .income)
        income.amountText = "-12.50"
        #expect(income.request(accountID: 7, locale: us).amount == Decimal(string: "12.5"))
    }

    /// A picked contact is sent in full and an expense category with its stored type.
    @Test func pickedValuesInRequest() throws {
        let draft = EntryDraft(kind: .expense)
        draft.contact = Contact(id: 5, name: "", firstName: "Sam", lastName: "Rivera", email: "sam@example.com")
        draft.category = Category(id: 6, name: "Meals", kind: .expense)
        draft.amountText = "14.75"
        let data = try JSONEncoder().encode(draft.request(accountID: 7, locale: us))
        let body = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(body["contact"] as? NSDictionary == ["id": 5, "account_id": 7, "name": "", "first_name": "Sam", "last_name": "Rivera", "email": "sam@example.com"])
        #expect(body["category"] as? NSDictionary == ["id": 6, "account_id": 7, "name": "Meals", "type": "1"])
        #expect(body["amount"] as? Double == -14.75)
    }

    /// Opening a saved entry and saving it again changes nothing.
    @Test func editingKeepsEverything() {
        let entry = saved
        let draft = EntryDraft(editing: entry, locale: us)
        #expect(draft.kind == .expense && draft.amountText == "45.67" && !draft.hasChanges)
        #expect(draft.request(accountID: 7, locale: us) == LedgerEntryRequest(editing: entry, accountID: 7))
    }

    /// Edits reach the request, and an expense stays one.
    @Test func editingChanges() {
        let draft = EntryDraft(editing: saved, locale: us)
        draft.amountText = "1,200"
        draft.labels = []
        draft.files.remove(draft.files.items[0].id)
        #expect(draft.hasChanges)
        let request = draft.request(accountID: 7, locale: us)
        #expect(request.amount == -1200 && request.labels.isEmpty && request.files.isEmpty && request.id == 41 && request.addedByID == 3)
    }

    /// Another day keeps the entry's own time, and the same day keeps the date as it is.
    @Test func editingDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Los_Angeles")!
        let entry = saved
        let draft = EntryDraft(editing: entry, locale: us)
        draft.setDay(calendar.startOfDay(for: entry.date), calendar: calendar)
        #expect(draft.date == entry.date && !draft.hasChanges)
        let dayBefore = try #require(calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: entry.date)))
        draft.setDay(dayBefore, calendar: calendar)
        #expect(draft.request(accountID: 7, calendar: calendar, locale: us).date == entry.date.addingTimeInterval(-86_400))
    }

    /// A new form has nothing to lose, not even once the position is found.
    @Test func changes() {
        let draft = EntryDraft(kind: .income)
        draft.coordinate = Coordinate(latitude: 1, longitude: 2)
        #expect(!draft.hasChanges)
        draft.note = "Hi"
        #expect(draft.hasChanges)
    }

    /// Text that is no amount is caught here; an empty field is left to the server.
    @Test func amountProblem() {
        let draft = EntryDraft(kind: .income)
        #expect(draft.amountProblem(locale: us) == nil)
        draft.amountText = "1.2.3"
        #expect(draft.amountProblem(locale: us) == "Please enter an amount like 12.50.")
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
