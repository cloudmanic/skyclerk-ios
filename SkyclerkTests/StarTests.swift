//
// StarTests.swift
//
// Created on 2026-12-30.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Starring accounts, and the order the stars give every list.
@MainActor
struct StarTests {
    /// Accounts with the ids 1, 2, 3 and so on. A name that ends in "*" is starred.
    private func accounts(_ names: String...) -> [Account] {
        names.enumerated().map { index, name in
            Account(id: index + 1, ownerID: 3, name: name.replacing("*", with: ""), isStarred: name.hasSuffix("*"))
        }
    }

    /// The user from the fixtures, with these accounts starred.
    private nonisolated static func user(starred: [Int]) -> String {
        starred.reduce(Fixtures.user) { $0.replacing("{\"id\":\($1),", with: "{\"id\":\($1),\"starred\":true,") }
    }

    /// The server's answer to a request for a star: the account with the star that was asked for.
    private nonisolated static func stored(_ request: URLRequest) -> StubTransport.Answer {
        let id = request.url!.pathComponents[3]
        let isStarred = String(decoding: request.httpBody ?? Data(), as: UTF8.self).contains("true")
        return .init(body: "{\"id\":\(id),\"owner_id\":3,\"name\":\"Any\",\"starred\":\(isStarred)}")
    }

    /// Whether a request changes a star.
    private nonisolated static func isStar(_ request: URLRequest) -> Bool { request.url!.path().hasSuffix("/account/star") }

    /// The bodies of the requests for stars, in the order they were sent.
    private func sent(_ transport: StubTransport) -> [String] {
        transport.requests.filter(Self.isStar).map { String(decoding: $0.httpBody ?? Data(), as: UTF8.self) }
    }

    /// The ids of the starred accounts.
    private func starred(_ app: AppModel) -> [Int] { app.accounts.filter(\.isStarred).map(\.id) }

    /// Starred accounts come first, and both parts are in alphabetical order whatever the case.
    @Test func starredFirst() {
        let sorted = accounts("Zebra Farm", "mango Cart*", "Apple Stand", "Banana Hut*", "cherry Co").starredFirst
        #expect(sorted.map(\.name) == ["Banana Hut", "mango Cart", "Apple Stand", "cherry Co", "Zebra Farm"])
        #expect([Account]().starredFirst.isEmpty)
    }

    /// Accents do not count, a number counts as a number, and equal names go by id.
    @Test func namesAreComparedLikeOnTheWeb() {
        #expect(accounts("Shop 10", "shop 2", "Éclair", "eclipse", "Eclair").starredFirst.map(\.id) == [3, 5, 4, 2, 1])
        #expect(Array(accounts("Twin", "twin", "TWIN").reversed()).starredFirst.map(\.id) == [1, 2, 3])
    }

    /// A tap shows the star before the server has answered, and leaves the open account alone.
    @Test func showsAtOnce() async {
        let gate = Gate()
        let tracker = RecordingTracker()
        let transport = StubTransport { request in
            guard Self.isStar(request) else { return .init(body: Fixtures.user) }
            await gate.wait()
            return Self.stored(request)
        }
        let app = Make.app(transport, tracker: tracker)
        _ = try? await app.loadUser()
        #expect(app.accounts.map(\.id) == [7, 8])
        let change = Task { await app.toggleStar(accountID: 8) }
        #expect(await Make.eventually { sent(transport).count == 1 })
        #expect(app.accounts.map(\.id) == [8, 7] && starred(app) == [8])
        await gate.open()
        await change.value
        #expect(starred(app) == [8] && app.session.accountID == 7 && app.accounts[0].name == "Second")
        #expect(sent(transport) == [#"{"starred":true}"#] && app.overlays.items.isEmpty && app.overlays.toast == nil)
        #expect(tracker.events.last == "account-star 7")
    }

    /// A second tap takes the star off again.
    @Test func takesTheStarOff() async {
        let transport = StubTransport { Self.isStar($0) ? Self.stored($0) : .init(body: Self.user(starred: [8])) }
        let app = Make.app(transport)
        _ = try? await app.loadUser()
        #expect(app.accounts.map(\.id) == [8, 7])
        await app.toggleStar(accountID: 8)
        #expect(app.accounts.map(\.id) == [7, 8] && starred(app).isEmpty && sent(transport) == [#"{"starred":false}"#])
    }

