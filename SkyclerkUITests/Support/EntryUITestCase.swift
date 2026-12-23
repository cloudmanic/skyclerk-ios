//
// EntryUITestCase.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Base for the tests of the entry, label and receipt screens.
class EntryUITestCase: SkyclerkUITestCase {
    /// Opens a screen directly, on sample data or as the given user of the test server.
    func open(_ screen: String, as server: TestServer?) {
        let environment = ProcessInfo.processInfo.environment
        var values = ["SKYCLERK_RESET": "1", "SKYCLERK_SCREEN": screen]
        if let server {
            for name in ["SKYCLERK_SERVER_URL", "SKYCLERK_CLIENT_ID", "SKYCLERK_TURNSTILE_TOKEN"] { values[name] = environment[name] }
            values["SKYCLERK_EMAIL"] = server.email
            values["SKYCLERK_PASSWORD"] = server.password
        } else {
            values["SKYCLERK_DEMO"] = "1"
        }
        app.launchEnvironment = values
        app.launch()
        waitFor(element("back"), timeout: 30)
        if server != nil { allowLocation() }
    }

    /// A fresh user when the run has a server, otherwise nil for sample data.
    func freshUser() async throws -> TestServer? { usesServer ? try await TestServer() : nil }

    /// A fresh user, for tests that need more than the sample data offers.
    func requiredUser() async throws -> TestServer {
        try XCTSkipUnless(usesServer, "Needs SERVER=local.")
        return try await TestServer()
    }

    /// Answers iOS's question, which only comes up once per install.
    private func allowLocation() {
        let button = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
        if button.waitForExistence(timeout: 3) { button.tap() }
    }

    /// Fills a field and puts the keyboard away.
    func type(_ text: String, into identifier: String) {
        let field = element(identifier)
        waitFor(field)
        field.tap()
        field.typeText(text)
        element("keyboard-done").tap()
    }

    /// Picks rows in the alert that a button opens and keeps a picture under a name.
    func pick(_ rows: [String], from button: String, screenshot: String) {
        app.buttons[button].firstMatch.tap()
        for row in rows {
            let choice = element("alert").buttons[row]
            waitFor(choice)
            choice.tap()
        }
        attachScreenshot(screenshot)
        closeAlert("Select")
    }

    /// Presses a button of the alert and waits until the alert is gone.
    func closeAlert(_ button: String) {
        let target = element("alert").buttons[button]
        waitFor(target)
        target.tap()
        XCTAssertTrue(element("alert").waitForNonExistence(timeout: 5))
    }

    /// Chooses the first photo of the simulator's library.
    func choosePhoto() {
        let source = app.buttons["From Photos"].firstMatch
        waitFor(source)
        source.tap()
        let photo = app.images.matching(NSPredicate(format: "identifier BEGINSWITH 'PXGGridLayout'")).firstMatch
        waitFor(photo, timeout: 30)
        photo.tap()
        XCTAssertTrue(photo.waitForNonExistence(timeout: 30))
    }

    /// Waits until the app is back on Home. The unit tests cover the toast, which is gone before a busy Mac looks again.
    func waitForHome() {
        waitFor(element("tab-Settings"), timeout: 30)
        XCTAssertTrue(element("back").waitForNonExistence(timeout: 10))
    }

    /// Waits until something has a value, for changes that arrive from the server.
    /// The limit is generous because a busy Mac needs long to hand over a photo.
    func waitForValue(_ value: String, of identifier: String, timeout: TimeInterval = 60) {
        let matches = NSPredicate(format: "value == %@", value)
        let done = XCTNSPredicateExpectation(predicate: matches, object: element(identifier))
        XCTAssertEqual(XCTWaiter().wait(for: [done], timeout: timeout), .completed,
                       "\(identifier) is \(String(describing: element(identifier).value)), not \(value)")
    }
}
