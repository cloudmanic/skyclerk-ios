//
// EntryScreenshotTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Pictures of the entry, label and receipt screens in the states, and under the names, of the hybrid's reference captures.
final class EntryScreenshotTests: EntryUITestCase {
    /// Add Income from empty to saved, for a user without contacts or labels.
    func testAddIncome() async throws {
        open("add-income", as: try await requiredUser())
        settleAndShoot("20-add-income-empty")
        element("submit").tap()
        shootAlert("21-add-income-error-validation", close: "Ok")
        app.buttons["Contacts"].tap()
        shootAlert("22-add-income-contacts-empty", close: "Cancel")
        app.buttons["Categories"].tap()
        shootAlert("23-add-income-categories")
        element("alert").buttons["Sales"].tap()
        shootAlert("24-add-income-categories-selected", close: "Select")
        element("Date").tap()
        waitFor(app.buttons["Done"])
        settleAndShoot("25-add-income-date-picker")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 5))
        app.buttons["Note"].tap()
        shootAlert("26-add-income-note")
        typeNote("Logo design, final invoice")
        shootAlert("27-add-income-note-filled", close: "Add Note")

        app.buttons["Labels"].tap()
        waitFor(element("Add New Label"))
        settleAndShoot("28-labels-empty")
        let names = ["Client Work", "Home Office", "Reimbursable", "Tax Deductible"]
        for name in names {
            type(name, into: "Add New Label")
            if name == names[0] { settleAndShoot("29-labels-new-label-typed") }
            app.buttons["Add label"].tap()
            waitFor(element("label-\(name)"))
        }
        settleAndShoot("30-labels-list-all-checked")
        for name in names.dropFirst() { element("label-\(name)").tap() }
        settleAndShoot("31-labels-list-one-checked")
        app.buttons["Save Label"].tap()
        waitForValue("1", of: "tile-Labels")

        addPicture(count: 1)
        type("Cascade Design Co", into: "Contact Name")
        type("2450.00", into: "Amount")
        settleAndShoot("33-add-income-filled")
        element("submit").tap()
        shootToast("34-home-toast-entry-saved")
    }

    /// The overlay during an upload. On sample data, which can hold the upload back for long enough.
    func testUploadingOverlay() throws {
        open("add-income", as: nil, holding: "POST /api/v3/1/files")
        app.buttons["Categories"].tap()
        element("alert").buttons["Sales"].tap()
        closeAlert("Select")
        app.buttons["Note"].tap()
        typeNote("Logo design, final invoice")
        closeAlert("Add Note")
        app.buttons["Labels"].tap()
        waitFor(element("label-Client Work"))
        element("label-Client Work").tap()
        app.buttons["Save Label"].tap()
        waitForValue("1", of: "tile-Labels")
        app.buttons["Picture"].tap()
        choosePhoto()
        waitFor(element("loading"))
        settleAndShoot("32-add-income-uploading-overlay")
    }

    /// Add Expense, whose categories need scrolling.
    func testAddExpense() async throws {
        let server = try await requiredUser()
        _ = try await server.addContact(name: "Cascade Design Co")
        open("add-expense", as: server)
        settleAndShoot("40-add-expense-empty")
        element("submit").tap()
        shootAlert("41-add-expense-error-validation", close: "Ok")
        app.buttons["Categories"].tap()
        shootAlert("42-add-expense-categories")
        for _ in 0..<4 { element("alert").scrollViews.firstMatch.swipeUp() }
        shootAlert("43-add-expense-categories-scrolled")
        element("alert").buttons["Supplies"].tap()
        closeAlert("Select")
        app.buttons["Contacts"].tap()
        shootAlert("44-add-expense-contacts-one", close: "Cancel")
        addPicture(count: 1)
        addPicture(count: 2)
        type("Powell Hardware", into: "Contact Name")
        type("33.73", into: "Amount")
        settleAndShoot("45-add-expense-filled")
    }

    /// The contact list with people and companies.
    func testContactList() async throws {
        let server = try await requiredUser()
        for (first, last) in [("Jane", "Doe"), ("Marcus", "Lee"), ("Priya", "Patel")] {
            _ = try await server.addContact(name: "", first: first, last: last)
        }
        for name in ["Acme Design", "Bluebird Coffee", "Cascade Hosting", "Delta Airlines", "Northwind Traders", "Office Depot",
                     "Three Files Test"] { _ = try await server.addContact(name: name) }
        open("add-income", as: server)
        app.buttons["Contacts"].tap()
        shootAlert("92-add-income-contacts-list")
        element("alert").buttons["Marcus Lee"].tap()
        shootAlert("93-add-income-contacts-selected")
    }

    /// The shared sample user's entries, whose pictures only exist there. Only looks at them.
    func testSeededEntries() throws {
        let shots = [(1, "80-ledger-view-income"), (10, "81-ledger-view-expense"), (4, "82-ledger-view-person-contact"),
                     (3, "83-ledger-view-1-attachment"), (7, "84-ledger-view-2-attachments"), (8, "86-ledger-view-4-attachments"),
                     (2, "88-ledger-view-map-dialog-dismissed")]
        for (id, name) in shots {
            try openAsSampleUser("ledger/\(id)")
            // Pictures and map tiles arrive after the entry and tell nobody.
            Thread.sleep(forTimeInterval: 3)
            attachScreenshot(name)
        }
    }

    /// Entries the sample user lacks, and deleting one.
    func testOwnEntries() async throws {
        let server = try await requiredUser()
        let studio = try await server.addContact(name: "Maple Street Studio", first: "Nora", last: "Quinn")
        let long = try await server.addEntry(contact: studio, amount: 1250,
                                             note: "Deposit for the spring catalogue shoot, balance due on delivery")
        open("ledger/\(long)", as: server)
        settleAndShoot("148-ledger-view-company-and-person-long-note")

        let contact = try await server.addContact(name: "Three Files Test")
        let id = try await server.addEntry(contact: contact, amount: -45.5, note: "Three attachments", files: 3)
        open("ledger/\(id)", as: server)
        waitFor(element("attachment-2"))
        settleAndShoot("85-ledger-view-3-attachments-none-drawn")
        app.buttons["Delete Entry"].tap()
        shootAlert("89-ledger-view-delete-confirm")
        element("alert").buttons["Yes, I am sure."].tap()
        shootToast("90-home-toast-entry-deleted")
    }

    /// Upload Receipt from empty to sent.
    func testUploadReceipt() async throws {
        let server = try await requiredUser()
        for name in ["Client A", "Marketing", "Tax Deductible", "Travel"] { try await server.addLabel(name) }
        open("upload-receipt", as: server)
        // Back in through the tab, which is where the app returns to after sending.
        element("back").tap()
        waitFor(element("tab-Snap!Clerk"))
        element("tab-Snap!Clerk").tap()
        app.buttons["Upload New Receipt"].tap()
        waitFor(element("receipt-labels"))
        settleAndShoot("94-upload-receipt-empty")
        app.buttons["Categories"].tap()
        shootAlert("95-upload-receipt-categories")
        element("alert").buttons["Commissions & Fees"].tap()
        shootAlert("96-upload-receipt-category-selected", close: "Select")
        app.buttons["receipt-labels"].tap()
        shootAlert("97-upload-receipt-labels")
        for name in ["Client A", "Tax Deductible"] { element("alert").buttons[name].tap() }
        shootAlert("98-upload-receipt-labels-selected", close: "Select")
        app.buttons["Add receipt"].tap()
        choosePhoto()
        waitFor(element("receipt-photo"))
        type("Screws and sandpaper for the studio shelves", into: "Note (optional)")
        settleAndShoot("99-upload-receipt-filled")
        scrollTo("submit").tap()
        shootToast("100-home-snapclerk-uploading-toast")
    }

    /// Takes a picture of the open alert and closes it when told how.
    private func shootAlert(_ name: String, close button: String? = nil) {
        waitFor(element("alert"))
        settleAndShoot(name)
        if let button { closeAlert(button) }
    }

    /// Takes a picture of the toast. A busy Mac can miss the two seconds it shows, which is not the app's fault.
    private func shootToast(_ name: String) {
        if element("toast").waitForExistence(timeout: 20) { attachScreenshot(name) }
    }

    /// Types into the note alert. Return puts the keyboard away, which would push the alert up.
    private func typeNote(_ text: String) {
        let field = element("alert").textFields.firstMatch
        waitFor(field)
        field.tap()
        field.typeText(text + "\n")
    }

    /// Attaches the library's first photo.
    private func addPicture(count: Int) {
        app.buttons["Picture"].tap()
        choosePhoto()
        waitForValue("\(count)", of: "tile-Picture")
    }
}