    /// When the server refuses, the list goes back and the server's words are shown.
    @Test func refused() async {
        let transport = StubTransport { Self.isStar($0) ? .init(status: 400, body: #"{"error":"Account not found."}"#) : .init(body: Fixtures.user) }
        let app = Make.app(transport)
        _ = try? await app.loadUser()
        let change = Task { await app.toggleStar(accountID: 8) }
        #expect(await Make.eventually { !app.overlays.items.isEmpty })
        #expect(starred(app).isEmpty && app.starChanges.wanted.isEmpty)
        guard case let .alert(alert) = app.overlays.items.first?.layer else { return #expect(Bool(false)) }
        #expect(alert.message == "Account not found.")
        alert.close(0)
        await change.value
    }

    /// Quick taps never overtake each other: the last one is sent when the first is answered, and it wins.
    @Test func quickTaps() async {
        let gate = Gate()
        let transport = StubTransport { request in
            guard Self.isStar(request) else { return .init(body: Fixtures.user) }
            await gate.wait()
            return Self.stored(request)
        }
        let app = Make.app(transport)
        _ = try? await app.loadUser()
        let first = Task { await app.toggleStar(accountID: 8) }
        #expect(await Make.eventually { sent(transport).count == 1 })
        await app.toggleStar(accountID: 8)
        #expect(starred(app).isEmpty && sent(transport).count == 1)
        await gate.open()
        await first.value
        #expect(starred(app).isEmpty && sent(transport) == [#"{"starred":true}"#, #"{"starred":false}"#])
    }

    /// A user that was asked for before the star changed does not take it away again.
    @Test func olderAnswerKeepsTheStar() async {
        let gate = Gate()
        let asked = Locked(0)
        let transport = StubTransport { request in
            if Self.isStar(request) { return Self.stored(request) }
            asked.update { $0 += 1 }
            if asked.value == 2 { await gate.wait() }
            return .init(body: Fixtures.user)
        }
        let app = Make.app(transport)
        _ = try? await app.loadUser()
        let reload = Task { try? await app.loadUser() }
        #expect(await Make.eventually { asked.value == 2 })
        await app.toggleStar(accountID: 8)
        await gate.open()
        _ = await reload.value
        #expect(starred(app) == [8])
        _ = try? await app.loadUser()
        #expect(starred(app).isEmpty, "A newer answer counts again")
    }

    /// Signing out while a star is on its way shows nothing to the next user.
    @Test func signedOutMeanwhile() async {
        let gate = Gate()
        let transport = StubTransport { request in
            guard Self.isStar(request) else { return .init(body: Fixtures.user) }
            await gate.wait()
            return .init(status: 401)
        }
        let app = Make.app(transport)
        _ = try? await app.loadUser()
        let change = Task { await app.toggleStar(accountID: 8) }
        #expect(await Make.eventually { sent(transport).count == 1 })
        app.logOut()
        await gate.open()
        await change.value
        #expect(app.user == nil && app.overlays.items.isEmpty && app.starChanges.wanted.isEmpty)
    }

    /// Without a stored account the first starred one opens, after a sign-in and when the open one was closed.
    @Test func starredAccountOpensFirst() async throws {
        let transport = StubTransport { request in
            request.url!.path() == "/oauth/token" ? .init(body: #"{"access_token":"new","user_id":3}"#) : .init(body: Self.user(starred: [8]))
        }
        let app = Make.app(transport, signedIn: false)
        try await app.logIn(email: "a@b.co", password: "pw")
        #expect(app.session.accountID == 8)
        let other = Make.app(transport)
        other.session.select(accountID: 99)
        _ = try await other.loadUser()
        #expect(other.session.accountID == 8)
        other.session.select(accountID: 99)
        await other.accountClosed(left: [Account(id: 7, ownerID: 3, name: "First"), Account(id: 8, ownerID: 3, name: "Second", isStarred: true)])
        #expect(other.session.accountID == 8)
    }

    /// The switcher lists the starred accounts first and says that they are starred.
    @Test func switcher() async throws {
        let app = Make.app(StubTransport(body: Self.user(starred: [8])))
        _ = try await app.loadUser()
        let choice = Task { await app.askForAccount("Your accounts") }
        #expect(await Make.eventually { !app.overlays.items.isEmpty })
        guard case let .picker(picker) = app.overlays.items.first?.layer else { return #expect(Bool(false)) }
        #expect(picker.rows.map(\.label) == ["Second", "First"] && picker.rows.map(\.detail) == ["Starred", nil] && picker.selected == [1])
        picker.tap(0)
        #expect(await choice.value == 8)
    }
}

/// Holds an answer back until a test lets it go.
private actor Gate {
    private var isOpen = false
    private var waiting: [CheckedContinuation<Void, Never>] = []

    /// Waits until the gate is open.
    func wait() async {
        guard !isOpen else { return }
        await withCheckedContinuation { waiting.append($0) }
    }

    /// Lets everyone through, now and later.
    func open() {
        isOpen = true
        waiting.forEach { $0.resume() }
        waiting = []
    }
}
