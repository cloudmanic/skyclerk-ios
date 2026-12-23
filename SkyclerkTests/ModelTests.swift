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
}
