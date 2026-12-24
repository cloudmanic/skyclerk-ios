//
// SettingsModelTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The Settings dialogs, answered the way a user would.
@MainActor
struct SettingsModelTests {
    /// Loading fetches the user and the subscription.
    @Test func load() async {
        let app = Make.app(server())
        let model = SettingsModel(app: app)
        #expect(model.billing == nil)
        await model.load()
        #expect(model.billing?.processor == .apple && app.user?.firstName == "Jane")
    }

    /// Each missing profile field is named and nothing is sent.
    @Test(arguments: [(0, "First name field is required."), (1, "Last name field is required."), (2, "Email field is required.")])
    func profileValidation(empty: Int, message: String) async {
        let transport = server()
        let app = Make.app(transport)
        async let done: Void = SettingsModel(app: app).editProfile()
        await answer(app, button: 1) { alert in
            for index in 0..<3 { alert.fields[index].text = index == empty ? "" : "x" }
        }
        #expect(await answer(app).message == message)
        await done
        #expect(transport.requests.isEmpty)
    }

    /// A saved profile is what the dialog shows next time.
    @Test func profileSaved() async {
        let app = Make.app(server())
        let model = SettingsModel(app: app)
        await model.load()
        async let done: Void = model.editProfile()
        let form = await answer(app, button: 1) { $0.fields[0].text = "Janet" }
        #expect(form.fields.map(\.text) == ["Janet", "Doe", "jane@example.com"])
        #expect(await answer(app).title == "Success!")
        await done
        #expect(app.user?.firstName == "Janet")
    }

    /// The server's reason is shown and the old name stays.
    @Test func serverError() async {
        let app = Make.app(StubTransport(status: 400, body: #"{"error":"Nope."}"#))
        async let done: Void = SettingsModel(app: app).renameAccount()
        await answer(app, button: 1) { $0.fields[0].text = "New" }
        let alert = await answer(app)
        #expect(alert.title == "Oops!" && alert.message == "Nope.")
        await done
    }

    /// Passwords have to be filled in and equal.
    @Test(arguments: [(["a", "b", ""], "Please fill out all fields."), (["a", "b", "c"], "Passwords did not match.")])
    func passwordValidation(texts: [String], message: String) async {
        let app = Make.app(server())
        async let done: Void = SettingsModel(app: app).changePassword()
        await answer(app, button: 1) { alert in for index in 0..<3 { alert.fields[index].text = texts[index] } }
        #expect(await answer(app).message == message)
        await done
    }

    /// Closing the account signs out and leaves the confirmation on screen; backing out does nothing.
    @Test func closeAccount() async {
        let transport = server()
        let app = Make.app(transport)
        let model = SettingsModel(app: app)
        async let cancelled: Void = model.closeAccount()
        await answer(app, button: 0)
        await cancelled
        #expect(transport.requests.isEmpty && app.session.isSignedIn)
        async let done: Void = model.closeAccount()
        await answer(app, button: 1)
        #expect(await answer(app).message == "Your account was successfully deleted.")
        await done
        #expect(!app.session.isSignedIn && app.router.flow == .signedOut)
        #expect(transport.requests.first?.url?.path() == "/api/v3/7/account/delete")
    }

    /// A server that accepts every change.
    private func server() -> StubTransport {
        StubTransport { request in
            switch request.url!.path() {
            case "/oauth/me": .init(body: Fixtures.user)
            case let path where path.hasSuffix("/billing"): .init(body: Fixtures.billing)
            case let path where path.hasSuffix("/delete"): .init(body: "[]")
            default: .init(status: 204, body: "")
            }
        }
    }

    /// Waits for an alert, lets the test fill it in, and presses a button.
    @discardableResult
    private func answer(_ app: AppModel, button: Int = 0, fill: (AlertModel) -> Void = { _ in }) async -> AlertModel {
        #expect(await Make.eventually { !app.overlays.items.isEmpty })
        guard case let .alert(alert) = app.overlays.items.last?.layer else {
            Issue.record("No alert")
            return AlertModel(title: "", buttons: [])
        }
        fill(alert)
        alert.close(button)
        return alert
    }
}
