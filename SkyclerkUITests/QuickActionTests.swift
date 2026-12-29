//
// QuickActionTests.swift
//
// Created on 2026-12-29.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Uses the menu behind a long press on the app's icon, the way a person does.
final class QuickActionTests: SkyclerkUITestCase {
    private let homeScreen = XCUIApplication(bundleIdentifier: "com.apple.springboard")

    /// How far each choice lies from the middle of the icon. It differs by device and by where the icon is.
    private static var distances: [String: CGVector] = [:]

    /// These tests count on the sample user, who has as many accounts as a test asks for.
    override func setUp() async throws {
        try await super.setUp()
        if usesServer { throw XCTSkip("The accounts come from the sample data.") }
        if Self.distances.isEmpty { measureMenu() }
    }

    /// Goes to the Home Screen and finds the app's icon.
    private func findIcon() -> XCUIElement {
        XCUIDevice.shared.press(.home)
        let icon = homeScreen.icons["Skyclerk"].firstMatch
        waitFor(icon)
        for _ in 0..<5 where !icon.isHittable { homeScreen.swipeLeft() }
        return icon
    }

    /// Opens the menu once to see where the choices are.
    private func measureMenu() {
        app.terminate()
        let icon = findIcon(), middle = CGPoint(x: icon.frame.midX, y: icon.frame.midY)
        icon.press(forDuration: 1.5)
        for title in ["Snap!Clerk", "Add Expense", "Add Income"] {
            let choice = homeScreen.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
            waitFor(choice)
            Self.distances[title] = CGVector(dx: choice.frame.midX - middle.x, dy: choice.frame.midY - middle.y)
        }
        attachScreenshot("Icon menu")
        XCUIDevice.shared.press(.home)
    }

    /// Holds the icon, slides to a choice and lets go. It is one move, because the test tool can wait a minute before and
    /// after each tap in the open menu of a running app.
    private func choose(_ title: String) throws {
        let middle = findIcon().coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        middle.press(forDuration: 1.5, thenDragTo: middle.withOffset(try XCTUnwrap(Self.distances[title])))
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
    }

    /// With several accounts it asks which one, and then opens the form.
    func testAsksWhichAccount() throws {
        try launch(signedIn: true)
        waitFor(element("tab-add"))
        try choose("Add Expense")
        waitFor(app.staticTexts["Which account?"].firstMatch)
        attachScreenshot("Which account")
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Side Project")).firstMatch.tap()
        waitFor(app.staticTexts["Add Expense"].firstMatch)
        attachScreenshot("Add expense from the icon")
    }

    /// With one account the form opens at once, and a second choice takes its place.
    func testOneAccount() throws {
        try launch(signedIn: true, extra: ["SKYCLERK_DEMO_ACCOUNTS": "1"])
        waitFor(element("tab-add"))
        try choose("Snap!Clerk")
        waitFor(element("receipt-from-camera"))
        try choose("Add Income")
        waitFor(app.staticTexts["Add Income"].firstMatch)
        XCTAssertFalse(element("picker").exists)
        XCTAssertFalse(element("dialog").exists, "Nothing was filled in, so nothing is asked")
    }

    /// The system's photo picker lies above everything the app draws, so it has to go before the app can ask anything.
    func testClosesThePhotoPicker() throws {
        try launch(signedIn: true)
        waitFor(element("tab-add"))
        try choose("Snap!Clerk")
        waitFor(app.staticTexts["Which account?"].firstMatch)
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Side Project")).firstMatch.tap()
        waitFor(element("receipt-from-library"))
        element("receipt-from-library").tap()
        XCTAssertTrue(element("receipt-from-library").wait(for: \.isHittable, toEqual: false, timeout: 10))
        try choose("Add Income")
        let account = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Side Project")).firstMatch
        waitFor(account)
        XCTAssertTrue(account.isHittable)
        account.tap()
        waitFor(app.staticTexts["Add Income"].firstMatch)
    }

    /// The app is not running when the choice is made. iOS then starts it without a test's variables, so the simulator
    /// has to be booted with SIMCTL_CHILD_SKYCLERK_DEMO=1 for this one.
    func testFromAClosedApp() throws {
        guard ProcessInfo.processInfo.environment["SKYCLERK_DEMO"] == "1" else {
            throw XCTSkip("Boot the simulator with SIMCTL_CHILD_SKYCLERK_DEMO=1.")
        }
        try launch(signedIn: true)
        waitFor(element("tab-add"))
        app.terminate()
        try choose("Add Expense")
        waitFor(app.staticTexts["Which account?"].firstMatch)
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Side Project")).firstMatch.tap()
        waitFor(app.staticTexts["Add Expense"].firstMatch)
    }
}
