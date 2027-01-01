//
// PaywallTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Who sees the paywall, and the ways out of it. The states run on sample data, since no API can set them,
/// and nothing here buys anything.
final class PaywallTests: SkyclerkUITestCase {
    /// On a trial the paywall can be left, and the key follows the chosen plan.
    func testTrial() throws {
        try launchSample(["SKYCLERK_DEMO_BILLING": "Trial/None", "SKYCLERK_SCREEN": "paywall"])
        waitFor(element("subscribe"))
        waitFor(element("back"))
        XCTAssertTrue(element("subscribe").label.contains("a year"))
        settleAndShoot("paywall-trial")
        scrollTo("plan-Monthly").tap()
        XCTAssertTrue(element("subscribe").label.contains("a month"))
        scrollTo("restore")
        XCTAssertFalse(element("cancel-account").exists)
        element("back").tap()
        waitFor(element("tab-more"))
    }

    /// Accounts that owe money are sent to a paywall without a way back, where the account can be cancelled.
    func testPaymentDue() throws {
        try launchSample(["SKYCLERK_DEMO_BILLING": "Expired/None", "SKYCLERK_DEMO_ACCOUNTS": "1"])
        waitFor(element("subscribe"), timeout: 25)
        XCTAssertFalse(element("back").exists)
        XCTAssertFalse(element("paywall-later").exists)
        XCTAssertFalse(element("paywall-switch").exists)
        settleAndShoot("paywall-forced")
        scrollTo("cancel-account").tap()
        waitFor(element("dialog"))
        settleAndShoot("paywall-cancel")
        app.buttons["Keep it"].tap()
        XCTAssertTrue(element("dialog").waitForNonExistence(timeout: 5))
        element("cancel-account").tap()
        waitFor(element("dialog"))
        app.buttons["Delete"].tap()
        answerAlert("Account deleted", "Your account was successfully deleted.")
        waitFor(element("intro-login"))
    }

    /// Someone with another account can open that one from the name at the top of the paywall.
    func testSwitchAccountFromTheName() throws {
        try launchSample(["SKYCLERK_DEMO_BILLING": "Expired/None"])
        waitFor(element("subscribe"), timeout: 25)
        tap(element("account-switcher"), toOpen: element("picker"))
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Side Project'")).firstMatch.tap()
        waitFor(app.buttons.matching(NSPredicate(format: "label == 'Account: Side Project'")).firstMatch)
    }

    /// An account that pays on the website is never sent to the App Store.
    func testPaidOnWebsite() throws {
        try launchSample(["SKYCLERK_DEMO_BILLING": "Delinquent/Stripe"])
        waitFor(element("tab-more"))
        XCTAssertFalse(element("subscribe").waitForExistence(timeout: 12), "A second subscription must not be offered")
    }

    /// Two columns on a wide window.
    func testWide() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("Needs an iPad, which is wide in landscape.") }
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        for look in ["light", "dark"] {
            try launchSample(["SKYCLERK_DEMO_BILLING": "Expired/None", "SKYCLERK_LOOK": look])
            waitFor(element("subscribe"), timeout: 25)
            settleAndShoot("wide-paywall-\(look)")
        }
        try launchSample(["SKYCLERK_SCREEN": "paywall"])
        waitFor(element("subscribe"))
        settleAndShoot("wide-paywall-trial")
    }

    /// Opens the app on sample data, also when the run has a server.
    private func launchSample(_ extra: [String: String]) throws {
        try launch(signedIn: false, extra: extra.merging(["SKYCLERK_DEMO": "1", "SKYCLERK_SIGNED_OUT": "0"]) { $1 })
    }
}
