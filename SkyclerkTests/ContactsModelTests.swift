//
// ContactsModelTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Covers loading, sorting, searching and laying out the contacts.
@MainActor
struct ContactsModelTests {
    private let people = [
        Contact(id: 1, name: "", firstName: "Zoe", lastName: "Hart", email: "zoe@example.com"),
        Contact(id: 2, name: "acme", firstName: "Sam", lastName: "Rivera"),
        Contact(id: 3, name: "Écluse"),
        Contact(id: 4, name: "7th Street"),
    ]

    /// Pages are followed to the last one, and a contact on two of them is kept once.
    @Test func loadsEveryPage() async throws {
        let transport = StubTransport { request in
            let isFirst = request.url!.query()!.contains("page=1")
            return .init(body: isFirst ? #"[{"id":1,"name":"B"},{"id":2,"name":"C"}]"# : #"[{"id":2,"name":"C"},{"id":3,"name":"A"}]"#,
                         headers: ["X-Last-Page": isFirst ? "false" : "true"])
        }
        let contacts = try await ContactBook.loadAll(Make.app(transport).api)
        #expect(contacts.map(\.name) == ["A", "B", "C"] && transport.requests.count == 2)
    }

    /// People and companies sort together, whatever the case or accents.
    @Test func sortsAndGroups() {
        let sorted = ContactBook.sorted(people)
        #expect(sorted.map(\.id) == [4, 2, 3, 1])
        let sections = ContactBook.sections(sorted)
        #expect(sections.map(\.letter) == ["A", "E", "Z", "#"])
        #expect(sections.last?.contacts.map(\.id) == [4])
    }

    /// The search looks at the company, the person and the email.
    @Test func search() {
        #expect(ContactBook.matching(" ", in: people).count == 4)
        #expect(ContactBook.matching("sam riv", in: people).map(\.id) == [2])
        #expect(ContactBook.matching("ZOE@", in: people).map(\.id) == [1])
        #expect(ContactBook.matching("nobody", in: people).isEmpty)
    }

    /// Columns keep the order and are about equally long.
    @Test func columns() {
        #expect(ContactBook.columns([1, 2, 3, 4, 5], count: 2) == [[1, 2, 3], [4, 5]])
        #expect(ContactBook.columns([1, 2], count: 1) == [[1, 2]])
        #expect(ContactBook.columns([Int](), count: 2).isEmpty)
        #expect(ContactBook.columns([9, 1, 1], count: 2, weight: { $0 }) == [[9], [1, 1]])
    }

    /// The person is only named under a company.
    @Test func detail() {
        #expect(ContactBook.detail(of: people[0]) == "zoe@example.com")
        #expect(ContactBook.detail(of: people[1]) == "Sam Rivera")
        #expect(ContactBook.detail(of: people[2]) == nil)
        var contact = people[2]
        contact.phone = "503-555-0100"
        #expect(ContactBook.detail(of: contact) == "503-555-0100")
    }
}
