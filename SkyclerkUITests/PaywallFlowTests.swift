//
// PaywallFlowTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import StoreKitTest
import XCTest

/// What each kind of subscription sees, and buying one. The states run on sample data, since no API can set them.
final class PaywallFlowTests: SkyclerkUITestCase {
    /// On a trial the paywall opens from Settings and can be left.
    func testTrial() throws {
        try launchDemo(billing: "Trial/None")
        openSettings()
        waitFor(element("Setup Your Subscription"))
        element("Setup Your Subscription").tap()
        waitFor(element("buy-Monthly"))
        waitFor(element("back"))
        settleAndShoot("130-paywall-trial-with-back")
        app.swipeUp()
        settleAndShoot("131-paywall-trial-scrolled")
        element("back").tap()
        waitFor(element("Setup Your Subscription"))
    }

    /// Expired and delinquent accounts that can buy in the App Store are sent to a paywall without a way back.
    func testPaymentDue() throws {
        for (status, name) in [("Expired", "132-paywall-expired-no-back"), ("Delinquent", "133-paywall-delinquent-no-back")] {
            try launchDemo(billing: "\(status)/None")
            waitFor(element("buy-Monthly"), timeout: 20)
            settleAndShoot(name)
            XCTAssertFalse(element("back").exists)
        }
    }

    /// An account that pays on the website keeps Home, and Settings explains where to manage it.
    func testPaymentDueOnWebsite() throws {
        try launchDemo(billing: "Delinquent/Stripe")
        openSettings()
        waitFor(element("Manage Subscription"))
        XCTAssertFalse(element("buy-Monthly").waitForExistence(timeout: 12), "A second subscription must not be offered")
        settleAndShoot("135-settings-active-stripe")
        element("Manage Subscription").tap()
        answerAlert("Subscription Via Website", nil, screenshot: "136-settings-stripe-manage-alert", button: "Cancel")
        XCTAssertTrue(element("Manage Subscription").exists)
    }

    /// An App Store subscriber can manage the subscription.
    func testAppleSubscriber() throws {
        try launchDemo(billing: "Active/Apple In-App")
        openSettings()
        waitFor(element("Manage Subscription"))
        settleAndShoot("134-settings-active-apple")
        XCTAssertFalse(element("Setup Your Subscription").exists)
    }

    /// Buying reports the plan to the server, returns Home and says thanks.
    func testPurchase() async throws {
        let store = try SKTestSession(configurationFileNamed: "Skyclerk")
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
        defer { store.clearTransactions() }
        let user = try await launchAsNewUser()
        openSettings()
        waitFor(element("Setup Your Subscription"))
        element("Setup Your Subscription").tap()
        waitFor(element("buy-Yearly"))
        element("buy-Yearly").tap()
        waitFor(app.staticTexts["Your Subscription has been updated. Thanks!"], timeout: 20)
        // At once, because the toast is gone after two seconds.
        attachScreenshot("137-home-toast-subscription-updated")
        waitFor(element("tab-Ledger"))
        if let user {
            let billing = try await user.get("account/billing")
            XCTAssertEqual(billing["payment_processor"] as? String, "Apple In-App")
            XCTAssertEqual(billing["subscription"] as? String, "Yearly")
            XCTAssertEqual(billing["status"] as? String, "Active")
        }
    }

    /// Opens Home on sample data with a given subscription, also when the run has a server. Sample data needs no login,
    /// and asking for one would skip the test when no login is set.
    private func launchDemo(billing: String) throws {
        try launch(signedIn: false, extra: ["SKYCLERK_DEMO": "1", "SKYCLERK_SIGNED_OUT": "0", "SKYCLERK_DEMO_BILLING": billing])
    }
}
