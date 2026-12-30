//
// ModelTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Decoding of the server's JSON.
struct ModelTests {
    /// Decodes a fixture the way the client does.
    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONCoding.decoder().decode(type, from: Data(json.utf8))
    }

    /// A user arrives with their accounts in order.
    @Test func user() throws {
        let user = try decode(User.self, Fixtures.user)
        #expect(user.firstName == "Jane" && user.accounts.map(\.name) == ["First", "Second"])
        #expect(user.accounts[0].ownerID == 3)
    }

    /// The star is read, and a server that does not know stars means no star.
    @Test func accountStar() throws {
        #expect(try decode(Account.self, #"{"id":7,"owner_id":3,"name":"First","starred":true}"#).isStarred)
        #expect(try !decode(Account.self, #"{"id":7,"owner_id":3,"name":"First","starred":false}"#).isStarred)
        #expect(try !decode(Account.self, #"{"id":7,"owner_id":3,"name":"First"}"#).isStarred)
    }

    /// Every part of an entry is read, and the stored category type "1" means expense.
    @Test func ledgerEntry() throws {
        let entry = try decode(LedgerEntry.self, Fixtures.ledger)
        #expect(entry.amount == Decimal(string: "-45.67"))
        #expect(entry.isExpense && entry.category.kind == .expense)
        #expect(entry.contact.displayName == "Sam Rivera")
        #expect(entry.coordinate == Coordinate(latitude: 45.5, longitude: -122.6))
        #expect(entry.labels.map(\.name) == ["Office"])
        #expect(entry.files[0].url?.absoluteString == "https://files.example.com/a?x=1&y=2")
        #expect(entry.date == Date(timeIntervalSince1970: 1_772_742_600))
    }

    /// Go writes null for empty lists, and 0 for an unknown position.
    @Test func ledgerEntryWithNulls() throws {
        let entry = try decode(LedgerEntry.self, #"{"id":1,"date":"2026-01-01T00:00:00Z","amount":5,"lat":0,"lon":0,"labels":null,"files":null}"#)
        #expect(entry.labels.isEmpty && entry.files.isEmpty && entry.coordinate == nil)
    }

    /// `/categories` spells types out.
    @Test func categoryTypes() throws {
        let rows = try decode([Skyclerk.Category].self, #"[{"id":1,"name":"A","type":"income"},{"id":2,"name":"B","type":"expense"},{"id":3,"name":"C","type":"2"}]"#)
        #expect(rows.map(\.kind) == [.income, .expense, .income])
    }

    /// Empty file links do not break a receipt.
    @Test func receipt() throws {
        let receipt = try decode(Receipt.self, Fixtures.receipt)
        #expect(receipt.contact == "Cafe" && receipt.file.thumbnailURL == nil && receipt.status == "Processed")
    }

    /// Go's zero time means there is no trial.
    @Test func billing() throws {
        let billing = try decode(Billing.self, Fixtures.billing)
        #expect(billing.processor == .apple && billing.trialExpires == nil && !billing.isTrial)
        #expect(try decode(Billing.self, #"{"payment_processor":"Paddle"}"#).processor == .unknown)
    }

    /// Only a two-word name is split; the server insists on a last name.
    @Test(arguments: [("Jane Doe", "Jane", "Doe"), ("Jane", "Jane", "Unknown"), ("Jane van Doe", "Jane van Doe", "Unknown")])
    func nameSplit(name: String, first: String, last: String) {
        let parts = RegisterRequest.split(name: name)
        #expect(parts.first == first && parts.last == last)
    }

    /// Every contact field and the signed picture link.
    @Test func contact() throws {
        let contact = try decode(Contact.self, Fixtures.contact)
        #expect(contact.displayName == "Acme" && contact.personName == "Sam Rivera")
        #expect([contact.address, contact.city, contact.state, contact.zip, contact.country] == ["1 Main St", "Portland", "OR", "97201", "US"])
        #expect([contact.phone, contact.fax, contact.website, contact.accountNumber] == ["555-0100", "555-0101", "https://acme.example.com", "A-1"])
        #expect([contact.twitter, contact.facebook, contact.linkedin] == ["acme", "acmefb", "acmeli"])
        #expect(contact.avatarURL?.absoluteString == "https://files.example.com/p?a=1&b=2")
        #expect(try decode(Contact.self, #"{"id":1,"avatar_url":""}"#).avatarURL == nil)
    }

    /// Labels and position arrive as text, and zero means there is none.
    @Test func processedReceipt() throws {
        let receipt = try decode(Receipt.self, Fixtures.processedReceipt)
        #expect(receipt.state == .processed && receipt.amount == Decimal(string: "-12.5") && receipt.labels == ["Client A", "Travel"])
        #expect(receipt.note == "Lunch" && receipt.ledgerID == 41 && receipt.addedByID == 3)
        #expect(receipt.coordinate == Coordinate(latitude: 45.5, longitude: -122.6) && receipt.processedAt != nil)
        #expect(receipt.file.isPDF && receipt.file.size == 2048)
        let pending = try decode(Receipt.self, #"{"id":1,"status":"Pending","labels":"","lat":"","lon":"","ledger_id":0,"processed_at":"0001-01-01T00:00:00Z"}"#)
        #expect(pending.state == .pending && pending.labels.isEmpty && pending.coordinate == nil && pending.ledgerID == nil && pending.processedAt == nil)
        #expect(try decode(ReceiptUsage.self, #"{"count":3}"#).count == 3)
    }

    /// Only an entry that still exists can be opened.
    @Test func activities() throws {
        let rows = try decode([Activity].self, Fixtures.activities)
        #expect(rows.map(\.subject) == [.income, .expense, .receipt] && rows.map(\.change) == [.created, .deleted, .created])
        #expect(rows.map(\.opensEntry) == [true, false, false] && rows.map(\.ledgerID) == [41, 40, nil])
        #expect(rows[0].userName == "Jane" && rows[0].amount == Decimal(string: "123.45") && rows[2].receiptID == 13)
    }

    /// Expenses follow from a profit, which the server rounds correctly, and otherwise stay as sent.
    @Test func ledgerTotals() throws {
        let profit = try decode(LedgerTotals.self, #"{"expense":-10675.47,"income":12851.6,"profit":2176.12}"#)
        #expect(profit.expense == Decimal(string: "-10675.48"))
        let loss = try decode(LedgerTotals.self, #"{"expense":-20.5,"income":10,"profit":-10.5}"#)
        #expect(loss == LedgerTotals(income: 10, expense: Decimal(string: "-20.5")!, profit: Decimal(string: "-10.5")!))
    }

    /// The filter lists, also when the server writes null.
    @Test func ledgerSummary() throws {
        let summary = try decode(LedgerSummary.self, Fixtures.summary)
        #expect(summary.years.map(\.year) == [2026] && summary.labels.map(\.count) == [3] && summary.categories.map(\.name) == ["Supplies"])
        #expect(try decode(LedgerSummary.self, #"{"years":null,"labels":null,"categories":null}"#) == .empty)
    }

    /// A list that matches neither the search nor the labels shows that the server skipped them.
    @Test func ignoredFilter() throws {
        let rows = [try decode(LedgerEntry.self, Fixtures.ledger)]
        #expect(!LedgerFilter(search: "riv").wasIgnored(in: rows) && LedgerFilter(search: "acme").wasIgnored(in: rows))
        #expect(!LedgerFilter(search: "a%e").wasIgnored(in: rows) && !LedgerFilter(search: "acme").wasIgnored(in: []))
        #expect(!LedgerFilter(labels: [.init(id: 2, name: "")]).wasIgnored(in: rows))
        #expect(LedgerFilter(labels: [.init(id: 3, name: "")]).wasIgnored(in: rows))
    }

    /// Reports lose their binary fractions and get the months the server leaves out.
    @Test func reports() throws {
        let rows = try decode([PeriodTotals].self, #"[{"date":"2026-02","profit":2176.120000000001,"income":3000,"expense":-823.88}]"#)
        #expect(rows[0].profit == Decimal(string: "2176.12") && rows[0].month == 2 && rows[0].year == 2026)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let range = ReportRange.yearToDate(Date(timeIntervalSince1970: 1_772_742_600), calendar: calendar)
        let months = PeriodTotals.everyMonth(in: range, from: rows, calendar: calendar)
        #expect(months.map(\.period) == ["2026-01", "2026-02", "2026-03"] && months.map(\.profit) == [0, rows[0].profit, 0])
        #expect(PeriodTotals(period: "2026-Q4").month == nil && PeriodTotals(period: "2026").year == 2026)
        #expect(try decode([NamedAmount].self, #"[{"name":"Rent","amount":-200.004}]"#) == [NamedAmount(name: "Rent", amount: -200)])
    }

    /// Users, invites and the billing history.
    @Test func peopleAndInvoices() throws {
        let user = try decode(User.self, #"{"id":4,"first_name":"Sam","last_name":"Rivera","email":"s@example.com","accounts":null,"last_activity":"2026-12-01T08:00:00Z"}"#)
        #expect(user.accounts.isEmpty && user.lastActivity != nil)
        let invite = try decode(Invite.self, #"{"id":2,"email":"n@example.com","first_name":"Nina","last_name":"A","message":"Hi","created_at":"2026-12-01T08:00:00Z","expires_at":"2026-12-08T08:00:00Z"}"#)
        #expect(invite.firstName == "Nina" && invite.message == "Hi" && invite.expiresAt != nil)
        let rows = try decode([BillingInvoice].self, #"[{"date":"2026-12-05T00:00:00Z","amount":6,"transaction":"Payment","payment_method":"Visa","invoice_url":""}]"#)
        #expect(rows[0].amount == 6 && rows[0].paymentMethod == "Visa" && rows[0].invoiceURL == nil)
    }

    /// Usage counts are read but never sent.
    @Test func usageCounts() throws {
        #expect(try decode(Skyclerk.Category.self, #"{"id":1,"name":"A","type":"income","count":4}"#).count == 4)
        #expect(try decode(LedgerLabel.self, #"{"id":1,"account_id":7,"name":"A","count":5}"#).count == 5)
    }

    /// The type comes from the content, and what the server would refuse is refused before sending.
    @Test func chosenFile() throws {
        #expect(try UploadFile(data: Data([0x89, 0x50, 0x4E, 0x47, 0]), name: "a.jpg").contentType == "image/png")
        #expect(try UploadFile(data: Data([0xFF, 0xD8, 0xFF, 0]), name: "").name == "file.jpeg")
        #expect(try UploadFile(data: Data("GIF89a".utf8), name: "a").contentType == "image/gif")
        #expect(throws: APIError.self) { try UploadFile(data: Data("hello".utf8), name: "a.pdf") }
        #expect(throws: APIError.self) { try UploadFile(data: Data(count: UploadFile.maxBytes + 1), name: "a.pdf") }
    }

    /// Each currency comes with one valid locale.
    @Test func currencies() {
        #expect(Currency.all.count == 151 && Set(Currency.all.map(\.code)).count == 151)
        #expect(Currency.named("EUR") == Currency(code: "EUR", locale: "en-DE", name: "Euro") && Currency.named("XXX") == nil)
    }
}
