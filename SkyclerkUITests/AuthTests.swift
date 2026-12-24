//
// AuthTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Creating an account and asking for a new password.
final class AuthTests: SkyclerkUITestCase {
    /// The form says what is wrong, field by field, and then creates the account.
    func testRegister() throws {
        try launch(signedIn: false, extra: usesServer ? [:] : ["SKYCLERK_TURNSTILE_TOKEN": "sample"])
        waitFor(element("intro-register"))
        element("intro-register").tap()
        waitFor(element("register-submit"))
        settleAndShoot("register")
        element("register-submit").tap()
        answerAlert("Oops! Register Error", "Please provide your first name.")
        fill(app.textFields["First name"], "Jane")
        fill(app.textFields["Last name"], "Doe")
        fill(app.textFields["Email address"], ThrowawayUser.newEmail())
        fillPassword(app.secureTextFields["Password"], ThrowawayUser.password)
        fillPassword(app.secureTextFields["Confirm password"], "something-else")
        element("register-submit").tap()
        answerAlert("Oops! Register Error", "Your passwords did not match each other.", screenshot: "register-mismatch")
        replaceSecret(in: app.secureTextFields["Confirm password"], with: ThrowawayUser.password)
        fill(app.textFields["Company name"], "Juniper Studio")
        element("register-submit").tap()
        declinePasswordSaving()
        waitFor(element("tab-dashboard"), timeout: 20)
        settleAndShoot("registered")

        element("tab-snapClerk").tap()
        if usesServer { waitFor(element("snapclerk-welcome")) }
        settleAndShoot("snapclerk-first-run")
    }

    /// Register and Login lead to each other without piling up.
    func testLinksBetweenScreens() throws {
        try launch(signedIn: false, extra: ["SKYCLERK_TURNSTILE_TOKEN": "sample", "SKYCLERK_SHOW_LINKS": "1"])
        waitFor(element("intro-register"))
        element("intro-register").tap()
        waitFor(element("terms"))
        scrollTo("terms").tap()
        answerAlert("Link", "https://skyclerk.com/terms-of-service")
        element("register-login").tap()
        waitFor(element("login-submit"))
        element("back").tap()
        waitFor(element("intro-login"))
    }

    /// The email is asked for, and then the screen says where to look.
    func testForgotPassword() async throws {
        let address = usesServer ? try await ThrowawayUser.create().email : "jane@example.com"
        try launch(signedIn: false)
        waitFor(element("intro-login"))
        element("intro-login").tap()
        waitFor(element("login-forgot"))
        element("login-forgot").tap()
        waitFor(element("forgot-submit"))
        element("forgot-submit").tap()
        answerAlert("Oops!", "Please provide an email.")
        fill(app.textFields["Email address"], usesServer ? ThrowawayUser.newEmail() : "wrong@example.com")
        element("forgot-submit").tap()
        answerAlert("Oops!", "Sorry, we could not find your account.")
        replaceText(in: app.textFields["Email address"], with: address)
        element("forgot-submit").tap()
        waitFor(element("forgot-sent"))
        settleAndShoot("forgot-sent")
        element("forgot-done").tap()
        waitFor(element("login-submit"))
    }

    /// The forms stand beside the shop front on a wide window.
    func testWide() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("Needs an iPad, which is wide in landscape.") }
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        for (screen, key) in [("register", "register-submit"), ("forgot-password", "forgot-submit")] {
            try launch(signedIn: false, extra: ["SKYCLERK_TURNSTILE_TOKEN": "sample", "SKYCLERK_SCREEN": screen])
            waitFor(element(key))
            settleAndShoot("wide-\(screen)")
        }
    }

    /// Types a password over another one. A secure field empties itself when it is edited again, so one delete is enough.
    private func replaceSecret(in field: XCUIElement, with text: String) {
        revealAboveFooter(field)
        field.tap()
        field.typeText(XCUIKeyboardKey.delete.rawValue + text)
    }
}
