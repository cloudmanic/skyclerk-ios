//
// StoreTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Lists, paging and pings.
@MainActor
struct StoreTests {
    /// Reloading replaces rows instead of adding them again, and pages follow each other.
    @Test func ledgerPaging() async {
        let transport = StubTransport { request in
            let page = (request.url!.query() ?? "").contains("page=2") ? 2 : 1
            return .init(body: page == 1 ? #"[{"id":3},{"id":2}]"# : #"[{"id":2},{"id":1}]"#, headers: ["X-Last-Page": page == 2 ? "true" : "false"])
        }
        let store = Make.app(transport).ledger
        await store.reload()
        await store.reload()
        #expect(store.entries.map(\.id) == [3, 2] && store.canLoadMore)
        await store.loadMore()
        #expect(store.entries.map(\.id) == [3, 2, 1] && !store.canLoadMore)
    }

    /// A slow answer to an old filter must not overwrite the new one.
    @Test func outdatedAnswerIsDropped() async {
        let transport = StubTransport { request in
            guard request.url!.path().hasSuffix("/ledger") else { return .init(status: 500) }
            if (request.url!.query() ?? "").contains("type=income") {
                try await Task.sleep(for: .milliseconds(200))
                return .init(body: #"[{"id":1}]"#)
            }
            return .init(body: #"[{"id":2}]"#)
        }
        let store = Make.app(transport).ledger
        store.setQuery(kind: .income, search: "")
        let slow = Task { await store.reload() }
        try? await Task.sleep(for: .milliseconds(50))
        store.setQuery(kind: nil, search: "")
        await store.reload()
        await slow.value
        #expect(store.entries.map(\.id) == [2])
    }

    /// The server's answers and what they mean. Errors other than 401 mean nothing.
    @Test func pings() async {
        let cases: [(Int, String, PingMonitor.Verdict?)] = [
            (200, #"{"status":"ok"}"#, .ok), (200, #"{"status":"expired"}"#, .paymentRequired),
            (200, #"{"status":"delinquent"}"#, .paymentRequired), (200, #"{"status":"logout"}"#, .signedOut),
            (401, "", .signedOut), (500, "", nil), (400, "", nil),
        ]
        for (status, body, verdict) in cases {
            #expect(await Make.app(StubTransport(status: status, body: body)).ping.ping() == verdict)
        }
    }

    /// Signed out, nothing is sent at all.
    @Test func noPingSignedOut() async {
        let transport = StubTransport()
        #expect(await Make.app(transport, signedIn: false).ping.ping() == nil)
        #expect(transport.requests.isEmpty)
    }
}
