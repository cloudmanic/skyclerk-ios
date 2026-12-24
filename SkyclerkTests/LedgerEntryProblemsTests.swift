//
// LedgerEntryProblemsTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Where the editor shows what went wrong.
struct LedgerEntryProblemsTests {
    /// Known fields keep their message; the rest goes to a dialog.
    @Test func sorting() {
        let (fields, rest) = EntryProblems.read(APIError.server(status: 400, message: nil, fields: [
            "amount": "The amount field is required.", "contact": "A name is required.", "files": "Too many."]))
        #expect(fields[.amount] == "The amount field is required." && fields[.contact] == "A name is required." && fields[.category] == nil)
        #expect(fields.first == .contact && rest == "Too many.")
    }

    /// Fields alone need no dialog, and an error without fields always gives one.
    @Test func dialogs() {
        #expect(EntryProblems.read(APIError.server(status: 400, message: nil, fields: ["category": "Required."])).rest == nil)
        #expect(EntryProblems.read(APIError.server(status: 500, message: nil, fields: [:])).rest == "Something went wrong. Please try again.")
        #expect(EntryProblems.read(APIError.network).rest == APIError.network.userMessage)
    }

    /// The picker finds a contact by company or person and sorts by the name on screen.
    @MainActor @Test func contactSearch() {
        let contacts = [Contact(id: 1, name: "", firstName: "Sam", lastName: "Rivera"), Contact(id: 2, name: "acme", firstName: "Jo", lastName: "Hill"),
                        Contact(id: 3, name: "Zeta")]
        #expect(ContactPickerScreen.matches(contacts, search: "").map(\.id) == [2, 1, 3])
        #expect(ContactPickerScreen.matches(contacts, search: "sam riv ").map(\.id) == [1])
        #expect(ContactPickerScreen.matches(contacts, search: "hill").map(\.id) == [2])
    }
}
