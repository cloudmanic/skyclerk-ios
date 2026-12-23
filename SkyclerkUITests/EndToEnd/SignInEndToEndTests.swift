//
// SignInEndToEndTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Getting in and out: what the first screens say, and that a session starts, lasts and ends as a whole.
final class SignInEndToEndTests: EndToEndTestCase {
    /// The first screens carry the hybrid's texts, and the login fields the right keyboards.
    func testFirstScreens() throws {
        try launch(signedIn: false)
        waitFor(element("intro-login"))
        XCTAssertTrue(app.images["Skyclerk"].exists)
        XCTAssertEqual(element("intro-login").label, "Add Your Skyclerk Account")
        XCTAssertTrue(app.staticTexts["Don’t have an account?"].exists)
        XCTAssertEqual(element("intro-register").label, "Register for SkyClerk now!")

        element("intro-login").tap()
        waitFor(app.staticTexts["Add Your Account"])
        XCTAssertTrue(app.secureTextFields["Password *"].exists, "The password must be masked")
        XCTAssertEqual(element("login-register").label, "Register for a Skyclerk account now!")
        element("login-register").tap()
        waitFor(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Create your FREE' AND label ENDSWITH 'SkyClerk Account'")).firstMatch)
        element("back").tap()

        waitFor(element("intro-login"))
        element("intro-login").tap()
        waitFor(app.textFields["Email Address *"])
        app.textFields["Email Address *"].tap()
        waitFor(app.keyboards.keys["@"])
    }

    /// A refused login leaves both fields as they were.
    func testFieldsSurviveAWrongPassword() async throws {
        let user = try await requiredUser()
        try launch(signedIn: false)
        waitFor(element("intro-login"))
        element("intro-login").tap()
        let email = app.textFields["Email Address *"], password = app.secureTextFields["Password *"]
        waitFor(email)
        email.tap()
        email.typeText(user.email)
        typePassword("not-the-password", into: password)
        element("login-submit").tap()
        answerAlert("Oops! Login Error", "Sorry, we could not find your account.")
        XCTAssertEqual(email.value as? String, user.email)
        XCTAssertEqual((password.value as? String)?.count, "not-the-password".count)
    }

    /// A name of one word gets "Unknown" as its last name, and the new user lands on the Ledger tab.
    func testRegisterWithOneName() throws {
        try XCTSkipUnless(usesServer, "Needs SERVER=local.")
        try launch(signedIn: false)
        waitFor(element("intro-register"))
        element("intro-register").tap()
        let email = ThrowawayUser.newEmail()
        fill(app.textFields["Name *"], "Cher")
        fill(app.textFields["Email Address *"], email)
        fillPassword(app.secureTextFields["Password *"], ThrowawayUser.password)
        fillPassword(app.secureTextFields["Confirm Password *"], ThrowawayUser.password)
        revealAboveFooter(element("register-submit"))
        element("register-submit").tap()
        waitFor(element("tab-Ledger"), timeout: 20)
        declinePasswordSaving()
        XCTAssertTrue(element("tab-Ledger").isSelected)
        openSettings()
        element("User Profile").tap()
        waitFor(app.textFields["First Name"])
        XCTAssertEqual(app.textFields["First Name"].value as? String, "Cher")
        XCTAssertEqual(app.textFields["Last Name"].value as? String, "Unknown")
        XCTAssertEqual(app.textFields["Email"].value as? String, email)
    }

    /// A session outlives the app, a logout does too, and the next user sees nothing of the last one.
    func testSessionFromLoginToTheNextUser() async throws {
        let first = try await requiredUser(), second = try await requiredUser()
        _ = try await first.addEntry(contact: first.addContact(name: "Only For First"), amount: 75)
        _ = try await second.addEntry(contact: second.addContact(name: "Only For Second"), amount: -30)
        try launch(signedIn: false)
        logInByHand(first.email, first.password)
        waitFor(row(containing: "Only For First"))

        relaunch()
        waitFor(row(containing: "Only For First"), timeout: 20)
        XCTAssertFalse(element("intro-login").exists)

        openSettings()
        scrollTo("logout").tap()
        waitFor(element("intro-login"))
        relaunch()
        waitFor(element("intro-login"), timeout: 20)
        XCTAssertFalse(element("tab-Ledger").exists)

        logInByHand(second.email, second.password)
        waitFor(row(containing: "Only For Second"))
        XCTAssertEqual(rowIdentifiers.count, 1)
        XCTAssertEqual(profitTotal, "-$30")
        openSettings()
        element("User Profile").tap()
        waitFor(app.textFields["Email"])
        XCTAssertEqual(app.textFields["Email"].value as? String, second.email)
    }

    /// Turning the phone changes nothing.
    func testStaysPortrait() throws {
        try openSample()
        defer { XCUIDevice.shared.orientation = .portrait }
        for turn in [UIDeviceOrientation.landscapeLeft, .landscapeRight] {
            XCUIDevice.shared.orientation = turn
            RunLoop.current.run(until: Date().addingTimeInterval(1.5))
            XCTAssertLessThan(app.frame.width, app.frame.height)
            XCTAssertLessThan(element("tab-Ledger").frame.minX, element("tab-Settings").frame.minX)
            XCTAssertLessThan(element("tab-Ledger").frame.minY, element("footer-logo").frame.minY)
        }
        attachScreenshot("e2e-turned-phone")
    }
}
