//
// LedgerTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// The Ledger, an entry's own screen and the editor, on sample data.
final class LedgerTests: SkyclerkUITestCase {
    // MARK: The list

    /// Search, type and the Filter sheet narrow the list together, and each can be taken back.
    func testSearchAndFilters() throws {
        try needsSampleData()
        try openLedger()
        waitFor(element("ledger-viewing"))
        XCTAssertEqual(element("ledger-viewing").label, "Viewing 1–25 of 104")

        search("acme")
        waitForLabel(element("ledger-showing"), "Showing 13 entries")
        app.buttons["Expenses"].tap()
        waitFor(app.staticTexts["Nothing matches"])
        settleAndShoot("ledger-nothing")
        app.buttons["Clear filters"].tap()
        XCTAssertTrue(element("ledger-showing").waitForNonExistence(timeout: 5))

        element("ledger-filter").tap()
        waitFor(element("filter-apply"))
        element("filter-Client A").tap()
        element("filter-Travel").tap()
        element("filter-Meals").tap()
        settleAndShoot("ledger-filter-chosen")
        element("filter-apply").tap()
        waitForLabel(element("ledger-showing"), "Showing 4 entries")
        settleAndShoot("ledger-filtered")
        app.buttons["Remove filter Meals"].tap()
        waitForLabel(element("ledger-showing"), "Showing 23 entries")
        element("ledger-clear").tap()
        XCTAssertTrue(element("ledger-showing").waitForNonExistence(timeout: 5))
    }

    /// Load more adds the next page.
    func testLoadMore() throws {
        try needsSampleData()
        try openLedger()
        scrollFar(to: "load-more").tap()
        waitForLabel(element("ledger-viewing"), "Viewing 1–50 of 104")
    }

    /// Select turns on the tick boxes, and Delete asks before it removes what is ticked.
    func testBulkDelete() throws {
        try needsSampleData()
        try openLedger()
        element("ledger-select").tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'entry-'"))
        rows.element(boundBy: 0).tap()
        rows.element(boundBy: 1).tap()
        settleAndShoot("ledger-select")
        element("ledger-delete").tap()
        waitFor(app.staticTexts["Are you sure you want to delete 2 ledger entries?"])
        settleAndShoot("ledger-delete-question")
        element("dialog-button-1").tap()
        waitForToast("2 ledger entries deleted.")
        scrollFar(to: "ledger-viewing")
        waitForLabel(element("ledger-viewing"), "Viewing 1–25 of 102")
        XCTAssertFalse(element("ledger-delete").exists)
    }

    // MARK: One entry

    /// An entry shows its parts, opens a file full screen and leads to others with the same label.
    func testEntryDetail() throws {
        try needsSampleData()
        try openLedger()
        search("northwind")
        waitFor(element("ledger-showing"))
        waitForLabel(element("ledger-showing"), "Showing 8 entries")
        firstRow.tap()
        waitFor(element("entry-amount"))
        XCTAssertEqual(element("entry-amount").label, "+$2,675.50")
        settleAndShoot("entry-files")
        let file = app.buttons["catalog-cover.jpeg"]
        waitFor(file)
        lookAtFile(file, picture: "entry-file-open")
        waitFor(element("entry-label-Client A"))
        element("entry-label-Client A").tap()
        waitFor(element("dialog-button-1"))
        element("dialog-button-1").tap()
        waitForLabel(element("ledger-showing"), "Showing 19 entries")
    }

    /// An entry with a position shows a map, and Delete asks, removes it and returns to the list.
    func testMapAndDelete() throws {
        try needsSampleData()
        try openLedger(extra: ["SKYCLERK_SHOW_LINKS": "1"])
        search("bluebird")
        waitFor(element("ledger-showing"))
        waitForLabel(element("ledger-showing"), "Showing 16 entries")
        firstRow.tap()
        waitFor(element("entry-amount"))
        settleAndShoot("entry-top")
        scrollTo("entry-open-maps")
        settleAndShoot("entry-map")
        element("entry-open-maps").tap()
        waitFor(element("dialog-message"))
        XCTAssertTrue(element("dialog-message").label.hasPrefix("https://maps.apple.com/?ll=45.5231,-122.6765"))
        element("dialog-button-0").tap()
        XCTAssertTrue(element("dialog").waitForNonExistence(timeout: 5))
        element("entry-delete").tap()
        waitFor(element("dialog-button-1"))
        element("dialog-button-1").tap()
        waitForToast("Your ledger entry has been deleted.")
        waitForLabel(element("ledger-showing"), "Showing 15 entries")
    }

    // MARK: The editor

