//
// UsersModelTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Covers who can be removed and what an invite needs.
@MainActor
struct UsersModelTests {
    /// Neither the owner nor the user themselves can be removed, and nobody while it is unclear who that is.
    @Test func removal() throws {
        let theo = try JSONDecoder().decode(User.self, from: Data(#"{"id":2,"email":"theo@example.com"}"#.utf8))
        #expect(AccountPeople.canRemove(theo, me: 1, owner: 1))
        #expect(AccountPeople.canRemove(theo, me: 1, owner: 3))
        #expect(!AccountPeople.canRemove(theo, me: 2, owner: 1))
        #expect(!AccountPeople.canRemove(theo, me: 1, owner: 2))
        #expect(!AccountPeople.canRemove(theo, me: nil, owner: 1))
        #expect(!AccountPeople.canRemove(theo, me: 1, owner: nil))
    }

    /// The message is the only thing that may be missing.
    @Test func inviteProblems() {
        var form = InviteForm()
        #expect(form.problem(.firstName) == "First name field is required.")
        #expect(form.problem(.lastName) == "Last name field is required.")
        #expect(form.problem(.email) == "Email field is required.")
        (form.firstName, form.lastName, form.email) = ("Nina", "Alvarez", "nina")
        #expect(form.problem(.email) == "Email address is not valid." && !form.isValid)
        form.email = " nina@example.com "
        #expect(form.isValid)
    }

    /// The invite is sent without stray spaces.
    @Test func inviteSends() async throws {
        let transport = StubTransport(status: 201, body: "{}")
        let app = Make.app(transport)
        var form = InviteForm()
        (form.firstName, form.lastName, form.email) = (" Nina", "Alvarez ", " nina@example.com ")
        try await form.send(app.api)
        let body = String(decoding: try #require(transport.requests.last?.httpBody), as: UTF8.self)
        #expect(body.contains(#""Nina""#) && body.contains(#""Alvarez""#) && body.contains(#""nina@example.com""#))
    }
}
