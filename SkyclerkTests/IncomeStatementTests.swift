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

    /// The text lines its figures up on the right and leads with whose statement it is.
    @Test func text() {
        let statement = IncomeStatement(range: range, rows: rows)
        #expect(statement.text(business: "Juniper Studio", account: nil, calendar: Sample.calendar) == """
        Juniper Studio
        Income Statement
        Jan 1, 2026 – Dec 24, 2026

        INCOME
        Consulting         $300.00
        sales              $900.50
        Total income     $1,200.50

        EXPENSES
        Meals               $40.25
        Rent             $2,400.00
        Total expenses   $2,440.25

        PROFIT          \u{2212}$1,239.75
        """)
        #expect(statement.text(business: "", account: Sample.euros, calendar: Sample.calendar).hasPrefix("Income Statement\n"))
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
        #expect(transport.requests.last?.url?.query() == "start=2026-01-01&end=2026-03-16&sort=asc")
        fails.value = true
        await model.load(from: app)
        #expect(model.statement == nil && model.errorMessage == "Try later.")
    }
}
