//
// LedgerEndToEndTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// The ledger list: what a row shows, refreshing, accounts and searching.
final class LedgerEndToEndTests: EndToEndTestCase {
    /// The buttons, titles and first-run text of an account without entries.
    func testEmptyLedger() async throws {
        try openHome(as: try await requiredUser())
        waitFor(element("first-run"))
        XCTAssertEqual(element("first-run").label, "Let's get started by adding\nyour first ledger entry")
        XCTAssertTrue(isGreen(try color(of: app.buttons["Add Income"], x: 8, y: 25)))
        XCTAssertTrue(isRed(try color(of: app.buttons["Add Expense"], x: 8, y: 25)))
        XCTAssertEqual(["Ledger", "Snap!Clerk", "Search", "Settings"].filter { element("tab-\($0)").exists }.count, 4)
        XCTAssertEqual(element("column-header").label, "Date, Vendor, Amount")
        element("column-header").tap()
        waitFor(element("account-header"))
        element("account-header").tap()
        waitFor(element("column-header"))
        attachScreenshot("e2e-ledger-empty")
    }

    /// Date, vendor, category, amount and dot of both kinds of rows, and the bar with the year's total.
    func testRows() async throws {
        let user = try await requiredUser()
        let company = try await user.addContact(name: "Maple Street Studio"), person = try await user.addContact(name: "", first: "Nora", last: "Quinn")
        let income = try await user.addEntry(contact: company, amount: 1234.5), expense = try await user.addEntry(contact: person, amount: -45)
        try openHome(as: user)
        let incomeRow = element("ledger-\(income)"), expenseRow = element("ledger-\(expense)")
        waitFor(incomeRow)
        XCTAssertEqual(incomeRow.label, "Mar 05, 2026, Maple Street Studio, Sales, $1,234.50")
        XCTAssertEqual(expenseRow.label, "Mar 05, 2026, Nora Quinn, Meals, -$45.00")
        XCTAssertTrue(isGreen(try color(of: incomeRow, x: -15, y: 28)))
        XCTAssertTrue(isRed(try color(of: expenseRow, x: -15, y: 28)))
        let shades = try [incomeRow, expenseRow].map { try color(of: $0, x: 4, y: 6).red }
        XCTAssertNotEqual(shades[0], shades[1], "Every other row is shaded")
        let year = Calendar.current.component(.year, from: Date())
        XCTAssertTrue(app.staticTexts["\(year) PROFIT & LOSS"].exists)
        XCTAssertEqual(profitTotal, "+ $1,190")
        attachScreenshot("e2e-ledger-rows")
    }

    /// Pulling down says what it does and brings in what changed on the server.
    func testRefreshLoadsNewEntries() async throws {
        let user = try await requiredUser()
        let contact = try await user.addContact(name: "Already There")
        _ = try await user.addEntry(contact: contact, amount: 10)
        try openHome(as: user)
        waitFor(row(containing: "Already There"))
        _ = try await user.addEntry(contact: user.addContact(name: "Added Meanwhile"), amount: 15)
        XCTAssertFalse(row(containing: "Added Meanwhile").exists)
        pullDown()
        waitFor(app.staticTexts["Refreshing..."], timeout: 3)
        waitFor(row(containing: "Added Meanwhile"))
        XCTAssertTrue(app.staticTexts["Refreshing..."].waitForNonExistence(timeout: 5))
        XCTAssertEqual(profitTotal, "+ $25")
    }

    /// Part of the way down the strip says what pulling does. The drag only returns once the finger is up, so a timer looks meanwhile.
    func testPullingNamesItself() throws {
        try openSample()
        waitFor(row(containing: "Coffee"))
        let looked = expectation(description: "looked while pulling")
        let timer = Timer(timeInterval: 2.5, repeats: false) { _ in
            MainActor.assumeIsolated {
                self.attachScreenshot("e2e-pull-to-refresh")
                XCTAssertTrue(self.app.staticTexts["Pull to refresh"].exists)
                looked.fulfill()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        pullDown(by: 0.13, hold: 5)
        wait(for: [looked], timeout: 5)
    }

    /// The switcher ticks the account on screen, the row with its name is as low as the hybrid's, and a new entry
    /// goes into the account that is showing.
    func testSwitcherAndEntryInSecondAccount() async throws {
        let user = try await requiredUser()
        let second = try await user.object("POST", "account/new", ["name": "Zebra Books"])
        try openHome(as: user)
        waitFor(element("account-header"))
        XCTAssertEqual(element("account-header").frame.height, 30, accuracy: 1)
        let name = element("account-header").label
        element("footer-logo").tap()
        waitFor(app.staticTexts["Your Accounts"])
        let choices = element("alert").buttons
        XCTAssertTrue(choices[name].isSelected)
        XCTAssertFalse(choices["Zebra Books"].isSelected)
        XCTAssertEqual(choices.count, 3, "Two accounts and one button")
        choices["Zebra Books"].tap()
        choices["Switch Account"].tap()
        eventually("the other account") { element("account-header").label == "Zebra Books" }
        element("footer-logo").tap()
        waitFor(app.staticTexts["Your Accounts"])
        XCTAssertTrue(choices["Zebra Books"].isSelected)
        choices["Switch Account"].tap()
        XCTAssertTrue(element("alert").waitForNonExistence(timeout: 5))

        openEditor("Add Expense")
        fillEntry(contact: "Zoo Shop", category: "Animals", amount: "20")
        element("submit").tap()
        waitForHome()
        waitFor(row(containing: "Zoo Shop"))
        XCTAssertEqual(element("account-header").label, "Zebra Books")
        let secondID = try XCTUnwrap(second["id"] as? Int)
        let inSecond = try await user.send("GET", "/api/v3/\(secondID)/ledger", nil) as? [[String: Any]]
        XCTAssertEqual(inSecond?.count, 1)
        let inFirst = try await user.rows("ledger")
        XCTAssertTrue(inFirst.isEmpty)
    }

    /// A search without results shows the first-run text under the banner. The server lists everything
    /// for a vendor it does not know, so only sample data can show this.
    func testSearchWithoutResults() throws {
        try openSample()
        element("tab-Search").tap()
        let field = element("search-field")
        XCTAssertEqual(field.placeholderValue, "Search...")
        XCTAssertFalse(rowIdentifiers.isEmpty)
        field.tap()
        field.typeText("qwxzv")
        element("search-button").tap()
        waitFor(app.staticTexts["Your Search Results for"])
        XCTAssertEqual(element("search-term").label, "“qwxzv”")
        waitFor(element("first-run"))
        XCTAssertTrue(rowIdentifiers.isEmpty)
        attachScreenshot("e2e-search-no-results")
    }
}
