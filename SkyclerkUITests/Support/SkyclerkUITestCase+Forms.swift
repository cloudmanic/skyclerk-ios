//
// SkyclerkUITestCase+Forms.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Steps shared by the tests that fill in forms and answer alerts.
extension SkyclerkUITestCase {
    /// Opens Home as a user of this test's own, or on sample data without a server.
    @discardableResult
    func launchAsNewUser(first: String = "Jane", last: String = "Doe") async throws -> ThrowawayUser? {
        guard usesServer else {
            try launch(signedIn: true)
            return nil
        }
        let user = try await ThrowawayUser.create(first: first, last: last)
        try launch(signedIn: false, extra: user.credentials)
        return user
    }

    /// Opens the Settings tab.
    func openSettings() {
        waitFor(element("tab-Settings"), timeout: 20)
        element("tab-Settings").tap()
        waitFor(element("User Profile"))
    }

    /// Types into a field, first removing what is there.
    func replaceText(in field: XCUIElement, with text: String) {
        waitFor(field)
        field.tap()
        let old = field.value as? String ?? ""
        if !old.isEmpty, old != field.placeholderValue, old != field.label {
            // The tap can land anywhere in the text, so go to its end first.
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count))
        }
        if !text.isEmpty { field.typeText(text) }
    }

    /// Checks an alert's title and text and presses a button.
    func answerAlert(_ title: String, _ message: String?, screenshot: String? = nil, button: String = "OK",
                     file: StaticString = #filePath, line: UInt = #line) {
        waitFor(app.staticTexts[title], file: file, line: line)
        if let message { waitFor(app.staticTexts[message], file: file, line: line) }
        if let screenshot { settleAndShoot(screenshot) }
        app.buttons[button].tap()
        XCTAssertTrue(app.staticTexts[title].waitForNonExistence(timeout: 5), "\(title) did not close", file: file, line: line)
    }

    /// Takes a picture once animations are over.
    func settleAndShoot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.6)
        attachScreenshot(name)
    }
}
