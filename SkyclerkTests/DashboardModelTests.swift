//
// DashboardModelTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Loading the Dashboard: four calls at once, a first run, and what a failure leaves on screen.
@MainActor
struct DashboardModelTests {
    /// A server that knows the four calls. `fails` makes every call fail from then on.
    private func server(years: String = #"[{"year":2026,"count":3}]"#, fails: Locked<Bool> = Locked(false)) -> StubTransport {
        StubTransport { request in
            if fails.value { return .init(status: 500, body: #"{"error":"The server is having a moment."}"#) }
            switch request.url!.path() {
            case let path where path.hasSuffix("/reports/pnl"):
                return .init(body: #"[{"date":"2026-11","income":500,"expense":-100,"profit":400},{"date":"2026-12","income":80,"expense":-200,"profit":-120}]"#)
            case let path where path.hasSuffix("/reports/pnl-category"):
                return .init(body: #"[{"name":"Rent","amount":-200},{"name":"Sales","amount":580},{"name":"Software","amount":-100}]"#)
            case let path where path.hasSuffix("/activities"):
                return .init(body: "[\(Sample.activityJSON(id: 9))]", headers: ["X-Last-Page": "false", "X-No-Limit-Count": "40"])
            case let path where path.hasSuffix("/ledger-summary"):
                return .init(body: #"{"years":\#(years),"labels":[],"categories":[]}"#)
            default:
                return .init(status: 404)
            }
        }
    }

    /// One load asks for the months, this year's categories, ten log lines and the years with entries.
    @Test func loadsEverything() async throws {
        let transport = server()
        let model = DashboardModel()
        #expect(model.isLoading)
        await model.load(from: Make.app(transport), today: Sample.local(2026, 12, 23))
        let books = try #require(model.books)
        #expect(!model.isLoading && model.errorMessage == nil)
        #expect(books.profit == 280 && books.income == 580 && books.expense == 300)
        #expect(books.trend.count == 13 && books.trend.last?.profit == -120)
        #expect(books.topExpenses.map(\.name) == ["Rent", "Software"])
        #expect(books.activities.map(\.id) == [9] && !books.isFirstRun)
        let queries = Dictionary(uniqueKeysWithValues: transport.requests.map { ($0.url!.lastPathComponent, $0.url!.query() ?? "") })
        #expect(queries["pnl"]?.contains("start=2025-12-01&end=2027-01-01&group=month") == true)
        #expect(queries["pnl-category"]?.contains("start=2026-01-01&end=2027-01-01") == true)
        #expect(queries["activities"] == "page=1&limit=10")
        #expect(queries["ledger-summary"] == "type=")
    }

    /// No year with entries means a new account.
    @Test func firstRun() async {
        let model = DashboardModel()
        await model.load(from: Make.app(server(years: "[]")), today: Sample.local(2026, 12, 23))
        #expect(model.books?.isFirstRun == true)
    }

    /// A first load that fails says why; a later one that fails keeps the books on screen and says nothing.
    @Test func failures() async {
        let fails = Locked(true)
        let app = Make.app(server(fails: fails))
        let model = DashboardModel()
        await model.load(from: app)
        #expect(model.books == nil && model.errorMessage == "The server is having a moment." && !model.isLoading)
        fails.value = false
        await model.load(from: app)
        #expect(model.books != nil && model.errorMessage == nil)
        fails.value = true
        await model.load(from: app)
        #expect(model.books != nil && model.errorMessage == nil)
    }

    /// Another account's books leave the screen before the new ones arrive.
    @Test func switchingAccountsClearsTheBooks() async {
        let fails = Locked(false)
        let app = Make.app(server(fails: fails))
        let model = DashboardModel()
        await model.load(from: app)
        #expect(model.books != nil)
        app.session.select(accountID: 8)
        fails.value = true
        await model.load(from: app)
        #expect(model.books == nil && model.errorMessage != nil)
    }
}
