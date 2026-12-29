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

    /// Answers the four calls of a ledger reload with one entry by Sam Rivera.
    private func ledgerServer() -> StubTransport {
        StubTransport { request in
            switch request.url!.lastPathComponent {
            case "ledger": .init(body: "[\(Fixtures.ledger)]", headers: ["X-Last-Page": "true", "X-No-Limit-Count": "1"])
            case "ledger-pl-summary": .init(body: #"{"income":0,"expense":-45.67,"profit":-45.67}"#)
            case "ledger-summary": .init(body: Fixtures.summary)
            default: .init(status: 500)
            }
        }
    }

    /// A reload brings rows, totals, count and filter lists; a change of filter keeps its other parts.
    @Test func ledgerFilter() async {
        let transport = ledgerServer()
        let store = Make.app(transport).ledger
        await store.apply { $0.year = 2026 }
        await store.apply { $0.toggle(.init(id: 2, name: "Office")) }
        #expect(store.filter.year == 2026 && store.filter.labels.map(\.name) == ["Office"])
        #expect(store.entries.count == 1 && store.totalCount == 1 && !store.isLoading && store.errorMessage == nil)
        #expect(store.totals?.expense == Decimal(string: "-45.67") && store.summary.categories.map(\.count) == [4])
        let last = transport.requests.last { $0.url!.lastPathComponent == "ledger" }?.url?.query() ?? ""
        #expect(last.contains("label_ids=2") && last.contains("start_date=2026-01-01"))
    }

    /// The server lists everything when a search finds nothing, which must not reach the screen.
    @Test func searchWithoutResults() async {
        let store = Make.app(ledgerServer()).ledger
        await store.apply { $0.search = "nobody" }
        #expect(store.entries.isEmpty && store.hasLoaded && !store.canLoadMore && store.totals == .zero && store.totalCount == 0)
    }

    /// Category and labels belong to an account, so a switch drops them and keeps the rest.
    @Test func filterAfterAccountSwitch() async {
        let store = Make.app(ledgerServer()).ledger
        await store.apply {
            $0.kind = .expense
            $0.category = .init(id: 6, name: "Supplies")
            $0.labels = [.init(id: 2, name: "Office")]
        }
        store.clearRows()
        #expect(store.filter == LedgerFilter(kind: .expense) && store.totals == nil && store.summary == .empty)
        store.reset()
        #expect(store.filter.isEmpty)
    }

    /// A failed reload keeps the rows and says why, but never shows the totals of another filter.
    @Test func failedReload() async {
        let fails = Locked(false)
        let working = ledgerServer()
        let store = Make.app(StubTransport { request in
            if fails.value { throw URLError(.notConnectedToInternet) }
            let (data, response) = try await working.send(request)
            return .init(status: response.statusCode, body: String(decoding: data, as: UTF8.self))
        }).ledger
        await store.reload()
        fails.value = true
        await store.reload()
        #expect(store.entries.count == 1 && store.totals != nil && store.errorMessage == APIError.network.userMessage)
        await store.apply { $0.year = 2025 }
        #expect(store.totals == nil && !store.isLoading)
    }

    /// Receipts come with this month's usage.
    @Test func receiptUsage() async {
        let store = Make.app(StubTransport { request in
            request.url!.lastPathComponent == "usage" ? .init(body: #"{"count":3}"#) : .init(body: "[\(Fixtures.receipt)]")
        }).receipts
        await store.reload()
        #expect(store.usage == 3 && store.receipts.count == 1)
        store.reset()
        #expect(store.usage == nil)
    }
}