    /// A contact made from inside the editor comes back chosen, with the entry still open.
    func testAddContactFromEditor() throws {
        try openLedger()
        try launchEditor("add-income")
        element("Contact").tap()
        waitFor(element("contact-add"))
        element("contact-add").tap()
        waitFor(element("Add contact"))
        // A server keeps the contact of an earlier run and refuses the same name twice.
        let name = usesServer ? "Larkspur Books \(Int.random(in: 1000...9999))" : "Larkspur Books"
        app.textFields["Company"].tap()
        app.textFields["Company"].typeText(name)
        element("Add contact").tap()
        waitForLabel(element("contact-name"), name)
        waitFor(element("entry-save"))
        settleAndShoot("editor-new-contact")
    }

    /// The server's messages land beside their fields, and a complete expense is saved once and listed.
    func testAddExpense() throws {
        try openLedger()
        try launchEditor("add-expense")
        element("entry-save").tap()
        waitFor(app.staticTexts["The amount field is required."])
        waitFor(app.staticTexts["Category name is required."])
        waitFor(app.staticTexts["A company name or contact first and last name is required."])
        settleAndShoot("editor-errors")

        element("Contact").tap()
        waitFor(element("contact-add"))
        settleAndShoot("editor-contacts")
        // A long list keeps the name off the screen, so it is searched for.
        app.textFields["Search contacts"].tap()
        app.textFields["Search contacts"].typeText("Marcus")
        app.buttons["Marcus Lee"].firstMatch.tap()
        waitForLabel(element("contact-name"), "Marcus Lee")
        XCTAssertFalse(app.staticTexts["A company name or contact first and last name is required."].exists)

        element("Amount").tap()
        element("Amount").typeText("1234.5")
        settleAndShoot("editor-typing")
        element("keyboard-done").tap()
        XCTAssertTrue(element("keyboard-done").waitForNonExistence(timeout: 5))

        element("Category").tap()
        waitFor(element("picker"))
        app.textFields["Search or add new"].tap()
        // A server keeps the category of an earlier run, and then there is nothing to add under that name.
        let category = usesServer ? "Printing \(Int.random(in: 1000...9999))" : "Printing"
        app.textFields["Search or add new"].typeText(category)
        element("picker-add").tap()
        XCTAssertTrue(element("picker").waitForNonExistence(timeout: 5))
        XCTAssertEqual(element("Category").value as? String, category)

        scrollEditor(to: "Labels").tap()
        waitFor(element("picker"))
        app.buttons["Marketing"].firstMatch.tap()
        app.buttons["Travel"].firstMatch.tap()
        element("picker-confirm").tap()
        XCTAssertTrue(element("picker").waitForNonExistence(timeout: 5))
        settleAndShoot("editor-filled")
        element("entry-save").tap()
        waitForToast("Your ledger entry has been saved.")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS '1,234.50'", category))
        waitFor(row.firstMatch)
        XCTAssertEqual(row.count, 1)
    }

    /// Editing starts from what is saved, asks before losing changes and shows the result on the entry.
    func testEditEntry() throws {
        try needsSampleData()
        try openLedger()
        search("northwind")
        waitForLabel(element("ledger-showing"), "Showing 8 entries")
        firstRow.tap()
        waitFor(element("entry-edit"))
        element("entry-edit").tap()
        waitFor(app.staticTexts["Edit Income"])
        waitForLabel(element("contact-name"), "Northwind Traders")
        settleAndShoot("editor-edit")
        replaceText(in: element("Amount"), with: "99")
        tap(element("close"), toOpen: app.staticTexts["Leave without saving?"])
        settleAndShoot("editor-leave")
        element("dialog-button-0").tap()
        scrollEditor(to: "Note")
        let remove = app.buttons["Remove delivery-note.jpeg"]
        for _ in 0..<5 where !remove.isHittable || remove.frame.maxY > element("entry-save").frame.minY - 8 { drag() }
        settleAndShoot("editor-files")
        remove.tap()
        XCTAssertTrue(remove.waitForNonExistence(timeout: 5))
        element("entry-save").tap()
        waitForToast("Your ledger entry has been updated.")
        waitForLabel(element("entry-amount"), "+$99.00")
        XCTAssertTrue(app.buttons["delivery-note.jpeg"].waitForNonExistence(timeout: 5))
    }

    /// Several photos from the library are added at once. The simulator brings some along.
    func testAddPhotos() throws {
        try openLedger()
        try launchEditor("add-expense")
        pickPhotos(2)
        settleAndShoot("editor-photos")
        element("close").tap()
        waitFor(app.staticTexts["Leave without saving?"])
        element("dialog-button-1").tap()
        waitFor(element("ledger-select"))
    }

