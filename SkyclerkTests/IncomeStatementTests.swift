//
// IncomeStatementTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The income statement: its two halves, its totals, and the forms it is shared in.
@MainActor
struct IncomeStatementTests {
    private let range = Sample.range("2026-01-01", "2026-12-24")
    private let rows = [("sales", 900.5), ("Rent", -2400), ("Consulting", 300), ("Meals", -40.25)]
        .map { NamedAmount(name: $0.0, amount: Decimal(string: String($0.1))!) }

    /// Categories above zero are income, the rest expenses shown as positive amounts, each half by name.
    @Test func halvesAndTotals() {
        let statement = IncomeStatement(range: range, rows: rows + [NamedAmount(name: "Even", amount: 0)])
        #expect(statement.income.map(\.name) == ["Consulting", "sales"])
        #expect(statement.expenses.map(\.name) == ["Even", "Meals", "Rent"])
        #expect(statement.expenses.map(\.amount) == [0, Decimal(string: "40.25")!, 2400])
        #expect(statement.totalIncome == Decimal(string: "1200.5")! && statement.totalExpenses == Decimal(string: "2440.25")!)
        #expect(statement.profit == Decimal(string: "-1239.75")! && !statement.isEmpty)
        #expect(IncomeStatement(range: range, rows: []).isEmpty)
    }

    /// The file names each line's section and ends with the profit.
    @Test func csv() {
        let statement = IncomeStatement(range: range, rows: rows)
        #expect(statement.csv == [
            "Section,Category,Amount", "Income,Consulting,300.00", "Income,sales,900.50", "Income,Total income,1200.50",
            "Expenses,Meals,40.25", "Expenses,Rent,2400.00", "Expenses,Total expenses,2440.25", "Profit,,-1239.75", "",
        ].joined(separator: "\r\n"))
        #expect(statement.file.name == "skyclerk-income-statement.csv")
    }

    /// The screen opens on this year so far and loads the profit and loss by category for it.
    @Test func loading() async {
        let fails = Locked(false)
        let transport = StubTransport { _ in
            fails.value ? .init(status: 500, body: #"{"error":"Try later."}"#) : .init(body: #"[{"name":"Rent","amount":-200},{"name":"Sales","amount":500}]"#)
        }
        let app = Make.app(transport)
        let model = IncomeStatementModel(today: Sample.date("2026-12-24T10:00:00Z"), calendar: Sample.calendar)
        #expect(model.range == Sample.range("2026-01-01", "2026-12-24") && !model.isCurrent)
        model.range = ReportRange(start: Sample.local(2026, 1, 1), end: Sample.local(2026, 3, 15))
        await model.load(from: app)
        #expect(model.statement?.profit == 300 && model.isCurrent)
        #expect(transport.requests.last?.url?.path().hasSuffix("/reports/pnl-category") == true)
        #expect(transport.requests.last?.url?.query() == "start=2026-01-01&end=2026-03-15&sort=asc")
        fails.value = true
        await model.load(from: app)
        #expect(model.statement == nil && model.errorMessage == "Try later.")
    }

    /// The PDF is asked for by the days on screen and lands on this device under the server's name for it.
    @Test func pdf() async throws {
        let transport = StubTransport(body: "%PDF-1.4 statement")
        let model = IncomeStatementModel()
        model.range = ReportRange(start: Sample.local(2026, 1, 1), end: Sample.local(2026, 3, 15))
        await model.fetchPDF(from: Make.app(transport))
        #expect(transport.requests.isEmpty && !model.isFetchingPDF)
        model.requestPDF()
        #expect(model.isFetchingPDF)
        await model.fetchPDF(from: Make.app(transport))
        #expect(transport.requests.last?.url?.query() == "start=2026-01-01&end=2026-03-15")
        let file = try #require(model.pdf)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        #expect(file.lastPathComponent == "income-statement-2026-01-01-to-2026-03-15.pdf")
        #expect(try Data(contentsOf: file) == Data("%PDF-1.4 statement".utf8) && !model.isFetchingPDF)
    }

    /// A refusal shows the server's words, and a page that is no PDF is never shared. Both leave the key ready again.
    @Test(arguments: [(500, #"{"errors":{"system":"Unable to create the income statement."}}"#, "Unable to create the income statement."),
                      (200, "<!DOCTYPE html>", "Something went wrong. Please try again.")])
    func pdfFailure(status: Int, body: String, message: String) async {
        let app = Make.app(StubTransport(status: status, body: body))
        let model = IncomeStatementModel()
        model.requestPDF()
        let fetch = Task { await model.fetchPDF(from: app) }
        #expect(await Make.eventually { !app.overlays.items.isEmpty })
        guard case let .alert(alert) = app.overlays.items.last?.layer else {
            Issue.record("No alert")
            return
        }
        #expect(alert.message == message && model.pdf == nil && !model.isFetchingPDF)
        alert.close(0)
        await fetch.value
    }

    /// Other days drop a PDF that is on its way, without a word.
    @Test func pdfOfOtherDays() async {
        let app = Make.app(StubTransport { _ in
            try await Task.sleep(for: .seconds(30))
            return .init(body: "%PDF")
        })
        let model = IncomeStatementModel()
        model.requestPDF()
        let fetch = Task { await model.fetchPDF(from: app) }
        model.range = Sample.range("2026-02-01", "2026-02-28")
        #expect(!model.isFetchingPDF)
        fetch.cancel()
        await fetch.value
        #expect(model.pdf == nil && app.overlays.items.isEmpty)
    }
}
