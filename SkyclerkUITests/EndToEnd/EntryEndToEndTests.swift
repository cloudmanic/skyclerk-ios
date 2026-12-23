//
// EntryEndToEndTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

import CoreLocation

/// Adding and deleting entries from Home, down to what the server keeps and what the list shows afterwards.
final class EntryEndToEndTests: EndToEndTestCase {
    /// An expense with every field: pickers, an earlier date, a note, two labels and two pictures.
    func testFullExpense() async throws {
        let user = try await requiredUser(), proxy = try await makeProxy()
        _ = try await user.addContact(name: "Cascade Design Co")
        for name in ["Client Work", "Home Office"] { try await user.addLabel(name) }
        try openHome(as: user, through: proxy, extra: ["SKYCLERK_SHOW_LINKS": "1"])
        openEditor("Add Expense")
        XCTAssertTrue(app.staticTexts["Add Expense"].exists)
        XCTAssertTrue(isRed(try color(of: element("submit"), x: 10, y: 25)))
        XCTAssertEqual(element("Date").value as? String, try fieldDate())
        XCTAssertEqual(element("Amount").placeholderValue, "0.00")

        app.buttons["Contacts"].firstMatch.tap()
        waitFor(element("alert").buttons["Cascade Design Co"])
        XCTAssertTrue(element("alert").buttons["Cancel"].exists)
        element("alert").buttons["Cascade Design Co"].tap()
        closeAlert("Select")
        waitForValue("Cascade Design Co", of: "Contact Name")
        pick(["Commissions & Fees"], from: "Categories", screenshot: "e2e-expense-categories")

        element("Date").tap()
        waitFor(app.buttons["Done"])
        let year = dragWheel("Year")
        app.buttons["Done"].tap()
        let thisYear = Calendar.current.component(.year, from: Date())
        XCTAssertLessThan(year, thisYear)
        let day = try fieldDate(yearsAgo: thisYear - year)
        waitForValue(day, of: "Date")

        element("Amount").tap()
        waitFor(app.keyboards.keys["."])
        XCTAssertFalse(app.keyboards.keys["a"].exists, "Amounts get the number pad")
        element("Amount").typeText("45.5")
        element("keyboard-done").tap()

        app.buttons["Note"].tap()
        let note = element("alert").textFields.firstMatch
        waitFor(note)
        XCTAssertEqual(note.placeholderValue, "Enter a ledger note...")
        note.tap()
        note.typeText("Paper for the spring flyers")
        closeAlert("Add Note")
        waitForValue("1", of: "tile-Note")
        app.buttons["Note"].tap()
        waitFor(note)
        XCTAssertEqual(typedText(in: note), "")
        closeAlert("Cancel")
        waitForValue("1", of: "tile-Note")

        chooseLabels(["Client Work", "Home Office"])
        waitForValue("2", of: "tile-Labels")
        app.buttons["Labels"].tap()
        waitFor(element("label-Client Work"))
        XCTAssertTrue(element("label-Client Work").isSelected && element("label-Home Office").isSelected)
        element("label-Home Office").tap()
        app.buttons["Save Label"].tap()
        waitForValue("1", of: "tile-Labels")
        chooseLabels(["Home Office"])
        waitForValue("2", of: "tile-Labels")

        proxy.rules.withLock { $0.delays["POST files"] = 4 }
        for count in ["1", "2"] {
            app.buttons["Picture"].tap()
            choosePhoto()
            waitFor(element("loading"))
            XCTAssertEqual(element("loading").label, "Uploading Image...")
            waitForValue(count, of: "tile-Picture")
        }
        XCTAssertEqual(element("Contact Name").value as? String, "Cascade Design Co")
        XCTAssertEqual(element("Category").value as? String, "Commissions & Fees")
        XCTAssertEqual(element("Date").value as? String, day)
        XCTAssertEqual(element("Amount").value as? String, "45.5")
        attachScreenshot("e2e-expense-filled")
        element("submit").tap()
        waitForHome()

        let saved = try await user.rows("ledger")
        XCTAssertEqual(saved.count, 1)
        let entry = try XCTUnwrap(saved.first)
        XCTAssertEqual(entry["amount"] as? Double, -45.5)
        XCTAssertEqual(entry["note"] as? String, "Paper for the spring flyers")
        XCTAssertEqual(try fieldDate(of: entry), day)
        XCTAssertEqual((entry["contact"] as? [String: Any])?["name"] as? String, "Cascade Design Co")
        XCTAssertEqual((entry["category"] as? [String: Any])?["name"] as? String, "Commissions & Fees")
        XCTAssertEqual((entry["category"] as? [String: Any])?["type"] as? String, "1")
        XCTAssertEqual(Set((entry["labels"] as? [[String: Any]] ?? []).compactMap { $0["name"] as? String }), ["Client Work", "Home Office"])
        XCTAssertEqual((entry["files"] as? [Any])?.count, 2)

        // The row leads to the entry, and a thumbnail to the picture itself.
        waitFor(row(containing: "Cascade Design Co, Commissions & Fees, -$45.50"))
        row(containing: "Cascade Design Co").tap()
        waitForValue("-45.5", of: "entry-Amount")
        waitFor(element("attachment-1"))
        attachScreenshot("e2e-expense-detail")
        element("attachment-0").tap()
        let link = element("alert").staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'http'")).firstMatch
        waitFor(link)
        let (picture, _) = try await URLSession.shared.data(from: try XCTUnwrap(URL(string: link.label)))
        XCTAssertNotNil(UIImage(data: picture), "The link must lead to the uploaded photo")
    }

