//
// HomeTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Home's lists, filters, search and tabs, each on a user of its own.
final class HomeTests: HomeUITestCase {
    /// Each page follows the last without repeating rows, and a refresh starts over.
    func testLoadMoreAndRefresh() async throws {
        let user = try await newUser()
        for index in 1...55 { try await user.addEntry("Vendor \(index)", amount: 10, age: index) }
        try openHome(as: user)
        waitFor(row(containing: "Vendor 1,"))
        let all = collectAllRows()
        XCTAssertEqual(all.count, 55)
        XCTAssertFalse(element("load-more").exists)

        while !row(containing: "Vendor 1,").isHittable { app.swipeDown(velocity: .fast) }
        // The swipes above may already have pulled the list; let that refresh end first.
        XCTAssertTrue(app.staticTexts["Refreshing..."].waitForNonExistence(timeout: 6))
        pullDown()
        waitFor(app.staticTexts["Refreshing..."], timeout: 3)
        XCTAssertTrue(app.staticTexts["Refreshing..."].waitForNonExistence(timeout: 5))
        XCTAssertEqual(collectAllRows().count, 55)
    }

    /// A short pull does nothing.
    func testShortPullIsCancelled() async throws {
        let user = try await newUser()
        try await user.addEntry("Acme", amount: 5, age: 1)
        try openHome(as: user)
        waitFor(row(containing: "Acme"))
        pullDown(by: 0.06)
        XCTAssertFalse(app.staticTexts["Refreshing..."].waitForExistence(timeout: 1))
    }

    /// INCOME, EXPENSES and ALL, also from another tab. The total does not follow the filter.
    func testFilters() async throws {
        let user = try await newUser()
        try await user.addEntry("Paying Client", amount: 1500, age: 1)
        try await user.addEntry("Paper Shop", amount: -20, age: 2)
        try openHome(as: user)
        waitFor(row(containing: "Paper Shop"))
        XCTAssertTrue(row(containing: "Paper Shop").label.contains("-$20.00"))
        XCTAssertEqual(profitTotal, "+ $1,480")

        app.buttons["INCOME"].tap()
        XCTAssertTrue(row(containing: "Paper Shop").waitForNonExistence(timeout: 5))
        XCTAssertTrue(row(containing: "Paying Client").exists)
        XCTAssertEqual(profitTotal, "+ $1,480")

        element("tab-Settings").tap()
        app.buttons["EXPENSES"].tap()
        waitFor(row(containing: "Paper Shop"))
        XCTAssertFalse(row(containing: "Paying Client").exists)
        XCTAssertTrue(element("tab-Ledger").isSelected)

        app.buttons["ALL"].tap()
        waitFor(row(containing: "Paying Client"))
    }

    /// Only the button searches; the results survive other tabs and an opened entry, and Ledger clears everything.
    func testSearch() async throws {
        let user = try await newUser()
        try await user.addEntry("Acme & Sons", amount: 100, age: 1)
        try await user.addEntry("Acme & Sons", amount: -7, age: 2)
        try await user.addEntry("Bluebird", amount: -5, age: 3)
        try openHome(as: user)
        waitFor(row(containing: "Bluebird"))
        element("tab-Search").tap()
        XCTAssertFalse(element("search-term").exists)

        element("search-field").tap()
        element("search-field").typeText("acme &\n")
        XCTAssertFalse(element("search-term").waitForExistence(timeout: 1), "Return must not search")
        XCTAssertTrue(row(containing: "Bluebird").exists)

        element("search-button").tap()
        waitFor(element("search-term"))
        XCTAssertEqual(element("search-term").label, "“acme &”")
        XCTAssertTrue(row(containing: "Bluebird").waitForNonExistence(timeout: 5))
        XCTAssertEqual(rowIdentifiers.count, 2)

        row(containing: "$100.00").tap()
        waitFor(element("back"))
        element("back").tap()
        waitFor(element("search-term"))
        element("tab-Snap!Clerk").tap()
        element("tab-Search").tap()
        XCTAssertEqual(element("search-field").value as? String, "acme &")
        XCTAssertEqual(rowIdentifiers.count, 2)

        app.buttons["EXPENSES"].tap()
        eventually("expenses that match the search") { rowIdentifiers.count == 1 }
        XCTAssertTrue(row(containing: "-$7.00").exists)

        element("tab-Ledger").tap()
        waitFor(row(containing: "Bluebird"))
        element("tab-Search").tap()
        XCTAssertEqual(element("search-field").value as? String, "Search...")
        XCTAssertFalse(element("search-term").exists)
    }

    /// Coming back to the app loads what changed elsewhere.
    func testReloadOnResume() async throws {
        let user = try await newUser()
        try openHome(as: user)
        waitFor(element("first-run"))
        XCUIDevice.shared.press(.home)
        try await user.addEntry("Added On The Web", amount: 12, age: 1)
        app.activate()
        waitFor(row(containing: "Added On The Web"))
        XCTAssertEqual(profitTotal, "+ $12")
    }

    /// A new user sees the first-run text, the onboarding page, one account and no way to switch.
    func testEmptyAccount() async throws {
        let user = try await newUser()
        try openHome(as: user)
        waitFor(element("column-header"))
        waitFor(element("first-run"))
        XCTAssertEqual(profitTotal, "$0")
        XCTAssertFalse(element("load-more").exists)
        element("column-header").tap()
        XCTAssertEqual(element("account-header").label, "First Books")
        element("footer-logo").tap()
        XCTAssertFalse(app.buttons["Switch Account"].waitForExistence(timeout: 1))

        element("tab-Search").tap()
        waitFor(element("first-run"))
        element("tab-Snap!Clerk").tap()
        scrollTo("get-started").tap()
        waitFor(element("back"))
        element("back").tap()
        waitFor(element("get-started"))
        app.buttons["Upload New Receipt"].tap()
        waitFor(element("back"))
    }
}
