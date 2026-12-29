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

    /// Opens the More place, from the bottom bar or the sidebar.
    func openMore() {
        waitFor(element("tab-more"), timeout: 20)
        element("tab-more").tap()
        waitFor(element("logout"))
    }

    /// Types into a field, first removing what is there. iOS decides where a tap puts the cursor, often at the end of
    /// a word, so this deletes until the field really is empty.
    func replaceText(in field: XCUIElement, with text: String, file: StaticString = #filePath, line: UInt = #line) {
        waitFor(field, file: file, line: line)
        field.tap()
        for _ in 0..<5 where !typedText(in: field).isEmpty {
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typedText(in: field).count))
        }
        XCTAssertEqual(typedText(in: field), "", "The field did not empty", file: file, line: line)
        if !text.isEmpty { field.typeText(text) }
    }

    /// What was typed into a field. An empty field reports nothing, its placeholder or its label as its value.
    func typedText(in field: XCUIElement) -> String {
        let value = field.value as? String ?? ""
        return value == field.placeholderValue || value == field.label ? "" : value
    }

    /// Types into a password field. iOS may offer a strong password in place of the keyboard, and then drops what is typed.
    func typePassword(_ text: String, into field: XCUIElement) {
        field.tap()
        if app.buttons["GenerateStrongPasswordButton"].waitForExistence(timeout: 2) {
            app.buttons["xmark"].tap()
            XCTAssertTrue(app.buttons["GenerateStrongPasswordButton"].waitForNonExistence(timeout: 5))
        }
        field.typeText(text)
    }

    /// Types into a field, scrolling it out from under the keyboard if needed.
    func fill(_ field: XCUIElement, _ text: String) {
        revealAboveFooter(field)
        field.tap()
        field.typeText(text)
    }

    /// Types into a password field, scrolling it out from under the keyboard if needed.
    func fillPassword(_ field: XCUIElement, _ text: String) {
        revealAboveFooter(field)
        typePassword(text, into: field)
    }

    /// Scrolls up until something is clear of the bottom keys, which ride on top of the keyboard and would take the tap.
    func revealAboveFooter(_ target: XCUIElement) {
        waitFor(target)
        for _ in 0..<6 where target.frame.maxY > element("back").frame.minY - 8 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.3)))
        }
    }

    /// Turns down iOS's offer to save the password, which comes a moment after signing in by hand and catches every tap.
    func declinePasswordSaving() {
        let owners = [app, XCUIApplication(bundleIdentifier: "com.apple.springboard")]
        var hasAsked = false
        for _ in 0..<12 {
            RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            // A tap while it is still sliding in is lost, so this taps until it is gone.
            if let button = owners.map({ $0.buttons["Not Now"].firstMatch }).first(where: { $0.exists }) {
                hasAsked = true
                button.tap()
            } else if hasAsked {
                return
            }
        }
        XCTAssertFalse(hasAsked, "iOS still offers to save the password")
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

    /// Taps something until what it should open is there. A sheet slides when the simulator puts its keyboard
    /// away, and a tap aimed at where a button was then misses it.
    func tap(_ target: XCUIElement, toOpen result: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        waitFor(target, file: file, line: line)
        for _ in 0..<3 where !result.exists {
            target.tap()
            if result.waitForExistence(timeout: 3) { break }
        }
        waitFor(result, file: file, line: line)
    }

    /// Takes a picture once animations are over.
    func settleAndShoot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.6)
        attachScreenshot(name)
    }
}
