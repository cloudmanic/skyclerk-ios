//
// SettingsFlowTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Every dialog of the Settings tab.
final class SettingsFlowTests: SkyclerkUITestCase {
    /// All rows are there, and the page scrolls to its end.
    func testRows() async throws {
        try await launchAsNewUser()
        openSettings()
        waitFor(element("Setup Your Subscription"))
        settleAndShoot("110-settings-top")
        for row in ["Account Name", "Change Password", "Help Center", "Contact Support", "Close My Account",
                    "Privacy Policy", "Terms of Service", "Version"] {
            XCTAssertTrue(element(row).exists, row)
        }
        app.swipeUp()
        app.swipeUp()
        settleAndShoot("111-settings-scrolled")
    }

    /// Empty fields are refused, the server's refusal is shown, and a change is saved and shown next time.
    func testUserProfile() async throws {
        let user = try await launchAsNewUser()
        openSettings()
        for (placeholder, name) in [("First Name", "First name"), ("Last Name", "Last name"), ("Email", "Email")] {
            openDialog("User Profile", field: app.textFields[placeholder])
            if placeholder == "First Name" { settleAndShoot("112-settings-user-profile") }
            replaceText(in: app.textFields[placeholder], with: "")
            app.buttons["Update"].tap()
            answerAlert("Oops!", "\(name) field is required.",
                        screenshot: placeholder == "First Name" ? "113-settings-profile-error-first-name" : nil)
        }
        if usesServer {
            openDialog("User Profile", field: app.textFields["Email"])
            replaceText(in: app.textFields["Email"], with: "tester@example.com")
            app.buttons["Update"].tap()
            answerAlert("Oops!", "Email already in use.", screenshot: "114-settings-profile-error-server")
        }
        openDialog("User Profile", field: app.textFields["First Name"])
        replaceText(in: app.textFields["First Name"], with: "Janet")
        app.buttons["Update"].tap()
        answerAlert("Success!", "Your profile has been updated.", screenshot: "115-settings-profile-success")
        openDialog("User Profile", field: app.textFields["First Name"])
        XCTAssertEqual(app.textFields["First Name"].value as? String, "Janet")
        app.buttons["Cancel"].tap()
        if let user { let me = try await user.me(); XCTAssertEqual(me["first_name"] as? String, "Janet") }
    }

    /// A tap on the box around the text starts editing too, in a dialog and in a form.
    func testFieldsReactAtTheirEdges() throws {
        try launch(signedIn: false)
        waitFor(element("intro-login"))
        element("intro-login").tap()
        let formField = app.textFields["Email Address *"]
        waitFor(formField)
        formField.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.06)).tap()
        waitFor(app.keyboards.firstMatch)

        try launch(signedIn: false, extra: ["SKYCLERK_DEMO": "1", "SKYCLERK_SIGNED_OUT": "0"])
        openSettings()
        let dialogField = app.textFields["Account Name"]
        openDialog("Account Name", field: dialogField)
        dialogField.coordinate(withNormalizedOffset: CGVector(dx: 0.985, dy: 0.5)).tap()
        waitFor(app.keyboards.firstMatch)
    }

    /// An empty name is refused and a new one is saved.
    func testAccountName() async throws {
        let user = try await launchAsNewUser()
        openSettings()
        let field = app.textFields["Account Name"]
        openDialog("Account Name", field: field)
        settleAndShoot("116-settings-account-name")
        replaceText(in: field, with: "")
        app.buttons["Update"].tap()
        answerAlert("Oops!", "Please fill out all fields.", screenshot: "117-settings-account-name-error")
        openDialog("Account Name", field: field)
        replaceText(in: field, with: "Renamed Books")
        app.buttons["Update"].tap()
        answerAlert("Success!", "Your account name has been updated.", screenshot: "118-settings-account-name-success")
        guard let user else { return }
        openDialog("Account Name", field: field)
        XCTAssertEqual(field.value as? String, "Renamed Books")
        app.buttons["Cancel"].tap()
        // The server notes the last activity by saving the whole account in the background, which now and then puts the
        // old name back. Renaming again tells that apart from an app that never sends the name.
        for attempt in 1...3 {
            try await Task.sleep(for: .milliseconds(500))
            let account = try await user.get("account")
            if account["name"] as? String == "Renamed Books" { return }
            XCTAssertLessThan(attempt, 3, "The server never kept the new name")
            openDialog("Account Name", field: field)
            replaceText(in: field, with: "Renamed Books")
            app.buttons["Update"].tap()
            answerAlert("Success!", "Your account name has been updated.")
        }
    }

    /// Blank and different passwords are refused, a wrong current one is refused by the server, and a good one works.
    func testChangePassword() async throws {
        let user = try await launchAsNewUser()
        openSettings()
        openDialog("Change Password", field: app.secureTextFields["Current Password"])
        settleAndShoot("119-settings-change-password")
        app.buttons["Update"].tap()
        answerAlert("Oops!", "Please fill out all fields.", screenshot: "120-settings-password-error-empty")
        enterPasswords(ThrowawayUser.password, "new-pass-123", "different-1")
        answerAlert("Oops!", "Passwords did not match.", screenshot: "122-settings-password-error-mismatch")
        if usesServer {
            enterPasswords("not-my-password", "new-pass-123", "new-pass-123")
            answerAlert("Oops!", "Your current password is not correct.", screenshot: "123-settings-password-error-current")
        }
        enterPasswords(ThrowawayUser.password, "new-pass-123", "new-pass-123", screenshot: "121-settings-change-password-filled")
        answerAlert("Success!", "Your password was successfully updated.", screenshot: "124-settings-password-success")
        if let user {
            try launch(signedIn: false, extra: ["SKYCLERK_EMAIL": user.email, "SKYCLERK_PASSWORD": "new-pass-123"])
            waitFor(element("tab-Settings"), timeout: 20)
        }
    }

    /// Backing out keeps the account; confirming deletes it, says so and signs out.
    func testCloseAccount() async throws {
        let user = try await launchAsNewUser()
        openSettings()
        let warning = "Are you sure you want to close down your account? ALL YOUR DATA WILL BE LOST FOREVER."
        element("Close My Account").tap()
        answerAlert("Close Down Account", warning, screenshot: "125-settings-close-account-confirm", button: "No, just joking.")
        XCTAssertTrue(element("User Profile").exists)
        element("Close My Account").tap()
        answerAlert("Close Down Account", warning, button: "Yes, I am sure.")
        answerAlert("Success!", "Your account was successfully deleted.", screenshot: "142-account-closed")
        waitFor(element("intro-login"))
        if let user {
            try launch(signedIn: false, extra: user.credentials)
            XCTAssertFalse(element("tab-Settings").waitForExistence(timeout: 4), "The account still opens")
        }
    }

    /// Opens a row's dialog.
    private func openDialog(_ row: String, field: XCUIElement) {
        element(row).tap()
        waitFor(field)
    }

    /// Fills in the password dialog and submits it.
    private func enterPasswords(_ current: String, _ new: String, _ confirm: String, screenshot: String? = nil) {
        openDialog("Change Password", field: app.secureTextFields["Current Password"])
        for (placeholder, text) in [("Current Password", current), ("Password", new), ("Password Confirm", confirm)] {
            typePassword(text, into: app.secureTextFields[placeholder])
        }
        if let screenshot {
            // Return closes the keyboard, which would push the dialog up in the picture.
            app.secureTextFields["Password Confirm"].typeText("\n")
            settleAndShoot(screenshot)
        }
        app.buttons["Update"].tap()
    }
}
