//
// ReportsModelTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The four reports: their order, sums, bars and files, and loading them.
@MainActor
struct ReportsModelTests {
    private let rows = [("Consulting", 300), ("Meals", -40), ("Rent", -2400), ("Sales", 900), ("Software", -100)]
        .map { NamedAmount(name: $0.0, amount: Decimal($0.1)) }

    /// Money in comes first, largest first, then money out, largest first; the sum is the profit.
    @Test func orderAndTotal() {
        let table = ReportTable(kind: .category, rows: rows)
        #expect(table.rows.map(\.name) == ["Sales", "Consulting", "Rent", "Software", "Meals"])
        #expect(table.total == -1340 && !table.isEmpty)
        #expect(ReportTable(kind: .label, rows: rows).total == nil)
        #expect(ReportTable(kind: .incomeByContact, rows: []).isEmpty)
    }

    /// Bars are measured against the largest amount and point down for money out.
    @Test func bars() {
        let bars = ReportTable(kind: .category, rows: rows).bars(limit: 16)
        #expect(bars.map(\.name) == ["Sales", "Consulting", "Rent", "Software", "Meals"])
        #expect(bars.map(\.reach) == [0.375, 0.125, -1, -100.0 / 2400, -40.0 / 2400])
        #expect(bars.map(\.isLoss) == [false, false, true, true, true])
    }

    /// Expenses by contact stand up, in red.
    @Test func expenseBarsStandUp() {
        let bars = ReportTable(kind: .expenseByContact, rows: [NamedAmount(name: "A", amount: -50), NamedAmount(name: "B", amount: -200)])
            .bars(limit: 16)
        #expect(bars.map(\.name) == ["B", "A"] && bars.map(\.reach) == [1, 0.25] && bars.allSatisfy(\.isLoss))
    }

    /// With more rows than fit, the chart keeps the largest, still in the table's order.
    @Test func barsKeepTheLargest() {
        let bars = ReportTable(kind: .category, rows: rows).bars(limit: 3)
        #expect(bars.map(\.name) == ["Sales", "Consulting", "Rent"])
        #expect(ReportTable(kind: .category, rows: []).bars(limit: 3).isEmpty)
    }

    /// The file has the report's column name, plain amounts as booked, and a name of its own.
    @Test func csv() {
        let table = ReportTable(kind: .expenseByContact, rows: [NamedAmount(name: "Hart, Olivia", amount: -50), NamedAmount(name: "Depot", amount: -200.5)])
        #expect(table.csv == "Contact,Amount\r\nDepot,-200.50\r\n\"Hart, Olivia\",-50.00\r\n")
        #expect(table.file == ReportFile(name: "skyclerk-expense-by-contact.csv", text: table.csv))
        #expect(ReportKind.allCases.map(\.fileName) == ["skyclerk-profit-and-loss-by-category.csv", "skyclerk-profit-and-loss-by-label.csv",
                                                       "skyclerk-income-by-contact.csv", "skyclerk-expense-by-contact.csv"])
    }

    /// The names the screen and the picker show.
    @Test func kinds() {
        #expect(ReportKind.allCases.map(\.title) == ["Profit & Loss by Category", "Profit & Loss by Label", "Income by Contact", "Expense by Contact"])
        #expect(ReportKind.allCases.map(\.nameTitle) == ["Category", "Label", "Contact", "Contact"])
        #expect(ReportKind.allCases.map(\.totalTitle) == ["Profit", nil, "Total income", "Total expenses"])
        #expect(ReportKind.allCases.map(\.report) == [.category, .label, .incomeByContact, .expensesByContact])
    }

    /// The screen opens on the profit and loss by category for this year so far.
    @Test func defaults() {
        let model = ReportsModel(today: Sample.date("2026-12-24T10:00:00Z"), calendar: Sample.calendar)
        #expect(model.kind == .category && model.range == Sample.range("2026-01-01", "2026-12-24"))
        #expect(model.table == nil && !model.isCurrent)
    }

    /// Loading asks for the chosen report and days; another choice asks again and drops the other report's rows.
    @Test func loading() async {
        let fails = Locked(false)
        let transport = StubTransport { request in
            if fails.value { return .init(status: 500, body: #"{"error":"Try later."}"#) }
            return .init(body: request.url!.path().hasSuffix("/income-by-contact") ? #"[{"name":"Acme","amount":85}]"# : #"[{"name":"Rent","amount":-200}]"#)
        }
        let app = Make.app(transport)
        let model = ReportsModel()
        model.range = ReportRange(start: Sample.local(2026, 1, 1), end: Sample.local(2026, 3, 15))
        await model.load(from: app)
        #expect(model.table?.rows.map(\.name) == ["Rent"] && model.isCurrent && model.errorMessage == nil)
        #expect(transport.requests.last?.url?.path().hasSuffix("/reports/pnl-category") == true)
        #expect(transport.requests.last?.url?.query() == "start=2026-01-01&end=2026-03-16&sort=asc")

        model.kind = .incomeByContact
        #expect(!model.isCurrent)
        await model.load(from: app)
        #expect(model.table?.kind == .incomeByContact && model.table?.total == 85 && model.isCurrent)

        model.range.setEnd(Sample.local(2026, 2, 1))
        #expect(!model.isCurrent)
        fails.value = true
        await model.load(from: app)
        #expect(model.table == nil && model.errorMessage == "Try later.")
    }
}
