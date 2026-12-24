//
// AccountSettingsModelTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Covers the account's name and currency, adding, handing over, clearing and closing.
@MainActor
struct AccountSettingsModelTests {
    /// An empty name and a name already in use are refused before anything is sent.
    @Test func names() {
        #expect(AccountName.problem("  ") == "Account name can not be empty.")
        #expect(AccountName.problem(String(repeating: "a", count: 50)) == nil)
        #expect(AccountName.problem(String(repeating: "a", count: 51)) == "The name is too long.")
        let accounts = [Account(id: 1, ownerID: 1, name: "Juniper Studio")]
        #expect(AccountName.problem("", besides: accounts) == "Please enter an account name.")
        #expect(AccountName.problem(" juniper studio ", besides: accounts) == "Account name is already in use.")
        #expect(AccountName.problem("Side Project", besides: accounts) == nil)
    }

    /// A currency brings its locale, and choosing the current one changes nothing.
    @Test func currency() throws {
        let account = Account(id: 1, ownerID: 1, name: "A", locale: "es-US", currency: "USD")
        var form = AccountForm(account)
        #expect(!form.differs(from: account))
        form.choose(try #require(Currency.named("USD")))
        #expect(form.locale == "es-US")
        let euro = try #require(Currency.named("EUR"))
        form.choose(euro)
        #expect(form.currency == "EUR" && form.locale == euro.locale && form.differs(from: account))
        #expect(form.applied(to: account).ownerID == 1)
        #expect(Currency.all.count > 20)
    }

    /// The books reload when the currency changes, and not for a new name.
    @Test func savingReloadsForTheCurrencyOnly() async throws {
        let app = Make.app(server())
        await app.refresh()
        let before = app.booksVersion
        var form = AccountForm(try #require(app.activeAccount))
        form.name = "Renamed"
        try await form.save(app)
        #expect(app.activeAccount?.name == "Renamed" && app.booksVersion == before)
        form.choose(try #require(Currency.named("EUR")))
        try await form.save(app)
        #expect(app.activeAccount?.currency == "EUR" && app.booksVersion == before + 1)
    }

    /// A change the server answers as saved but does not keep is sent again until it is kept.
    @Test func savingAgainWhenTheChangeIsNotKept() async throws {
        let kept = Locked(#"{"id":7,"owner_id":3,"name":"Old","locale":"en-US","currency":"USD"}"#)
        let puts = Locked(0)
        let transport = StubTransport { request in
            guard request.httpMethod == "PUT" else { return .init(body: kept.value) }
            let sent = String(decoding: request.httpBody ?? Data(), as: UTF8.self)
            if puts.update({ $0 += 1; return $0 }) > 1 { kept.value = sent }
            return .init(body: sent)
        }
        let saved = try await Make.app(transport).api.updateAccount { $0.name = "New" }
        #expect(saved.name == "New" && puts.value == 2 && kept.value.contains("New"))
    }

    /// A name in use is asked for again, and the new account opens.
    @Test func addAccount() async {
        let transport = server()
        let app = Make.app(transport)
        await app.refresh()
        async let done: Void = app.addAccount()
        await answer(app, button: 1) { $0.fields[0].text = "second" }
        let again = await answer(app, button: 1) { $0.fields[0].text = "Third" }
        #expect(again.message == "Account name is already in use.")
        await done
        #expect(transport.requests.filter { $0.url!.path().hasSuffix("/account/new") }.count == 1)
        #expect(app.session.accountID == 9 && app.overlays.toast?.text == "Third is open.")
    }

    /// Closing asks first, then opens an account that is left.
    @Test func closeAccount() async {
        let transport = server()
        let app = Make.app(transport)
        await app.refresh()
        async let cancelled: Void = app.closeAccountAfterAsking()
        await answer(app, button: 0)
        await cancelled
        #expect(!transport.requests.contains { $0.url!.path().hasSuffix("/delete") })
        async let done: Void = app.closeAccountAfterAsking()
        await answer(app, button: 1)
        #expect(await answer(app).title == "Account closed")
        await done
        #expect(app.session.isSignedIn && app.session.accountID == 8)
        #expect(transport.requests.contains { $0.url!.path() == "/api/v3/7/account/delete" })
    }

    /// Closing the last account signs out and still says what happened.
    @Test func closeLastAccount() async {
        let app = Make.app(StubTransport(body: "[]"))
        async let done: Void = app.closeAccountAfterAsking()
        await answer(app, button: 1)
        #expect(await answer(app).title == "Account closed")
        await done
        #expect(!app.session.isSignedIn && app.router.flow == .signedOut)
    }

    /// Clearing keeps the account and reloads the books; backing out does nothing.
    @Test func clearAccount() async {
        let transport = server()
        let app = Make.app(transport)
        await app.refresh()
        let before = app.booksVersion
        async let cancelled = app.clearAccountAfterAsking()
        await answer(app, button: 0)
        #expect(await cancelled == false)
        #expect(app.booksVersion == before)
        async let done = app.clearAccountAfterAsking()
        await answer(app, button: 1)
        #expect(await done)
        #expect(app.booksVersion > before && app.session.accountID == 7)
        #expect(transport.requests.contains { $0.url!.path().hasSuffix("/account/clear") })
    }

    /// An owner on their own is told to invite someone first.
    @Test func handOverNeedsSomeone() async throws {
        let app = Make.app(server())
        await app.refresh()
        let me = try #require(app.user)
        async let done: Void = app.handOver(among: [me])
        #expect(await answer(app).title == "Nobody to hand it to")
        await done
    }

    /// A server that keeps account changes and answers with what it was sent.
    private func server() -> StubTransport {
        let third = #"{"id":9,"owner_id":3,"name":"Third","locale":"en-US","currency":"USD"}"#
        let hasThird = Locked(false)
        let account = Locked(#"{"id":7,"owner_id":3,"name":"First","locale":"en-US","currency":"USD"}"#)
        return StubTransport { request in
            if request.url!.path().hasSuffix("/account/new") { hasThird.update { $0 = true } }
            if request.url!.path().hasSuffix("/account"), request.httpMethod == "PUT" { account.value = String(decoding: request.httpBody ?? Data(), as: UTF8.self) }
            return switch request.url!.path() {
            case "/oauth/me": .init(body: hasThird.value ? Fixtures.user.replacingOccurrences(of: "]}", with: ",\(third)]}") : Fixtures.user)
            case let path where path.hasSuffix("/account/new"): .init(status: 201, body: third)
            case let path where path.hasSuffix("/account/delete"): .init(body: #"[{"id":8,"owner_id":3,"name":"Second","locale":"en-US","currency":"USD"}]"#)
            case let path where path.hasSuffix("/account"): .init(body: account.value)
            case let path where path.hasSuffix("/clear"): .init(status: 204, body: "")
            default: .init(body: "[]")
            }
        }
    }

    /// Waits for an alert, lets the test fill it in, and presses a button.
    @discardableResult
    private func answer(_ app: AppModel, button: Int = 0, fill: (AlertModel) -> Void = { _ in }) async -> AlertModel {
        /// The alert on top. A loading layer can lie there for a moment first.
        func top() -> AlertModel? {
            if case let .alert(alert) = app.overlays.items.last?.layer { alert } else { nil }
        }
        #expect(await Make.eventually { top() != nil })
        guard let alert = top() else {
            Issue.record("No alert")
            return AlertModel(title: "", buttons: [])
        }
        fill(alert)
        alert.close(button)
        return alert
    }
}
