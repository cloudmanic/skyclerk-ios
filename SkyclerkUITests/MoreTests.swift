//
// MoreTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Walks through the More place. On sample data it checks and pictures every screen; on the local server each test
/// changes data of a user it registered itself.
final class MoreTests: SkyclerkUITestCase {
    /// Every row of More opens its screen, and Back returns.
    func testEveryRowOpensItsScreen() throws {
        try launch(signedIn: true)
        openMore()
        for (row, title) in [("Profile", "Profile"), ("Password", "Password"), ("Account settings", "Account settings"), ("Users", "Users"),
                             ("Billing", "Billing"), ("Contacts", "Contacts"), ("Categories & labels", "Categories & labels"), ("Help & support", "Help & support")] {
            scrollTo(row).tap()
            waitFor(element("back"))
            waitFor(app.staticTexts.matching(NSPredicate(format: "identifier == 'screen-title' AND label == %@", title)).firstMatch)
            element("back").tap()
            waitFor(element("tab-more"))
        }
    }

    /// A tap on another account opens it and says so.
    func testSwitchAccount() throws {
        guard !usesServer else { throw XCTSkip("The sample user has two accounts.") }
        try launch(signedIn: true)
        openMore()
        element("account-2").tap()
        waitForToast("Side Project is open.")
    }

    /// The business name at the top left of every place opens the switcher, and a pick there opens the other books.
    func testSwitchAccountFromTheName() throws {
        guard !usesServer else { throw XCTSkip("The sample user has two accounts.") }
        try launch(signedIn: true)
        for place in ["tab-ledger", "tab-snapClerk", "tab-more", "tab-dashboard"] {
            element(place).tap()
            tap(element("account-switcher"), toOpen: element("picker"))
            XCTAssertTrue(app.staticTexts["Your accounts"].exists)
            settleAndShoot("switcher-\(place)")
            element("picker-cancel").tap()
            XCTAssertTrue(element("picker").waitForNonExistence(timeout: 5))
        }
        XCTAssertEqual(element("account-switcher").label, "Account: Juniper Studio")
        element("account-switcher").tap()
        waitFor(element("picker"))
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Side Project'")).firstMatch.tap()
        waitFor(app.buttons.matching(NSPredicate(format: "label == 'Account: Side Project'")).firstMatch)
        settleAndShoot("switcher-switched")
    }

    /// Another account has other entries, so a switch ends the ticking of rows.
    func testSwitchAccountEndsSelecting() throws {
        guard !usesServer else { throw XCTSkip("The sample user has two accounts.") }
        try launch(signedIn: true, extra: ["SKYCLERK_SCREEN": "ledger"])
        tap(element("ledger-select"), toOpen: element("ledger-select-cancel"))
        element("account-switcher").tap()
        waitFor(element("picker"))
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Side Project'")).firstMatch.tap()
        waitFor(app.buttons.matching(NSPredicate(format: "label == 'Account: Side Project'")).firstMatch)
        XCTAssertTrue(element("ledger-select-cancel").waitForNonExistence(timeout: 5))
        settleAndShoot("switcher-ledger")
    }

    /// A star moves an account to a list of its own above the others and back, and never opens it.
    func testStarAccounts() throws {
        guard !usesServer else { throw XCTSkip("The sample user has two accounts.") }
        try launch(signedIn: true)
        openMore()
        waitFor(app.staticTexts["Your accounts"])
        XCTAssertFalse(app.staticTexts["Starred accounts"].exists)
        XCTAssertEqual(element("star-2").label, "Star Side Project")
        XCTAssertFalse(element("star-2").isSelected)
        settleAndShoot("stars-none")

        element("star-2").tap()
        waitFor(app.staticTexts["Starred accounts"])
        waitFor(app.staticTexts["Other accounts"])
        XCTAssertFalse(app.staticTexts["Your accounts"].exists)
        XCTAssertEqual(element("star-2").label, "Remove the star from Side Project")
        XCTAssertTrue(element("star-2").isSelected)
        XCTAssertLessThan(element("account-2").frame.maxY, element("account-1").frame.minY)
        XCTAssertGreaterThan(element("Add account").frame.minY, element("account-1").frame.minY)
        XCTAssertTrue(element("account-1").label.contains("Open now"), "A star must not open the account")
        settleAndShoot("stars-one")

        element("star-1").tap()
        XCTAssertTrue(app.staticTexts["Other accounts"].waitForNonExistence(timeout: 5))
        XCTAssertLessThan(element("account-1").frame.maxY, element("account-2").frame.minY)
        XCTAssertGreaterThan(element("Add account").frame.minY, element("account-2").frame.minY)
        settleAndShoot("stars-all")

        element("star-1").tap()
        waitFor(app.staticTexts["Other accounts"])
        element("star-2").tap()
        waitFor(app.staticTexts["Your accounts"])
        element("account-2").tap()
        waitForToast("Side Project is open.")
    }