    /// The end of a long list stays clear of the bar.
    func testEndOfList() throws {
        try needsSampleData()
        try openLedger()
        search("bluebird")
        waitForLabel(element("ledger-showing"), "Showing 16 entries")
        for _ in 0..<4 { app.swipeUp() }
        settleAndShoot("ledger-end")
        XCTAssertLessThan(element("ledger-viewing").frame.maxY, element("tab-add").frame.minY)
    }

    /// Adds an entry with a photo, opens the photo, changes the entry and deletes it. Works on a server too.
    func testWholeRound() throws {
        try openLedger()
        try launchEditor("add-income")
        element("Contact").tap()
        let contact = app.buttons.matching(NSPredicate(format: "identifier MATCHES 'contact-[0-9]+'")).firstMatch
        waitFor(contact, timeout: 20)
        contact.tap()
        element("Amount").tap()
        element("Amount").typeText("4321.09")
        element("keyboard-done").tap()
        element("Category").tap()
        waitFor(element("picker"), timeout: 20)
        let category = "Round \(Int(Date().timeIntervalSince1970))"
        app.textFields["Search or add new"].tap()
        app.textFields["Search or add new"].typeText(category)
        element("picker-add").tap()
        XCTAssertTrue(element("picker").waitForNonExistence(timeout: 15))
        pickPhotos(1)
        settleAndShoot("round-photo")
        element("entry-save").tap()
        waitForToast("Your ledger entry has been saved.", timeout: 40)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", category)).firstMatch
        waitFor(row, timeout: 20)
        row.tap()
        waitForLabel(element("entry-amount"), "+$4,321.09")
        let file = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'entry-file-'")).firstMatch
        waitFor(file, timeout: 20)
        settleAndShoot("round-entry")
        lookAtFile(file, picture: "round-file")
        element("entry-edit").tap()
        waitFor(element("Amount"), timeout: 20)
        replaceText(in: element("Amount"), with: "1234.56")
        element("entry-save").tap()
        waitForToast("Your ledger entry has been updated.", timeout: 20)
        waitForLabel(element("entry-amount"), "+$1,234.56")
        XCTAssertTrue(file.exists, "The file stays")
        element("entry-delete").tap()
        waitFor(element("dialog-button-1"))
        element("dialog-button-1").tap()
        waitForToast("Your ledger entry has been deleted.", timeout: 20)
        XCTAssertTrue(row.waitForNonExistence(timeout: 20))
    }

    /// An account without entries gets a welcome that leads to the editor.
    func testFirstEntry() throws {
        try XCTSkipUnless(usesServer, "The sample account has entries. Needs the local server's empty user.")
        try launch(signedIn: true, extra: ["SKYCLERK_EMAIL": "empty@example.com"])
        waitFor(element("tab-ledger"), timeout: 20)
        element("tab-ledger").tap()
        waitFor(element("first-income"), timeout: 20)
        settleAndShoot("ledger-first")
        element("first-income").tap()
        waitFor(element("entry-save"))
        element("Contact").tap()
        waitFor(app.staticTexts["No contacts yet"], timeout: 20)
        settleAndShoot("editor-no-contacts")
    }

    // MARK: Wide windows

