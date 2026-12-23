//
// HomeScreenshotTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Walks Home on the seeded users and keeps a picture of every state, named after the hybrid captures they are compared with.
/// Only looks; it changes nothing on the server.
final class HomeScreenshotTests: HomeUITestCase {
    /// The states of the user with entries, receipts and two accounts.
    func testSeededUser() throws {
        try openSeeded("tester@example.com")
        waitFor(row(containing: "Acme Design"))
        shoot("61-home-ledger-account-header")
        element("account-header").tap()
        shoot("62-home-ledger-column-header")
        pullDown(by: 0.4, hold: 0)
        waitFor(app.staticTexts["Refreshing..."], timeout: 3)
        attachScreenshot("70-home-refreshing")
        XCTAssertTrue(app.staticTexts["Refreshing..."].waitForNonExistence(timeout: 6))

        for _ in 0..<12 where !(element("load-more").exists && element("load-more").isHittable) { app.swipeUp() }
        shoot("64-home-ledger-load-more")
        element("load-more").tap()
        XCTAssertTrue(element("load-more").waitForNonExistence(timeout: 5))
        for _ in 0..<4 { app.swipeUp() }
        shoot("65-home-ledger-end-of-list")

        element("tab-Ledger").tap()
        app.buttons["INCOME"].tap()
        XCTAssertTrue(row(containing: "Bluebird").waitForNonExistence(timeout: 5))
        while !row(containing: "$4,200.00").exists { app.swipeDown() }
        shoot("66-home-filter-income")
        app.buttons["EXPENSES"].tap()
        waitFor(row(containing: "Bluebird"))
        shoot("67-home-filter-expenses")

        element("tab-Ledger").tap()
        element("column-header").tap()
        waitFor(row(containing: "Acme Design"))
        element("footer-logo").tap()
        waitFor(app.buttons["Switch Account"])
        shoot("71-home-account-switcher-ledger")
        app.buttons["Second Account LLC"].tap()
        app.buttons["Switch Account"].tap()
        waitFor(row(containing: "Harbor Supply"))
        shoot("72-home-second-account")
        element("tab-Snap!Clerk").tap()
        waitFor(element("get-started"))
        shoot("73-home-snapclerk-second-account-empty")
        element("footer-logo").tap()
        waitFor(app.buttons["Switch Account"])
        shoot("74-home-account-switcher-snapclerk")
        app.buttons["Rebuild Test Co"].tap()
        app.buttons["Switch Account"].tap()
        XCTAssertTrue(element("get-started").waitForNonExistence(timeout: 5))
        shoot("75-home-snapclerk-list")

        element("tab-Search").tap()
        shoot("76-home-search-tab")
        element("search-field").tap()
        element("search-field").typeText("acme")
        shoot("77-home-search-typed")
        element("search-button").tap()
        waitFor(element("search-term"))
        XCTAssertTrue(row(containing: "Bluebird").waitForNonExistence(timeout: 5))
        shoot("78-home-search-results")
        element("search-field").tap()
        element("search-field").typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + "zzz")
        element("search-button").tap()
        waitFor(row(containing: "Bluebird"))
        shoot("79-home-search-no-match-shows-all")
    }

    /// The states of a user with nothing yet.
    func testEmptyUser() throws {
        try openSeeded("empty@example.com")
        waitFor(element("column-header"))
        shoot("143-empty-user-ledger")
        element("tab-Snap!Clerk").tap()
        shoot("144-empty-user-snapclerk")
        element("tab-Search").tap()
        shoot("145-empty-user-search")
    }

    /// Signs in as a seeded user, whose password `make uitest` passes on. Skips anywhere else.
    private func openSeeded(_ email: String) throws {
        let values = ProcessInfo.processInfo.environment
        guard usesServer, values["SKYCLERK_EMAIL"] == "tester@example.com", let password = values["SKYCLERK_PASSWORD"] else {
            throw XCTSkip("Needs SERVER=local with the seeded users.")
        }
        try launch(signedIn: false, extra: ["SKYCLERK_EMAIL": email, "SKYCLERK_PASSWORD": password])
        waitFor(element("tab-Ledger"))
    }

    /// Lets animations and pictures settle before taking the picture.
    private func shoot(_ name: String) {
        RunLoop.current.run(until: Date().addingTimeInterval(1))
        attachScreenshot(name)
    }
}
