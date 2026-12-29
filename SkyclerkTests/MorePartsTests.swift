//
// MorePartsTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Covers what the screens under More share.
@MainActor
struct MorePartsTests {
    /// Only the user the account names as its owner is treated as one.
    @Test func ownerGating() async {
        let app = Make.app(StubTransport(body: Fixtures.user))
        #expect(!app.isAccountOwner)
        await app.refresh()
        #expect(app.isAccountOwner)
        app.accountRenamed(Account(id: 7, ownerID: 99, name: "First"))
        #expect(!app.isAccountOwner)
    }

    /// A failed change is explained in a dialog, a good one is silent.
    @Test func failuresAreExplained() async {
        let app = Make.app(StubTransport())
        #expect(await app.succeeds {})
        #expect(app.overlays.items.isEmpty)
        async let worked = app.succeeds { throw APIError.server(status: 400, message: "Nope.", fields: [:]) }
        let alert = await answer(app)
        #expect(alert.title == "Oops!" && alert.message == "Nope.")
        #expect(await worked == false)
    }

    /// A failed reload keeps what is on screen, a failed first load says why.
    @Test func loaderKeepsItsValue() async {
        let app = Make.app(StubTransport())
        let loader = AccountLoader<Int>()
        await loader.load(app) { throw APIError.server(status: 500, message: "Down.", fields: [:]) }
        #expect(loader.value == nil && loader.errorMessage == "Down.")
        await loader.load(app) { 1 }
        #expect(loader.value == 1 && loader.errorMessage == nil)
        await loader.load(app) { throw APIError.server(status: 500, message: "Down.", fields: [:]) }
        #expect(loader.value == 1 && loader.errorMessage == nil)
    }

    /// An answer that arrives after a switch of accounts is dropped, and the other account starts empty.
    @Test func loaderBelongsToOneAccount() async {
        let app = Make.app(StubTransport(body: Fixtures.user))
        await app.refresh()
        let loader = AccountLoader<Int>()
        await loader.load(app) { 1 }
        await loader.load(app) {
            await app.switchAccount(to: 8)
            return 2
        }
        #expect(loader.value == 1)
        await loader.load(app) { throw APIError.server(status: 500, message: "Down.", fields: [:]) }
        #expect(loader.value == nil && loader.errorMessage == "Down.")
    }

    /// Someone without a name is listed by email.
    @Test func listName() throws {
        var user = try JSONDecoder().decode(User.self, from: Data(#"{"id":1,"email":"tester@example.com"}"#.utf8))
        #expect(user.listName == "tester@example.com")
        user.firstName = "Tess"
        #expect(user.listName == "Tess")
    }

    /// Days carry their year only when it is another one.
    @Test func days() {
        let now = Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 12))!
        #expect(MoreDate.day(now, now: now) == "Dec 24")
        #expect(MoreDate.day(now.addingTimeInterval(20 * 86_400), now: now) == "Jan 13, 2027")
    }

    /// The email check catches slips without judging unusual addresses.
    @Test(arguments: [("a@b.co", true), ("first+tag@mail.example.com", true), ("a@b", false), ("a b@c.co", false), ("", false), ("@b.co", false)])
    func emails(text: String, isEmail: Bool) { #expect(FormCheck.isEmail(text) == isEmail) }

    /// Waits for the top alert and presses its first button.
    private func answer(_ app: AppModel) async -> AlertModel {
        #expect(await Make.eventually { !app.overlays.items.isEmpty })
        guard case let .alert(alert) = app.overlays.items.last?.layer else {
            Issue.record("No alert")
            return AlertModel(title: "", buttons: [])
        }
        alert.close(0)
        return alert
    }
}
