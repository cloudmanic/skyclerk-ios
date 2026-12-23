//
// SubscriptionEndToEndTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

import StoreKitTest

/// What the server's pings do to a running app: subscriptions that end, sessions that end, and no answer at all.
final class SubscriptionEndToEndTests: EndToEndTestCase {
    /// A trial that ends while the app is open brings up the paywall, which has no way back.
    func testTrialEndsWhileOpen() async throws {
        let user = try await requiredUser()
        try BillingScript.set(user.email, "Trial", "None")
        try openHome(as: user)
        openSettings()
        waitFor(element("Setup Your Subscription"))
        element("Setup Your Subscription").tap()
        waitFor(element("back"))
        element("back").tap()

        for status in ["Expired", "Delinquent"] {
            try BillingScript.set(user.email, status, "None")
            waitFor(app.staticTexts["Skyclerk Upgrade"], timeout: 20)
            for text in ["Unlimited Transactions", "Unlimited Contacts", "Unlimited Storage", "100 Snap!Clerks / Month",
                         "It's Time To Choose a Plan"] {
                XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", [text, text.replacing(" ", with: ",  ", maxReplacements: 1)]))
                    .firstMatch.exists, text)
            }
            XCTAssertTrue(element("buy-Monthly").label.hasPrefix("CHOOSE MONTHLY - $"))
            XCTAssertTrue(element("buy-Yearly").label.hasPrefix("CHOOSE YEARLY - $"))
            XCTAssertFalse(element("back").exists)
            attachScreenshot("e2e-paywall-\(status)")
            try BillingScript.set(user.email, "Trial", "None")
            relaunch()
            waitFor(element("tab-Ledger"), timeout: 20)
        }
    }

    /// Everyone who pays or has a payment processor keeps Home, whatever the state of the payment.
    func testWhoKeepsHome() async throws {
        let user = try await requiredUser()
        try BillingScript.set(user.email, "Active", "Apple")
        try openHome(as: user, extra: ["SKYCLERK_SHOW_LINKS": "1"])
        for processor in ["Apple", "Stripe"] {
            for status in ["Active", "Delinquent", "Expired"] {
                try BillingScript.set(user.email, status, processor)
                relaunch()
                openSettings()
                waitFor(element("Manage Subscription"))
                XCTAssertFalse(element("Setup Your Subscription").exists)
                XCTAssertFalse(element("buy-Monthly").waitForExistence(timeout: 12), "\(status) with \(processor)")
                element("Manage Subscription").tap()
                if processor == "Apple" {
                    answerAlert("Link", "itms-apps://apps.apple.com/account/subscriptions")
                } else {
                    answerAlert("Subscription Via Website", nil, button: "Cancel")
                }
            }
        }
    }

    /// An expired account buys the monthly plan on the paywall and is back in business.
    func testMonthlyPurchaseFromThePaywall() async throws {
        let store = try SKTestSession(configurationFileNamed: "Skyclerk")
        store.resetToDefaultState()
        store.clearTransactions()
        store.disableDialogs = true
        defer { store.clearTransactions() }
        let user = try await requiredUser()
        try BillingScript.set(user.email, "Expired", "None")
        try openHome(as: user)
        waitFor(element("buy-Monthly"), timeout: 20)
        element("buy-Monthly").tap()
        expectToast("Your Subscription has been updated. Thanks!", timeout: 20)
        waitFor(element("tab-Ledger"))
        XCTAssertTrue(element("tab-Ledger").isSelected)
        let billing = try await user.get("account/billing")
        XCTAssertEqual(billing["subscription"] as? String, "Monthly")
        XCTAssertEqual(billing["status"] as? String, "Active")
        XCTAssertEqual(billing["payment_processor"] as? String, "Apple In-App")
        XCTAssertFalse(element("buy-Monthly").waitForExistence(timeout: 12), "The next ping must leave Home alone")
    }

    /// When a ping says "logout" the login screen appears, without a word.
    func testServerAsksForLogout() async throws {
        let user = try await requiredUser(), proxy = try await makeProxy()
        try openHome(as: user, through: proxy)
        waitFor(element("first-run"))
        proxy.rules.withLock { $0.answers["GET ping"] = #"{"status":"logout"}"# }
        waitFor(element("login-submit"), timeout: 20)
        XCTAssertFalse(element("alert").exists)
        relaunch()
        waitFor(element("intro-login"), timeout: 20)
    }

    /// Half a minute without a connection neither signs the user out nor shows a message, and then all works again.
    func testOffline() async throws {
        let user = try await requiredUser(), proxy = try await makeProxy()
        _ = try await user.addEntry(contact: user.addContact(name: "Loaded Before"), amount: 10)
        try openHome(as: user, through: proxy)
        waitFor(row(containing: "Loaded Before"))
        proxy.rules.withLock { $0.isOffline = true }
        let end = Date().addingTimeInterval(32)
        while Date() < end {
            XCTAssertTrue(element("tab-Ledger").exists)
            XCTAssertFalse(element("alert").exists)
            XCTAssertTrue(row(containing: "Loaded Before").exists)
            try await Task.sleep(for: .seconds(4))
        }
        openEditor("Add Expense")
        fillEntry(contact: "Written Offline", category: "Lunch", amount: "5")
        element("submit").tap()
        answerAlert("Ledger Errors", "We could not reach Skyclerk. Please check your connection and try again.", button: "Ok")
        proxy.rules.withLock { $0.isOffline = false }
        element("submit").tap()
        waitForHome()
        waitFor(row(containing: "Written Offline"))
    }
}
