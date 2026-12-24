//
// SmokeTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Checks that the app starts, that every place opens and that the shell's keys lead where they say.
final class SmokeTests: SkyclerkUITestCase {
    /// Signed out, the app opens on the intro, and both the Back key and a swipe lead back from login.
    func testIntroAndBack() throws {
        try launch(signedIn: false)
        waitFor(element("intro-login"))
        attachScreenshot("Intro")
        element("intro-login").tap()
        waitFor(element("login-submit"))
        attachScreenshot("Login")
        element("back").tap()
        waitFor(element("intro-login"))
        element("intro-login").tap()
        waitFor(element("login-submit"))
        swipeFromLeftEdge()
        waitFor(element("intro-login"))
    }

    /// Signed in, the five places are there and each one opens.
    func testPlaces() throws {
        try launch(signedIn: true)
        for tab in ["tab-dashboard", "tab-ledger", "tab-add", "tab-snapClerk", "tab-more"] { waitFor(element(tab)) }
        for (tab, title) in [("tab-ledger", "Ledger"), ("tab-snapClerk", "Snap!Clerk"), ("tab-more", "More"), ("tab-dashboard", "Dashboard")] {
            element(tab).tap()
            // The Dashboard is headed by the business's name, so it is known by its sign.
            waitFor(tab == "tab-dashboard" ? element("dashboard-headline") : app.staticTexts[title].firstMatch)
            attachScreenshot(title)
        }
    }

    /// The Add key opens the chooser, whose keys open their sheets, and Close leaves them.
    func testAddChooser() throws {
        try launch(signedIn: true)
        waitFor(element("tab-add"))
        element("tab-add").tap()
        for key in ["add-income", "add-expense", "snap-receipt"] { waitFor(element(key)) }
        attachScreenshot("Add chooser")
        element("add-income").tap()
        waitFor(app.staticTexts["Add Income"].firstMatch)
        element("close").tap()
        XCTAssertTrue(element("close").waitForNonExistence(timeout: 5))
        waitFor(element("tab-add"))
    }

    /// A pushed screen hides the bottom bar and offers Back; More ends the session.
    func testPushBackAndLogout() throws {
        try launch(signedIn: true)
        openMore()
        element("Profile").tap()
        waitFor(element("back"))
        XCTAssertFalse(element("tab-add").exists, "The bottom bar belongs to first screens only")
        swipeFromLeftEdge()
        waitFor(element("tab-add"))
        scrollTo("logout").tap()
        waitFor(element("intro-login"))
    }

    /// On a window wide enough, the places move to a sidebar with the three add keys low in it.
    /// The pictures of the wide layout come from here, since only a test can turn the simulator.
    func testSidebarOnAWideWindow() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("Needs an iPad, which is wide in landscape.") }
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        for name in ["light", "dark"] {
            let look = ["SKYCLERK_LOOK": name]
            try launch(signedIn: true, extra: look)
            for key in ["tab-dashboard", "tab-more", "add-income", "add-expense", "snap-receipt"] { waitFor(element(key)) }
            XCTAssertFalse(element("tab-add").exists, "The sidebar has its own add keys")
            attachScreenshot("wide-dashboard-\(name)")
            element("tab-more").tap()
            waitFor(element("logout"))
            attachScreenshot("wide-more-\(name)")
            element("Profile").tap()
            waitFor(element("back"))
            attachScreenshot("wide-pushed-\(name)")
            element("add-expense").tap()
            waitFor(element("close"))
            attachScreenshot("wide-sheet-\(name)")
            for page in ["sample", "rows", "groups", "forms", "dialog", "picker"] {
                try launch(signedIn: false, extra: ["SKYCLERK_DEMO": "1", "SKYCLERK_SIGNED_OUT": "0", "SKYCLERK_GALLERY": page, "SKYCLERK_LOOK": name])
                waitFor(app.buttons["Sample"].firstMatch)
                attachScreenshot("wide-gallery-\(page)-\(name)")
            }
            try launch(signedIn: false, extra: look)
            waitFor(element("intro-login"))
            attachScreenshot("wide-intro-\(name)")
            element("intro-login").tap()
            waitFor(element("login-submit"))
            attachScreenshot("wide-login-\(name)")
        }
    }
}
