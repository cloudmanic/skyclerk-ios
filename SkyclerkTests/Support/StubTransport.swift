//
// StubTransport.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
@testable import Skyclerk

/// A pretend server: answers from a closure and remembers every request.
final class StubTransport: HTTPTransport {
    /// Status, body and headers of an answer.
    struct Answer: Sendable {
        var status = 200
        var body = "{}"
        var headers: [String: String] = [:]
    }

    private let recorded = Locked<[URLRequest]>([])
    private let answer: @Sendable (URLRequest) async throws -> Answer

    var requests: [URLRequest] { recorded.value }

    /// Uses the closure for every request.
    init(_ answer: @escaping @Sendable (URLRequest) async throws -> Answer) { self.answer = answer }

    /// Always gives the same answer.
    convenience init(status: Int = 200, body: String = "{}", headers: [String: String] = [:]) {
        self.init { _ in Answer(status: status, body: body, headers: headers) }
    }

    /// Records the request and answers it.
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        recorded.update { $0.append(request) }
        let reply = try await answer(request)
        return (Data(reply.body.utf8), HTTPURLResponse(url: request.url!, statusCode: reply.status, httpVersion: nil, headerFields: reply.headers)!)
    }
}

/// Remembers events instead of sending them.
final class RecordingTracker: Tracker {
    private let recorded = Locked<[String]>([])

    var events: [String] { recorded.value }

    /// Records the user.
    func identify(userID: Int, firstName: String, lastName: String, email: String) {
        recorded.update { $0.append("identify \(userID)") }
    }

    /// Records the event.
    func track(_ event: TrackedEvent, accountID: Int?) {
        recorded.update { $0.append("\(event.name) \(accountID ?? 0)") }
    }
}

/// Builders shared by the suites.
@MainActor
enum Make {
    /// Empty settings that belong to one test.
    static func defaults() -> UserDefaults {
        let name = "tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    /// An app on a pretend server, signed in to account 7 unless told otherwise.
    static func app(_ transport: StubTransport, tracker: RecordingTracker = RecordingTracker(), signedIn: Bool = true) -> AppModel {
        let app = AppModel(transport: transport, tokens: MemoryTokenStore(), defaults: defaults(), tracker: tracker,
                           location: LocationProvider(isEnabled: false))
        if signedIn {
            app.session.start(token: "secret", userID: 3, email: "a@b.co", accountID: 7)
            app.router.show(.home)
        }
        return app
    }

    /// Answers like a small working server.
    static func server(ping: String = "ok") -> StubTransport {
        StubTransport { request in
            switch request.url!.path() {
            case "/oauth/token": .init(body: #"{"access_token":"new","user_id":3}"#)
            case "/register": .init(body: #"{"access_token":"new","user_id":3,"account_id":9}"#)
            case "/oauth/me": .init(body: Fixtures.user)
            case let path where path.hasSuffix("/ledger"): .init(body: "[\(Fixtures.ledger)]", headers: ["X-Last-Page": "true"])
            case let path where path.hasSuffix("/snapclerk"): .init(body: "[\(Fixtures.receipt)]", headers: ["X-Last-Page": "true"])
            case let path where path.hasSuffix("/pnl-current-year"): .init(body: #"{"year":2026,"value":-12.5}"#)
            case let path where path.hasSuffix("/ping"): .init(body: "{\"status\":\"\(ping)\"}")
            default: .init(status: 404)
            }
        }
    }

    /// Waits for work an action started on its own.
    static func eventually(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<200 {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return condition()
    }
}
