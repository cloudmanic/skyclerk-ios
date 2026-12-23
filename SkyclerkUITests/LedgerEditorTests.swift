//
// LedgerEditorTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Adding income and expenses, with labels and pictures.
final class LedgerEditorTests: EntryUITestCase {
    /// Every field, filled from the pickers where there is one.
    func testAddIncomeWithEveryField() async throws {
        let server = try await freshUser()
        _ = try await server?.addContact(name: "Cascade Design Co", first: "Ana", last: "Lee", email: "ana@example.com")
        for name in ["Client Work", "Home Office"] { try await server?.addLabel(name) }
        open("add-income", as: server)
        attachScreenshot("Add income empty")

        pick(["Cascade Design Co"], from: "Contacts", screenshot: "Contacts alert")
        waitForValue("Cascade Design Co", of: "Contact Name")
        pick(["Sales"], from: "Categories", screenshot: "Categories alert")
        waitForValue("Sales", of: "Category")
        element("Date").tap()
        waitFor(app.buttons["Done"])
        attachScreenshot("Date picker")
        app.buttons["Done"].tap()
        type("2450.00", into: "Amount")

        app.buttons["Note"].tap()
        let note = element("alert").textFields.firstMatch
        waitFor(note)
        note.tap()
        note.typeText("Logo and brand guide")
        attachScreenshot("Note filled")
        closeAlert("Add Note")
        XCTAssertEqual(app.buttons["Note"].value as? String, "1")

        app.buttons["Labels"].tap()
        waitFor(element("label-Client Work"))
        element("label-Client Work").tap()
        attachScreenshot("Labels one checked")
        app.buttons["Save Label"].tap()
        waitForValue("1", of: "tile-Labels")

        app.buttons["Picture"].tap()
        choosePhoto()
        waitForValue("1", of: "tile-Picture")
        XCTAssertEqual(element("Contact Name").value as? String, "Cascade Design Co", "Other fields must survive the Labels screen")
        attachScreenshot("Add income filled")
        element("submit").tap()
        waitForHome()
        attachScreenshot("Back on Home")

        guard let server else { return }
        let saved = try await server.rows("ledger")
        let entry = try XCTUnwrap(saved.first)
        XCTAssertEqual(saved.count, 1)
        XCTAssertEqual(entry["amount"] as? Double, 2450)
        XCTAssertEqual(entry["note"] as? String, "Logo and brand guide")
        XCTAssertEqual((entry["category"] as? [String: Any])?["type"] as? String, "2")
        let contact = try XCTUnwrap(entry["contact"] as? [String: Any])
        XCTAssertEqual(contact["email"] as? String, "ana@example.com", "Saving must not blank a contact's fields")
        XCTAssertEqual(contact["last_name"] as? String, "Lee")
        XCTAssertEqual((entry["labels"] as? [[String: Any]])?.map { $0["name"] as? String }, ["Client Work"])
        XCTAssertEqual((entry["files"] as? [Any])?.count, 1)
    }

    /// Typed names create a new contact and category, and the amount turns negative.
    func testAddExpenseWithTypedNames() async throws {
        let server = try await freshUser()
        open("add-expense", as: server)
        attachScreenshot("Add expense empty")
        type("Pearl Print Shop", into: "Contact Name")
        type("Print costs", into: "Category")
        type("12.5", into: "Amount")
        attachScreenshot("Add expense filled")
        element("submit").tap()
        waitForHome()

        guard let server else { return }
        let saved = try await server.rows("ledger")
        let entry = try XCTUnwrap(saved.first)
        XCTAssertEqual(entry["amount"] as? Double, -12.5)
        XCTAssertEqual((entry["contact"] as? [String: Any])?["name"] as? String, "Pearl Print Shop")
        let categories = try await server.rows("categories").filter { $0["name"] as? String == "Print costs" }
        XCTAssertEqual(categories.map { $0["type"] as? String }, ["expense"])
    }

    /// An empty form is refused by the server, and stays open.
    func testValidationErrors() async throws {
        open("add-income", as: try await freshUser())
        element("submit").tap()
        waitFor(element("alert"))
        XCTAssertTrue(app.staticTexts["Ledger Errors"].exists)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '* '")).firstMatch.exists)
        attachScreenshot("Validation")
        closeAlert("Ok")
        XCTAssertTrue(element("submit").exists)
    }

    /// Creating ticks the new label, saving counts it, cancelling changes nothing.
    func testLabels() async throws {
        open("add-expense", as: try await freshUser())
        app.buttons["Labels"].tap()
        waitFor(element("Add New Label"))
        type("Brand New", into: "Add New Label")
        attachScreenshot("Label typed")
        app.buttons["Add label"].tap()
        waitFor(element("label-Brand New"))
        XCTAssertTrue(element("label-Brand New").isSelected)
        XCTAssertNotEqual(element("Add New Label").value as? String, "Brand New", "The field empties")
        attachScreenshot("Label added")
        app.buttons["Save Label"].tap()
        waitForValue("1", of: "tile-Labels")

        app.buttons["Labels"].tap()
        waitFor(element("label-Brand New"))
        XCTAssertTrue(element("label-Brand New").isSelected)
        element("label-Brand New").tap()
        XCTAssertFalse(element("label-Brand New").isSelected)
        element("back").tap()
        waitForValue("1", of: "tile-Labels")
    }

    /// Cancel goes back to Home without saving.
    func testCancel() async throws {
        let server = try await freshUser()
        open("add-income", as: server)
        type("Nobody", into: "Contact Name")
        element("back").tap()
        waitFor(element("tab-Settings"))
        XCTAssertFalse(element("toast").exists)
        guard let server else { return }
        let saved = try await server.rows("ledger")
        XCTAssertTrue(saved.isEmpty)
    }
}