    /// With one account there is no list of accounts, so there is nothing to star.
    func testNoStarWithOneAccount() throws {
        guard !usesServer else { throw XCTSkip("The number of accounts comes from the sample data.") }
        try launch(signedIn: true, extra: ["SKYCLERK_DEMO_ACCOUNTS": "1"])
        openMore()
        XCTAssertFalse(element("star-1").exists)
        XCTAssertFalse(app.staticTexts["Your accounts"].exists)
        XCTAssertFalse(element("account-switcher").exists)
        waitFor(element("account-name"))
    }

    /// The switcher in the sidebar and the icon's question list the starred accounts first.
    func testStarredAccountLeadsTheSwitcher() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad, !usesServer else { throw XCTSkip("Needs an iPad and sample data.") }
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        for look in ["light", "dark"] {
            try launch(signedIn: true, extra: ["SKYCLERK_DEMO_STARS": "2", "SKYCLERK_LOOK": look])
            openMore()
            settleAndShoot("stars-wide-\(look)")
            element("account-switcher").tap()
            waitFor(element("picker"))
            let starred = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Side Project' AND label CONTAINS 'Starred'")).firstMatch
            waitFor(starred)
            settleAndShoot("stars-switcher-\(look)")
        }
    }

    /// The name is required, and what was saved is shown on More and known to the server.
    func testProfile() async throws {
        let user = try await launchAsNewUser()
        openMore()
        element("Profile").tap()
        replaceText(in: app.textFields["First name"], with: "")
        element("Save profile").tap()
        waitFor(app.staticTexts["First name field is required."])
        settleAndShoot("profile-problem")
        fill(app.textFields["First name"], "Marigold")
        element("Save profile").tap()
        waitForToast("Your profile has been updated.")
        XCTAssertTrue(element("person").label.contains("Marigold"))
        if let user {
            let saved = try await user.me()
            XCTAssertEqual(saved["first_name"] as? String, "Marigold")
        }
    }

    /// A wrong current password is refused by the server, the right one changes it.
    func testPassword() async throws {
        let user = try await launchAsNewUser()
        openMore()
        element("Password").tap()
        element("Change password").tap()
        waitFor(app.staticTexts["Please fill out all fields."].firstMatch)
        fillPassword(app.secureTextFields["Current password"], "wrong-password")
        fillPassword(app.secureTextFields["New password"], "another-pass-1")
        fillPassword(app.secureTextFields["New password again"], "another-pass-1")
        element("Change password").tap()
        answerAlert("Oops!", nil, screenshot: "password-refused")
        fillPassword(app.secureTextFields["Current password"], String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20) + ThrowawayUser.password)
        element("Change password").tap()
        waitForToast("Your password was successfully updated.")
        _ = user
    }

    /// The name and the currency are saved, and another account can be added and opened.
    func testAccountSettings() async throws {
        let user = try await launchAsNewUser()
        openMore()
        scrollTo("Account settings").tap()
        replaceText(in: app.textFields["Business name"], with: "Fernhill Pottery")
        element("Currency").tap()
        waitFor(element("picker"))
        settleAndShoot("currency-picker")
        app.textFields["Search"].tap()
        app.textFields["Search"].typeText("Euro")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Euro'")).firstMatch.tap()
        XCTAssertTrue(element("picker").waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("currency-sample").label.contains("€"))
        element("Save changes").tap()
        waitForToast("Your account has been updated.")
        if let user {
            let saved = try await user.get("account")
            XCTAssertEqual(saved["name"] as? String, "Fernhill Pottery")
            XCTAssertEqual(saved["currency"] as? String, "EUR")
        }
        scrollTo("Add account").tap()
        app.textFields["Account name"].tap()
        app.textFields["Account name"].typeText("Fernhill Pottery")
        element("dialog-button-1").tap()
        waitFor(app.staticTexts["Account name is already in use."])
        settleAndShoot("add-account")
        replaceText(in: app.textFields["Account name"], with: "Second Kiln")
        element("dialog-button-1").tap()
        waitForToast("Second Kiln is open.")
        waitFor(element("logout"))
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Second Kiln' AND label CONTAINS 'Open now'")).firstMatch.waitForExistence(timeout: 10))
    }

    /// Clearing needs a tick and an answer, and then the contacts are gone.
    func testClearAccount() async throws {
        let user = try await launchAsNewUser()
        openMore()
        try addContact("Moss & Pebble")
        scrollTo("Account settings").tap()
        scrollTo("Clear account").tap()
        waitFor(element("sure"))
        XCTAssertFalse(app.buttons["Clear account"].firstMatch.isEnabled)
        settleAndShoot("clear-account")
        element("sure").tap()
        app.buttons["Clear account"].firstMatch.tap()
        waitFor(element("dialog"))
        element("dialog-button-1").tap()
        waitForToast("The account is empty.")
        guard user != nil else { return }
        element("back").tap()
        scrollTo("Contacts").tap()
        waitFor(app.staticTexts["No contacts yet"])
        settleAndShoot("contacts-empty")
    }

    /// Closing the only account needs both ticks and ends the session.
    func testCloseAccount() async throws {
        let user = try await launchAsNewUser()
        openMore()
        scrollTo("Account settings").tap()
        scrollTo("Close account").tap()
        waitFor(element("sure"))
        element("sure").tap()
        XCTAssertFalse(app.buttons["Close account"].firstMatch.isEnabled)
        element("knows-refunds").tap()
        settleAndShoot("close-account")
        app.buttons["Close account"].firstMatch.tap()
        waitFor(element("dialog"))
        settleAndShoot("close-account-dialog")
        element("dialog-button-1").tap()
        waitFor(app.staticTexts["Account closed"], timeout: 20)
        element("dialog-button-0").tap()
        waitFor(element(user == nil ? "tab-dashboard" : "intro-login"))
    }

    /// A contact is checked, added, found, changed and deleted.
    func testContacts() async throws {
        let user = try await launchAsNewUser()
        openMore()
        scrollTo("Contacts").tap()
        waitFor(element("new-contact"))
        element("new-contact").tap()
        element("Add contact").tap()
        waitFor(app.staticTexts["A company name or contact first and last name is required."])
        settleAndShoot("contact-problem")
        fill(app.textFields["Company"], "Quillwork Press")
        element("Add contact").tap()
        waitForToast("Quillwork Press has been added.")
        app.textFields["Search contacts"].tap()
        app.textFields["Search contacts"].typeText("quill")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Quillwork Press'")).firstMatch
        waitFor(row)
        settleAndShoot("contacts-search")
        row.tap()
        waitFor(element("Save contact"))
        // A wide window shows every field at once and has no key to open them.
        if element("more-details").waitForExistence(timeout: 2) { scrollTo("more-details").tap() }
        fill(app.textFields["Email"], "hello@quillwork.example.com")
        element("Save contact").tap()
        // The list shows the saved email. The message is gone too soon to count on where the keyboard closes slowly.
        waitFor(app.buttons.matching(NSPredicate(format: "label CONTAINS 'hello@quillwork.example.com'")).firstMatch)
        if let user {
            let saved = try await user.list("contacts").first { $0["name"] as? String == "Quillwork Press" }
            XCTAssertEqual(saved?["email"] as? String, "hello@quillwork.example.com")
        }
        row.tap()
        waitFor(element("Save contact"))
        scrollTo("delete-contact").tap()
        confirm("Delete Quillwork Press?")
        waitForToast("Quillwork Press has been deleted.")
        XCTAssertFalse(row.waitForExistence(timeout: 2))
    }

    /// Categories and labels are added to the right group, renamed and deleted. A category in use stays.
    func testCategoriesAndLabels() async throws {
        let user = try await launchAsNewUser()
        openMore()
        scrollTo("Categories & labels").tap()
        for (add, name, renamed) in [("Add an income category", "Workshops", "Classes"), ("Add an expense category", "Glazes", "Clay"), ("Add a label", "Studio", "Kiln")] {
            scrollTo(add).tap()
            answerPrompt(name)
            waitForToast("\(name) has been added.")
            if let user, add != "Add a label" {
                let saved = try await user.list("categories").first { $0["name"] as? String == name }
                XCTAssertEqual(saved?["type"] as? String, add.contains("income") ? "income" : "expense")
            }
            scrollTo(name).tap()
            replaceText(in: app.textFields["Name"], with: renamed)
            element("dialog-button-1").tap()
            waitForToast("\(name) is called \(renamed) from here on.")
            scrollTo("Delete \(renamed)").tap()
            confirm("Delete \(renamed)?")
            waitForToast("\(renamed) has been deleted.")
        }
        guard user == nil else { return }
        scrollTo("Meals is in use").tap()
        waitFor(app.staticTexts["Meals is in use"])
        settleAndShoot("category-in-use")
        element("dialog-button-0").tap()
        scrollTo("Delete Travel").tap()
        waitFor(element("dialog"))
        settleAndShoot("label-delete")
        element("dialog-button-0").tap()
    }

    /// Someone new gets an invite that can be withdrawn. Someone with a login joins at once and can be removed.
    func testUsers() async throws {
        let user = try await launchAsNewUser()
        openMore()
        scrollTo("Users").tap()
        waitFor(element("invite"))
        settleAndShoot("users")
        let invited = ThrowawayUser.newEmail()
        invite("Nina", "Alvarez", invited)
        waitForToast("User successfully invited!")
        let withdraw = app.buttons.matching(NSPredicate(format: "label == 'Remove the invite for Nina Alvarez'"))
        waitFor(withdraw.firstMatch)
        settleAndShoot("users-invited")
        guard let user else { return }
        withdraw.firstMatch.tap()
        confirm("Withdraw this invite?")
        waitForToast("The invite has been withdrawn.")
        XCTAssertTrue(withdraw.firstMatch.waitForNonExistence(timeout: 5))

        let other = try await ThrowawayUser.create(first: "Theo", last: "Grant")
        invite("Theo", "Grant", other.email)
        let remove = app.buttons["Remove Theo Grant"].firstMatch
        waitFor(remove)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove '")).count, 1, "Nobody may remove the owner")
        remove.tap()
        confirm("Remove Theo Grant?")
        waitForToast("Theo Grant has been removed.")
        let left = try await user.list("users")
        XCTAssertEqual(left.count, 1)
    }

    /// The account can be handed to another user, after which the owner's rows are gone.
    func testHandOver() async throws {
        guard let user = try await launchAsNewUser() else { throw XCTSkip("Changes who owns an account, so it needs a server.") }
        let other = try await ThrowawayUser.create(first: "Theo", last: "Grant")
        openMore()
        scrollTo("Users").tap()
        invite("Theo", "Grant", other.email)
        waitFor(app.buttons["Remove Theo Grant"].firstMatch)
        element("back").tap()
        scrollTo("Account settings").tap()
        scrollTo("Hand over").tap()
        waitFor(element("picker"))
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Theo Grant'")).firstMatch.tap()
        confirm("Make Theo Grant the owner?", screenshot: "hand-over")
        waitForToast("Theo Grant is the owner of this account.")
        waitFor(element("Users"))
        XCTAssertFalse(element("Account settings").exists)
        XCTAssertFalse(element("Billing").exists)
        let saved = try await user.get("account")
        let me = try await user.me()
        XCTAssertNotEqual(saved["owner_id"] as? Int, me["id"] as? Int)
    }

    /// Each state of a subscription says where it stands and offers the right way on.
    func testBilling() async throws {
        let states = [("Trial", "None", "upgrade"), ("Active", "Apple", "manage-subscription"), ("Active", "Stripe", "web-billing"),
                      ("Delinquent", "Stripe", "web-billing")]
        let user = usesServer ? try await ThrowawayUser.create() : nil
        for (status, processor, key) in states {
            if let user { try BillingScript.set(user.email, status, processor) }
            try launch(signedIn: user == nil, extra: (user?.credentials ?? [:]).merging(
                ["SKYCLERK_DEMO_BILLING": "\(status)/\(processor == "Apple" ? "Apple In-App" : processor)", "SKYCLERK_SCREEN": "billing"]) { $1 })
            waitFor(element(key), timeout: 20)
            settleAndShoot("billing-\(status)-\(processor)")
        }
    }

    /// The support form checks its fields, and a message that did not get through can go out as an email.
    func testSupport() async throws {
        let user = try await launchAsNewUser()
        openMore()
        scrollTo("Help & support").tap()
        element("Send message").tap()
        waitFor(app.staticTexts["Please write a message first."])
        let message = app.descendants(matching: .any)["Message"].firstMatch
        message.tap()
        message.typeText("How do I add a second business?")
        element("Send message").tap()
        if user != nil {
            answerAlert("Message sent", nil, screenshot: "support-sent")
        } else {
            waitFor(element("send-as-email"))
            settleAndShoot("support-refused")
        }
    }

    /// Pictures of the wide layout, which only a test can turn the simulator to.
    func testWidePictures() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad, !usesServer else { throw XCTSkip("Needs an iPad and sample data.") }
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        for look in ["light", "dark"] {
            for screen in ["more", "account", "users", "contacts", "contact/1", "categories", "billing", "support"] {
                try launch(signedIn: true, extra: ["SKYCLERK_LOOK": look, "SKYCLERK_SCREEN": screen])
                waitFor(element("screen-title"))
                Thread.sleep(forTimeInterval: 1)
                settleAndShoot("wide-\(screen.replacingOccurrences(of: "/", with: "-"))-\(look)")
            }
        }
    }

    /// Waits for the message that slides in after a change.
    private func waitForToast(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let toast = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'toast' AND label CONTAINS %@", text)).firstMatch
        waitFor(toast, timeout: 20, file: file, line: line)
    }

    /// Agrees to a question. It does not wait for the dialog to close, since the message that follows is only up for two seconds.
    private func confirm(_ title: String, screenshot: String? = nil) {
        waitFor(app.staticTexts[title])
        if let screenshot { settleAndShoot(screenshot) }
        element("dialog-button-1").tap()
    }

    /// Types a name into the open dialog and confirms it.
    private func answerPrompt(_ name: String) {
        let field = app.textFields["Name"]
        waitFor(field)
        field.tap()
        field.typeText(name)
        element("dialog-button-1").tap()
    }

    /// Fills in and sends an invite from the list of users.
    private func invite(_ first: String, _ last: String, _ email: String) {
        waitFor(element("invite"))
        element("invite").tap()
        fill(app.textFields["First name"], first)
        fill(app.textFields["Last name"], last)
        fill(app.textFields["Email"], email)
        element("Send invite").tap()
    }

    /// Adds a contact from More and returns there.
    private func addContact(_ name: String) throws {
        scrollTo("Contacts").tap()
        waitFor(element("new-contact"))
        element("new-contact").tap()
        fill(app.textFields["Company"], name)
        element("Add contact").tap()
        waitForToast("\(name) has been added.")
        element("back").tap()
        waitFor(element("tab-more"))
    }
}

private extension ThrowawayUser {
    /// Reads one of the account's lists, to check what the app really saved.
    func list(_ resource: String) async throws -> [[String: Any]] {
        var request = URLRequest(url: try LocalServer().url.appending(path: "/api/v3/\(accountID)/\(resource)"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, _) = try await URLSession.shared.data(for: request)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [[String: Any]])
    }
}