    /// Saving says so, clears the filter, moves the total and shows the new row. The dot tells income from expense.
    func testSavingUpdatesHome() async throws {
        let user = try await requiredUser(), proxy = try await makeProxy()
        // Keeps the toast from coming and going before the test looks.
        proxy.rules.withLock { $0.delays["POST ledger"] = 2 }
        try openHome(as: user, through: proxy)
        waitFor(element("first-run"))
        openEditor("Add Income")
        XCTAssertTrue(app.staticTexts["Add Income"].exists)
        XCTAssertTrue(isGreen(try color(of: element("submit"), x: 10, y: 25)))
        fillEntry(contact: "Paying Client", category: "Workshops", amount: "100")
        element("submit").tap()
        expectToast("Your ledger entry has been saved.")
        waitFor(row(containing: "Paying Client, Workshops, $100.00"))
        XCTAssertTrue(isGreen(try color(of: row(containing: "Paying Client"), x: -15, y: 28)))
        eventually("the new total") { profitTotal == "+ $100" }

        app.buttons["INCOME"].tap()
        openEditor("Add Expense")
        fillEntry(contact: "Paper Shop", category: "Paper goods", amount: "150")
        element("submit").tap()
        expectToast("Your ledger entry has been saved.")
        waitFor(row(containing: "Paper Shop, Paper goods, -$150.00"))
        XCTAssertTrue(row(containing: "Paying Client").exists, "Saving clears the INCOME filter")
        XCTAssertTrue(isRed(try color(of: row(containing: "Paper Shop"), x: -15, y: 28)))
        eventually("the new total") { profitTotal == "-$50" }
        attachScreenshot("e2e-home-after-saving")

        // What was typed can be picked next time, each category only for its own kind.
        openEditor("Add Expense")
        XCTAssertTrue(options(of: "Contacts").isSuperset(of: ["Paying Client", "Paper Shop"]))
        let all = try await user.rows("categories")
        let expenses = Set(all.filter { $0["type"] as? String == "expense" }.compactMap { $0["name"] as? String })
        XCTAssertEqual(options(of: "Categories"), expenses)
        XCTAssertTrue(expenses.contains("Paper goods") && !expenses.contains("Workshops"))
        element("back").tap()
        waitForHome()
        openEditor("Add Income")
        XCTAssertEqual(options(of: "Categories"), Set(all.compactMap { $0["name"] as? String }).subtracting(expenses))
    }

