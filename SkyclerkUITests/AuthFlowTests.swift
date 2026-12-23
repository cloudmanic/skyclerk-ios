//
// AuthFlowTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Signing in, registering and signing out.
final class AuthFlowTests: SkyclerkUITestCase {
    /// A wrong password shows the server's message and keeps what was typed; the right one opens Home.
    func testLoginFailureThenSuccess() async throws {
        let user = usesServer ? try await ThrowawayUser.create() : nil
        try launch(signedIn: false)
        waitFor(element("intro-login"))
        settleAndShoot("01-intro")
        element("intro-login").tap()
        waitFor(element("login-submit"))
        settleAndShoot("02-login-empty")
        let email = user?.email ?? "demo@example.com"
        app.textFields["Email Address *"].tap()
        app.textFields["Email Address *"].typeText(email)
        typePassword("wrong-password", into: app.secureTextFields["Password *"])
        element("login-submit").tap()
        answerAlert("Oops! Login Error", "Sorry, we could not find your account.", screenshot: "04-login-error")
        XCTAssertEqual(app.textFields["Email Address *"].value as? String, email)
        settleAndShoot("03-login-filled")
        typePassword(XCUIKeyboardKey.delete.rawValue + ThrowawayUser.password, into: app.secureTextFields["Password *"])
        element("login-submit").tap()
        waitFor(element("tab-Ledger"), timeout: 20)
    }

    /// Login leads to registration, and its footer goes straight back to the intro.
    func testLoginToRegisterAndBack() throws {
        try launch(signedIn: false)
        waitFor(element("intro-login"))
        element("intro-login").tap()
        waitFor(element("login-register"))
        element("login-register").tap()
        waitFor(element("register-submit"))
        element("back").tap()
        waitFor(element("intro-register"))
    }

    /// Each client-side check has its alert, in the hybrid's order; a complete form opens Home.
    func testRegister() throws {
        try launch(signedIn: false, extra: usesServer ? [:] : ["SKYCLERK_TURNSTILE_TOKEN": "demo"])
        waitFor(element("intro-register"))
        element("intro-register").tap()
        waitFor(element("register-submit"))
        settleAndShoot("05-register-empty")
        let title = "Oops! Register Error"
        element("register-submit").tap()
        answerAlert(title, "Please provide a name.", screenshot: "06-register-error-name")
        fill(app.textFields["Name *"], "Jane Doe")
        submitRegistration()
        answerAlert(title, "Please provide an email.")
        fill(app.textFields["Email Address *"], "tester@example.com")
        fillPassword(app.secureTextFields["Password *"], ThrowawayUser.password)
        submitRegistration()
        answerAlert(title, "Your passwords do not match.", screenshot: "07-register-error-password-mismatch")
        fillPassword(app.secureTextFields["Confirm Password *"], ThrowawayUser.password)
        submitRegistration()
        if usesServer {
            // The address is taken, which only a real server knows.
            waitFor(app.staticTexts[title])
            app.buttons["OK"].tap()
            settleAndShoot("08-register-filled")
            replaceText(in: app.textFields["Email Address *"], with: ThrowawayUser.newEmail())
            submitRegistration()
        }
        openSettings()
        guard usesServer else { return }
        element("User Profile").tap()
        waitFor(app.textFields["First Name"])
        XCTAssertEqual(app.textFields["First Name"].value as? String, "Jane")
        XCTAssertEqual(app.textFields["Last Name"].value as? String, "Doe")
    }

    /// A security check the server refuses is explained.
    func testSecurityCheckError() throws {
        try XCTSkipUnless(usesServer, "Needs SERVER=local.")
        try launch(signedIn: false, extra: ["SKYCLERK_TURNSTILE_TOKEN": "refused"])
        waitFor(element("intro-register"))
        element("intro-register").tap()
        fill(app.textFields["Name *"], "Jane Doe")
        fill(app.textFields["Email Address *"], ThrowawayUser.newEmail())
        fillPassword(app.secureTextFields["Password *"], ThrowawayUser.password)
        fillPassword(app.secureTextFields["Confirm Password *"], ThrowawayUser.password)
        submitRegistration()
        answerAlert("Oops! Register Error", nil, screenshot: "09-register-error-security-check")
    }

    /// Once the server stops accepting the token, the next ping leads to the login screen without a message.
    func testRejectedToken() async throws {
        guard let user = try await launchAsNewUser() else { throw XCTSkip("Needs SERVER=local.") }
        waitFor(element("tab-Ledger"), timeout: 20)
        try await user.deleteAccount()
        waitFor(element("login-submit"), timeout: 25)
        settleAndShoot("141-login-after-401")
    }

    /// Logging out needs no confirmation.
    func testLogout() async throws {
        try await launchAsNewUser()
        openSettings()
        scrollTo("logout").tap()
        waitFor(element("intro-login"))
        settleAndShoot("140-intro-after-logout")
    }

    /// Types into a field, scrolling it out from under the keyboard if needed.
    private func fill(_ field: XCUIElement, _ text: String) {
        revealAboveFooter(field)
        field.tap()
        field.typeText(text)
    }

    /// Types into a password field, scrolling it out from under the keyboard if needed.
    private func fillPassword(_ field: XCUIElement, _ text: String) {
        revealAboveFooter(field)
        typePassword(text, into: field)
    }

    /// Presses Create Account, which the keyboard may cover.
    private func submitRegistration() {
        revealAboveFooter(element("register-submit"))
        element("register-submit").tap()
    }

    /// Scrolls up until something is clear of the footer, which rides on top of the keyboard and would take the tap.
    private func revealAboveFooter(_ target: XCUIElement) {
        waitFor(target)
        for _ in 0..<6 where target.frame.maxY > element("back").frame.minY - 8 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.3)))
        }
    }
}