    /// With room for both, a tapped entry sits beside the list. It can cover the list and shrink back, and closing it
    /// gives the list the window back.
    func testListAndEntrySideBySide() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("Needs an iPad, which is wide in landscape.") }
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        for look in ["light", "dark"] {
            try openLedger(extra: ["SKYCLERK_LOOK": look])
            XCTAssertFalse(element("entry-amount").exists, "The list has the window until an entry is tapped")
            settleAndShoot("wide-ledger-alone-\(look)")
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Marcus Lee'")).firstMatch
            row.tap()
            waitForLabel(element("entry-amount"), "\u{2212}$1,200.00")
            XCTAssertTrue(row.isSelected)
            XCTAssertTrue(element("ledger-select").exists, "The list stays")
            settleAndShoot("wide-ledger-\(look)")
            element("entry-edit").tap()
            waitFor(element("entry-save"))
            settleAndShoot("wide-editor-\(look)")
            element("close").tap()
            XCTAssertTrue(element("entry-save").waitForNonExistence(timeout: 5))
            element("pane-size").tap()
            waitForLabel(element("pane-size"), "Shrink")
            XCTAssertFalse(element("ledger-select").isHittable, "The expanded entry covers the list")
            settleAndShoot("wide-entry-expanded-\(look)")
            element("pane-size").tap()
            waitForLabel(element("pane-size"), "Expand")
            XCTAssertTrue(element("ledger-select").isHittable, "Shrinking brings the list back")
            element("pane-close").tap()
            XCTAssertTrue(element("entry-amount").waitForNonExistence(timeout: 5), "Close gives the list the window back")
            XCTAssertFalse(row.isSelected)
            row.tap()
            waitFor(element("entry-amount"))
        }
        element("entry-delete").tap()
        waitFor(element("dialog-button-1"))
        element("dialog-button-1").tap()
        XCTAssertTrue(element("entry-amount").waitForNonExistence(timeout: 10), "A deleted entry leaves no pane")
    }

    // MARK: Steps

    /// Skips a test that counts the sample account's entries, which a server's account does not have.
    private func needsSampleData() throws {
        try XCTSkipIf(usesServer, "Counts the entries of the sample account.")
    }

    private var firstRow: XCUIElement { app.buttons.matching(NSPredicate(format: "identifier MATCHES 'entry-[0-9]+'")).firstMatch }

    /// Starts on the Ledger with its rows loaded.
    private func openLedger(extra: [String: String] = [:]) throws {
        try launch(signedIn: true, extra: extra)
        waitFor(element("tab-ledger"), timeout: 20)
        element("tab-ledger").tap()
        waitFor(firstRow, timeout: 20)
    }

    /// Opens an editor from the Add chooser, or from the sidebar where that has the keys.
    private func launchEditor(_ key: String) throws {
        if element("tab-add").exists { element("tab-add").tap() }
        waitFor(element(key))
        element(key).tap()
        waitFor(element("entry-save"))
    }

    /// Adds photos from the library, which the simulator fills with a few.
    private func pickPhotos(_ count: Int) {
        scrollEditor(to: "files-photos").tap()
        let photos = app.scrollViews.images.matching(NSPredicate(format: "identifier == 'PXGGridLayout-Info'"))
        waitFor(photos.firstMatch, timeout: 20)
        for index in 0..<count { photos.element(boundBy: index).tap() }
        // The picker's own key, not the shell's Add key behind it.
        app.navigationBars.buttons.matching(NSPredicate(format: "label IN {'Add', 'Done', 'Confirm'}")).firstMatch.tap()
        waitFor(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'file-remove-'")).element(boundBy: count - 1), timeout: 20)
        Thread.sleep(forTimeInterval: 2)
    }

    /// Opens a file in the viewer, keeps a picture and closes it again.
    private func lookAtFile(_ file: XCUIElement, picture: String) {
        file.tap()
        let close = element("viewer-close")
        waitFor(close, timeout: 20)
        XCTAssertTrue(element("viewer-save").exists, "The file can be saved from the viewer")
        settleAndShoot(picture)
        // A zoomed page is larger than the screen, and must still leave the keys in reach.
        for _ in 0..<3 { app.buttons["Zoom in"].tap() }
        app.swipeUp()
        XCTAssertTrue(close.isHittable, "The keys stay in reach when the file is zoomed")
        XCTAssertTrue(element("viewer-save").isHittable)
        settleAndShoot("\(picture)-zoomed")
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5))
    }

    /// Waits for a toast. It is gone after two seconds, too soon for a wait that looks once a second.
    private func waitForToast(_ text: String, timeout: TimeInterval = 10, file: StaticString = #filePath, line: UInt = #line) {
        let toast = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'toast' AND label == %@", text)).firstMatch
        XCTAssertTrue(toast.waitForExistence(timeout: timeout), "No toast “\(text)”", file: file, line: line)
    }

    /// Types a search and sends it with the keyboard's key.
    private func search(_ text: String) {
        let field = app.textFields["Search by name"]
        waitFor(field)
        field.tap()
        field.typeText(text + "\n")
    }

    /// Waits until something reads exactly like this.
    private func waitForLabel(_ element: XCUIElement, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let matches = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND label == %@", text), object: element)
        let result = XCTWaiter.wait(for: [matches], timeout: 10)
        XCTAssertEqual(result, .completed, "Expected “\(text)”, found “\(element.exists ? element.label : "nothing")”", file: file, line: line)
    }

    /// Scrolls the form a little.
    private func drag() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
    }

    /// Scrolls the form until a field is clear of the keys.
    @discardableResult
    private func scrollEditor(to identifier: String) -> XCUIElement {
        let target = element(identifier)
        waitFor(target)
        for _ in 0..<5 where !target.isHittable || target.frame.maxY > element("entry-save").frame.minY - 8 { drag() }
        return target
    }

    /// Scrolls down a long list until something below it is on screen.
    @discardableResult
    private func scrollFar(to identifier: String) -> XCUIElement {
        let target = element(identifier)
        for _ in 0..<12 where !target.exists || !target.isHittable { app.swipeUp() }
        return scrollTo(identifier)
    }
}
