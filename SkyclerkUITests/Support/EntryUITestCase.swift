//
// EntryUITestCase.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Base for the tests of the entry, label and receipt screens.
class EntryUITestCase: SkyclerkUITestCase {
    /// Opens a screen directly, on sample data or as the given user of the test server. Sample data can hold back one answer.
    func open(_ screen: String, as server: TestServer?, holding request: String? = nil) {
        launch(screen, with: server.map { ["SKYCLERK_EMAIL": $0.email, "SKYCLERK_PASSWORD": $0.password] }, holding: request)
    }

    /// Opens a screen as the shared user of the test server, for tests that only look.
    func openAsSampleUser(_ screen: String) throws {
        try XCTSkipUnless(usesServer, "Needs SERVER=local.")
        let account = ProcessInfo.processInfo.environment.filter { ["SKYCLERK_EMAIL", "SKYCLERK_PASSWORD"].contains($0.key) && !$0.value.isEmpty }
        try XCTSkipUnless(account.count == 2, "Set SKYCLERK_EMAIL and SKYCLERK_PASSWORD to sign in on a server.")
        launch(screen, with: account)
    }

    /// Starts the app on a screen, signed in with an account, or on sample data without one.
    private func launch(_ screen: String, with account: [String: String]?, holding request: String? = nil) {
        let environment = ProcessInfo.processInfo.environment
        var values = account ?? ["SKYCLERK_DEMO": "1"]
        values["SKYCLERK_RESET"] = "1"
        values["SKYCLERK_SCREEN"] = screen
        values["SKYCLERK_DEMO_HOLD"] = request
        if account != nil {
            for name in ["SKYCLERK_SERVER_URL", "SKYCLERK_CLIENT_ID", "SKYCLERK_TURNSTILE_TOKEN"] { values[name] = environment[name] }
        }
        app.launchEnvironment = values
        app.launch()
        waitFor(element("back"), timeout: 30)
        if account != nil { allowLocation() }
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

    /// Picks rows in the alert that a button opens.
    func pick(_ rows: [String], from button: String) {
        app.buttons[button].firstMatch.tap()
        for row in rows {
            let choice = element("alert").buttons[row]
            waitFor(choice)
            choice.tap()
        }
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
