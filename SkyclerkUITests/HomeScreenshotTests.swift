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
        shootWhilePulling(by: 0.09, "68-home-refresh-pulling")
        shootWhilePulling(by: 0.45, "69-home-refreshing-finger-down")
        XCTAssertTrue(app.staticTexts["Refreshing..."].waitForNonExistence(timeout: 6))
        pullDown(by: 0.4, hold: 0)
        waitFor(app.staticTexts["Refreshing..."], timeout: 3)
        attachScreenshot("70-home-refreshing")
        XCTAssertTrue(app.staticTexts["Refreshing..."].waitForNonExistence(timeout: 6))

        scrollList(by: -0.42)
        shoot("63-home-ledger-scrolled")
        for _ in 0..<12 where !canLoadMore { app.swipeUp() }
        shoot("64-home-ledger-load-more")
        element("load-more").tap()
        XCTAssertTrue(element("load-more").waitForNonExistence(timeout: 5))
        for _ in 0..<4 { app.swipeUp() }
        shoot("65-home-ledger-end-of-list")

        element("tab-Ledger").tap()
        app.buttons["INCOME"].tap()
        XCTAssertTrue(row(containing: "Bluebird").waitForNonExistence(timeout: 5))
        scrollToTop(first: "$4,200.00")
        shoot("66-home-filter-income")
        app.buttons["EXPENSES"].tap()
        waitFor(row(containing: "Bluebird"))
        scrollToTop(first: "-$14.75")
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
        element("tab-Settings").tap()
        waitFor(element("Setup Your Subscription"))
        shoot("146-empty-user-settings")
    }

    /// A new account before and after its first entry.
    func testFirstEntry() async throws {
        let user = try await newUser(company: "Rose City Studio")
        try openHome(as: user)
        waitFor(element("column-header"))
        shoot("10-home-ledger-empty")
        element("tab-Snap!Clerk").tap()
        shoot("11-home-snapclerk-empty")
        element("tab-Search").tap()
        shoot("12-home-search-empty")
        element("tab-Settings").tap()
        waitFor(element("Setup Your Subscription"))
        shoot("13-settings-trial")
        try await user.addEntry("Cascade Design Co", amount: 2450, age: 1)
        try openHome(as: user, extra: ["SKYCLERK_HOME_EVENT": "saved"])
        waitFor(element("toast"))
        settleAndShoot("34-home-toast-entry-saved")
        XCTAssertTrue(element("toast").waitForNonExistence(timeout: 4))
        shoot("35-home-ledger-one-entry")
    }

    /// The states that need a slow server or receipts someone has looked at. Always on sample data.
    func testSampleStates() throws {
        try openSample(["SKYCLERK_DEMO_HOLD": "GET /oauth/me"])
        shoot("60-home-before-data-loads")

        try openSample([:])
        element("tab-Snap!Clerk").tap()
        waitFor(element("receipt-1"))
        shoot("147-home-snapclerk-statuses")

        try openSample(["SKYCLERK_DEMO_HOLD": "POST /api/v3/1/snapclerk", "SKYCLERK_HOME_EVENT": "uploading"])
        element("tab-Snap!Clerk").tap()
        waitFor(element("toast"))
        settleAndShoot("100-home-snapclerk-uploading-toast")
        XCTAssertTrue(element("toast").waitForNonExistence(timeout: 5))
        attachScreenshot("101-home-snapclerk-uploading-row")
    }

    /// Opens Home on sample data, also when the run has a server.
    private func openSample(_ extra: [String: String]) throws {
        try launch(signedIn: false, extra: ["SKYCLERK_DEMO": "1", "SKYCLERK_SIGNED_OUT": "0"].merging(extra) { $1 })
        waitFor(element("tab-Ledger"))
    }

    /// Moves the list by a share of the screen and stops it there.
    private func scrollList(by share: Double) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7 + share)),
                   withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// Scrolls until the first row is clear of the header. A filter keeps the old position. The last swipe may start a refresh.
    private func scrollToTop(first text: String) {
        let first = row(containing: text)
        for _ in 0..<15 where !first.exists || first.frame.minY < element("column-header").frame.maxY { app.swipeDown() }
        _ = app.staticTexts["Refreshing..."].waitForExistence(timeout: 1)
        XCTAssertTrue(app.staticTexts["Refreshing..."].waitForNonExistence(timeout: 6))
    }

    /// Takes the picture from a timer, because the drag only returns once the finger is up again.
    private func shootWhilePulling(by share: Double, _ name: String) {
        let timer = Timer(timeInterval: 2.5, repeats: false) { _ in MainActor.assumeIsolated { self.attachScreenshot(name) } }
        RunLoop.main.add(timer, forMode: .common)
        pullDown(by: share, hold: 3)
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
