//
// SettingsEndToEndTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// The rows of Settings that lead out of the app, and the page's texts.
final class SettingsEndToEndTests: EndToEndTestCase {
    /// Sections, version and the red button.
    func testTexts() throws {
        try openSample()
        openSettings()
        for title in ["ACCOUNT", "SUPPORT", "DOCUMENTS", "APP INFO"] { XCTAssertTrue(app.staticTexts[title].exists, title) }
        XCTAssertEqual(element("Version").label, "Version, 4.0.0")
        XCTAssertEqual(scrollTo("logout").label, "Logout")
        XCTAssertTrue(isRed(try color(of: element("logout"), x: 12, y: 14)))
    }

    /// Every outside page has the hybrid's address. The app shows it instead of opening it, so production is never visited.
    func testLinks() throws {
        try openSample(["SKYCLERK_SHOW_LINKS": "1"])
        openSettings()
        for (row, address) in [("Help Center", "https://skyclerk.com/support"), ("Contact Support", "https://skyclerk.com/contact-us"),
                               ("Privacy Policy", "https://skyclerk.com/privacy-policy"), ("Terms of Service", "https://skyclerk.com/terms-of-service")] {
            scrollTo(row).tap()
            answerAlert("Link", address)
        }
    }

    /// A subscription bought on the website is managed there, after asking.
    func testManageOnWebsite() throws {
        try openSample(["SKYCLERK_SHOW_LINKS": "1", "SKYCLERK_DEMO_BILLING": "Active/Stripe"])
        openSettings()
        waitFor(element("Manage Subscription"))
        element("Manage Subscription").tap()
        let text = "It seems you have upgraded your account via our website. Please visit https://app.skyclerk.com to manage your subscription."
        answerAlert("Subscription Via Website", text, button: "Cancel")
        XCTAssertFalse(app.staticTexts["Link"].waitForExistence(timeout: 1))
        element("Manage Subscription").tap()
        answerAlert("Subscription Via Website", text, button: "Go to app.skyclerk.com")
        answerAlert("Link", "https://app.skyclerk.com/settings/billing")
    }

    /// A subscription bought in the App Store is managed there.
    func testManageInAppStore() throws {
        try openSample(["SKYCLERK_SHOW_LINKS": "1", "SKYCLERK_DEMO_BILLING": "Active/Apple In-App"])
        openSettings()
        waitFor(element("Manage Subscription"))
        element("Manage Subscription").tap()
        answerAlert("Link", "itms-apps://apps.apple.com/account/subscriptions")
    }
}
