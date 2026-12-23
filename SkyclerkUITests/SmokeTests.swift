//
// SmokeTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Checks that the app starts, moves between screens and shows its overlays.
final class SmokeTests: SkyclerkUITestCase {
    /// Signed out, the app opens on the intro, and only the footer button leads back from login.
    func testIntroAndBack() throws {
        try launch(signedIn: false)
        waitFor(element("intro-login"))
        attachScreenshot("Intro")
        element("intro-login").tap()
        waitFor(element("back"))
        swipeFromLeftEdge()
        swipeAcrossContent()
        XCTAssertFalse(element("intro-login").waitForExistence(timeout: 1), "Swiping must not go back")
        element("back").tap()
        waitFor(element("intro-login"))
    }

    /// Signed in, the app opens on Home and the tabs switch.
    func testHomeTabs() throws {
        try launch(signedIn: true)
        waitFor(element("tab-Settings"))
        attachScreenshot("Home")
        element("tab-Settings").tap()
        waitFor(app.buttons["Logout"])
        app.buttons["Logout"].tap()
        waitFor(element("intro-login"))
    }

    /// Every overlay opens and closes. The gallery runs on sample data, also when the run has a server.
    func testOverlays() throws {
        try launch(signedIn: false, extra: ["SKYCLERK_DEMO": "1", "SKYCLERK_SIGNED_OUT": "0", "SKYCLERK_GALLERY": "1"])
        let steps: [(open: String, close: String)] = [
            ("Message", "Ok"), ("Confirm", "Yes, I am sure."), ("Prompt", "Cancel"), ("Radio", "Select"), ("Checkboxes", "Select"),
        ]
        for step in steps {
            scrollTo("gallery-\(step.open)").tap()
            waitFor(app.buttons[step.close])
            attachScreenshot("Gallery \(step.open)")
            app.buttons[step.close].tap()
            XCTAssertTrue(app.buttons[step.close].waitForNonExistence(timeout: 5))
        }
        scrollTo("gallery-Loading").tap()
        waitFor(element("loading"))
        attachScreenshot("Gallery Loading")
        XCTAssertTrue(element("loading").waitForNonExistence(timeout: 8))
        scrollTo("gallery-Toast").tap()
        waitFor(element("toast"))
        attachScreenshot("Gallery Toast")
        app.swipeDown()
        app.buttons["Date"].firstMatch.tap()
        waitFor(app.buttons["Done"])
        attachScreenshot("Gallery Date picker")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 5))
    }
}
