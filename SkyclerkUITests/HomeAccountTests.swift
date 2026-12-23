//
// HomeAccountTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// The header row, the account switcher and what other screens leave behind on Home.
final class HomeAccountTests: HomeUITestCase {
    /// Tapping the row swaps it, on Ledger and Search together, and the logo only works while the name shows.
    func testHeaderToggle() throws {
        try launch(signedIn: true)
        waitFor(element("account-header"))
        element("account-header").tap()
        waitFor(element("column-header"))
        element("footer-logo").tap()
        XCTAssertFalse(app.buttons["Switch Account"].waitForExistence(timeout: 1))
        element("tab-Search").tap()
        waitFor(element("column-header"))
        element("column-header").tap()
        waitFor(element("account-header"))
        openSwitcher()

        // Snap!Clerk always shows the name, so the logo works there whatever the other tabs show.
        element("account-header").tap()
        element("tab-Snap!Clerk").tap()
        waitFor(element("account-header"))
        element("account-header").tap()
        XCTAssertTrue(element("account-header").exists)
        openSwitcher()

        element("tab-Settings").tap()
        element("footer-logo").tap()
        XCTAssertFalse(app.buttons["Switch Account"].waitForExistence(timeout: 1))
    }

    /// Every list and the total follow the account, and the choice survives a relaunch.
    func testAccountSwitch() async throws {
        let user = try await newUser()
        let second = try await user.addAccount("Second Books")
        try await user.addEntry("First Vendor", amount: 100, age: 1)
        try await user.addEntry("Second Vendor", amount: -40, age: 1, account: second)
        try openHome(as: user)
        waitFor(row(containing: "First Vendor"))
        XCTAssertEqual(profitTotal, "+ $100")
        XCTAssertEqual(element("account-header").label, "First Books")

        element("footer-logo").tap()
        waitFor(app.buttons["Switch Account"])
        app.buttons["Second Books"].tap()
        app.buttons["Switch Account"].tap()
        waitFor(row(containing: "Second Vendor"))
        XCTAssertFalse(row(containing: "First Vendor").exists)
        eventually("the other total") { profitTotal == "-$40" }
        XCTAssertEqual(element("account-header").label, "Second Books")
        element("tab-Snap!Clerk").tap()
        XCTAssertEqual(element("account-header").label, "Second Books")
        element("tab-Search").tap()
        XCTAssertTrue(row(containing: "Second Vendor").exists)

        app.terminate()
        app.launchEnvironment["SKYCLERK_RESET"] = "0"
        app.launch()
        waitFor(row(containing: "Second Vendor"))
        XCTAssertEqual(element("account-header").label, "Second Books")
    }

    /// The add buttons open their screens, on Settings too, and coming back changes nothing.
    func testAddButtons() throws {
        try launch(signedIn: true)
        for tab in ["tab-Ledger", "tab-Settings"] {
            waitFor(element(tab))
            element(tab).tap()
            for button in ["Add Income", "Add Expense"] {
                app.buttons[button].firstMatch.tap()
                waitFor(element("back"))
                element("back").tap()
                XCTAssertTrue(element(tab).waitForExistence(timeout: 5))
                XCTAssertTrue(element(tab).isSelected)
            }
        }
    }

    /// Saving and deleting return to the full list with their messages.
    func testEntryToasts() async throws {
        let messages = ["saved": "Your ledger entry has been saved.", "deleted": "Your ledger entry has been deleted.",
                        "subscribed": "Your Subscription has been updated. Thanks!"]
        for (name, text) in messages {
            try launch(signedIn: !usesServer, extra: event(named: name, user: usesServer ? try await newUser() : nil))
            waitFor(element("toast"))
            XCTAssertEqual(element("toast").label, text)
            if name == "deleted" { settleAndShoot("90-home-toast-entry-deleted") }
            XCTAssertTrue(element("toast").waitForNonExistence(timeout: 4))
        }
    }

    /// A submitted receipt shows its message and ends up in the list as pending.
    func testReceiptUpload() async throws {
        let user = try await newUser()
        try openHome(as: user, extra: ["SKYCLERK_HOME_EVENT": "uploading"])
        waitFor(element("toast"))
        XCTAssertEqual(element("toast").label, "Uploading receipt... (You can close the app)")
        element("tab-Snap!Clerk").tap()
        let receipt = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'receipt-' AND label CONTAINS 'Pending' AND label CONTAINS 'Meals'")).firstMatch
        waitFor(receipt)
        XCTAssertFalse(element("get-started").exists)
        XCTAssertTrue(element("toast").waitForNonExistence(timeout: 5))
        attachScreenshot("102-home-snapclerk-after-upload")
        pullDown()
        waitFor(app.staticTexts["Refreshing..."], timeout: 3)
        XCTAssertTrue(app.staticTexts["Refreshing..."].waitForNonExistence(timeout: 5))
        XCTAssertTrue(receipt.exists)
    }

    /// The launch values that make Home act as if another screen had just finished.
    private func event(named name: String, user: LocalUser?) -> [String: String] {
        var values = ["SKYCLERK_HOME_EVENT": name]
        if let user { values.merge(["SKYCLERK_EMAIL": user.email, "SKYCLERK_PASSWORD": user.password]) { $1 } }
        return values
    }

    /// Opens the switcher with the logo and closes it by tapping outside, since it has no cancel button.
    private func openSwitcher() {
        element("footer-logo").tap()
        waitFor(app.buttons["Switch Account"])
        XCTAssertTrue(app.staticTexts["Your Accounts"].exists)
        XCTAssertFalse(app.buttons["Cancel"].exists)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12)).tap()
        XCTAssertTrue(app.buttons["Switch Account"].waitForNonExistence(timeout: 5))
    }
}