    /// A refused form keeps what was filled in.
    func testRefusedFormStaysFilled() async throws {
        let user = try await requiredUser()
        try openHome(as: user)
        openEditor("Add Expense")
        type("Half Done", into: "Contact Name")
        element("submit").tap()
        waitFor(app.staticTexts["Ledger Errors"])
        closeAlert("Ok")
        XCTAssertEqual(element("Contact Name").value as? String, "Half Done")
        let saved = try await user.rows("ledger")
        XCTAssertTrue(saved.isEmpty)
    }

    /// With location allowed, an entry remembers where it was added and shows it on a map.
    func testLocation() async throws {
        let user = try await requiredUser()
        XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 45.5231, longitude: -122.6765))
        defer { XCUIDevice.shared.location = nil }
        // Another test may have left the question answered with no.
        app.resetAuthorizationStatus(for: .location)
        try openHome(as: user)
        openEditor("Add Expense")
        fillEntry(contact: "Food Cart", category: "Lunch", amount: "9")
        // The position arrives by itself, and nothing on screen tells when.
        try await Task.sleep(for: .seconds(4))
        element("submit").tap()
        waitForHome()
        let saved = try await user.rows("ledger")
        let entry = try XCTUnwrap(saved.first)
        XCTAssertEqual(try XCTUnwrap(entry["lat"] as? Double), 45.5231, accuracy: 0.001)
        XCTAssertEqual(try XCTUnwrap(entry["lon"] as? Double), -122.6765, accuracy: 0.001)
        waitFor(row(containing: "Food Cart"))
        row(containing: "Food Cart").tap()
        waitFor(element("entry-map"))
        attachScreenshot("e2e-entry-map")
    }

    /// From the list to the entry and, once deleted, back to a list and total without it.
    func testDeletingUpdatesHome() async throws {
        let user = try await requiredUser(), proxy = try await makeProxy()
        _ = try await user.addEntry(contact: user.addContact(name: "Stays"), amount: 80)
        let id = try await user.addEntry(contact: user.addContact(name: "Goes"), amount: -30)
        proxy.rules.withLock { $0.delays["DELETE \(id)"] = 2 }
        try openHome(as: user, through: proxy)
        waitFor(row(containing: "Goes"))
        XCTAssertEqual(profitTotal, "+ $50")
        row(containing: "Goes").tap()
        waitForValue("-30", of: "entry-Amount")
        app.buttons["Delete Entry"].tap()
        waitFor(app.staticTexts["Delete Ledger Entry"])
        closeAlert("Yes, I am sure.")
        expectToast("Your ledger entry has been deleted.")
        XCTAssertTrue(row(containing: "Goes").waitForNonExistence(timeout: 5))
        XCTAssertTrue(row(containing: "Stays").exists)
        eventually("the new total") { profitTotal == "+ $80" }
        let left = try await user.rows("ledger")
        XCTAssertEqual(left.count, 1)
    }

    /// Ticks labels on their own screen and saves.
    private func chooseLabels(_ names: [String]) {
        app.buttons["Labels"].tap()
        waitFor(app.staticTexts["Add Labels"])
        for name in names {
            waitFor(element("label-\(name)"))
            element("label-\(name)").tap()
            XCTAssertTrue(element("label-\(name)").isSelected)
        }
        app.buttons["Save Label"].tap()
    }

    /// Turns a wheel of the date picker towards its later rows and returns where it stopped.
    private func dragWheel(_ name: String) -> Int {
        let wheel = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", name)).firstMatch
        waitFor(wheel)
        let start = wheel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -46)), withVelocity: .slow, thenHoldForDuration: 0.5)
        RunLoop.current.run(until: Date().addingTimeInterval(1.5))
        return Int(wheel.value as? String ?? "") ?? 0
    }

    /// Every choice a picker offers. Rows off screen are not built, so this scrolls to the end.
    private func options(of button: String) -> Set<String> {
        app.buttons[button].firstMatch.tap()
        let alert = element("alert")
        waitFor(alert.buttons["Select"])
        var found = Set<String>()
        for _ in 0..<15 {
            let before = found.count
            found.formUnion(alert.buttons.allElementsBoundByIndex.map(\.label))
            if found.count == before { break }
            let start = alert.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -130)))
        }
        closeAlert("Cancel")
        return found.subtracting(["Cancel", "Select"])
    }
}
