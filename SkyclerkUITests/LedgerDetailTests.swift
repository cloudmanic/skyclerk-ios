//
// LedgerDetailTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// The entry screen: what it shows, and deleting.
final class LedgerDetailTests: EntryUITestCase {
    /// All rows, a person under the company, a long note with its caption, a map and no files.
    func testContents() async throws {
        let server = try await requiredUser()
        let contact = try await server.addContact(name: "Maple Street Studio", first: "Nora", last: "Quinn")
        let note = "Deposit for the spring catalogue shoot, balance due on delivery"
        let id = try await server.addEntry(contact: contact, amount: 2675.5, note: note, labels: ["One", "Two"],
                                           latitude: 45.5231, longitude: -122.6765)
        open("ledger/\(id)", as: server)
        waitForValue("3/5/26", of: "entry-Date")
        XCTAssertEqual(element("entry-contact").label, "MAPLE STREET STUDIO")
        XCTAssertEqual(element("entry-person").label, "Nora Quinn")
        XCTAssertEqual(element("entry-Amount").value as? String, "2675.5")
        XCTAssertEqual(element("entry-Category").value as? String, "Sales")
        XCTAssertEqual(Set((element("entry-Labels").value as? String ?? "").components(separatedBy: ", ")), ["One", "Two"])
        XCTAssertEqual(element("entry-Note").value as? String, note)
        waitFor(element("entry-map"))
        XCTAssertFalse(element("attachment-0").exists)
        attachScreenshot("Entry with map")
        element("back").tap()
        waitFor(element("tab-Settings"))
    }

    /// The number of files decides the size of the thumbnails, and three are shown as well.
    func testAttachments() async throws {
        let server = try await requiredUser()
        let contact = try await server.addContact(name: "", first: "Jane", last: "Doe")
        for (count, size) in [(1, 100.0), (2, 75), (3, 50), (4, 50)] {
            let id = try await server.addEntry(contact: contact, amount: -20, files: count)
            open("ledger/\(id)", as: server)
            waitFor(element("attachment-\(count - 1)"))
            XCTAssertFalse(element("attachment-\(count)").exists)
            XCTAssertEqual(element("attachment-0").frame.width, size, accuracy: 0.5)
            XCTAssertEqual(element("entry-contact").label, "JANE DOE")
            XCTAssertFalse(element("entry-map").exists)
            attachScreenshot("Entry with \(count) files")
        }
    }

    /// A thumbnail opens in the browser.
    func testOpenAttachment() async throws {
        let server = try await requiredUser()
        let contact = try await server.addContact(name: "Files Co")
        let id = try await server.addEntry(contact: contact, amount: -20, files: 1)
        open("ledger/\(id)", as: server)
        waitFor(element("attachment-0"))
        element("attachment-0").tap()
        XCTAssertTrue(XCUIApplication(bundleIdentifier: "com.apple.mobilesafari").wait(for: .runningForeground, timeout: 20))
    }

    /// Saying no keeps the entry; saying yes deletes it and goes Home.
    func testDelete() async throws {
        let server = try await freshUser()
        var id = 5
        if let server {
            let contact = try await server.addContact(name: "Short Lived")
            id = try await server.addEntry(contact: contact, amount: -20)
        }
        open("ledger/\(id)", as: server)
        app.buttons["Delete Entry"].tap()
        waitFor(app.staticTexts["Are you sure you want to delete this ledger entry?"])
        attachScreenshot("Delete confirm")
        closeAlert("No, just joking.")
        XCTAssertTrue(app.buttons["Delete Entry"].exists)
        app.buttons["Delete Entry"].tap()
        element("alert").buttons["Yes, I am sure."].tap()
        waitForHome()
        guard let server else { return }
        let left = try await server.rows("ledger")
        XCTAssertTrue(left.isEmpty)
    }
}
