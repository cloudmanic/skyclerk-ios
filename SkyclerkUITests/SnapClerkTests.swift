//
// SnapClerkTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Snap!Clerk: the list, a receipt, and sending one in.
final class SnapClerkTests: SkyclerkUITestCase {
    /// Pending and rejected receipts open themselves, a processed one opens its entry.
    func testListAndReceipts() throws {
        try XCTSkipIf(usesServer, "Only the sample data has processed and rejected receipts.")
        try launch(signedIn: true, extra: ["SKYCLERK_SCREEN": "snapclerk"])
        waitFor(row("Being read"))
        attachScreenshot("snapclerk-list")
        row("Being read").tap()
        waitFor(element("receipt-picture"))
        XCTAssertFalse(element("receipt-snap-again").exists)
        attachScreenshot("receipt-pending")
        element("receipt-picture").tap()
        waitFor(element("viewer-close"))
        app.buttons["Zoom in"].tap()
        settleAndShoot("receipt-viewer")
        element("viewer-close").tap()
        waitFor(element("back"))
        element("back").tap()

        row("Could not be filed").tap()
        waitFor(element("receipt-snap-again"))
        settleAndShoot("receipt-rejected")
        element("back").tap()

        waitFor(row("Office Depot"))
        row("Office Depot").tap()
        waitFor(element("back"))
        XCTAssertFalse(element("receipt-picture").waitForExistence(timeout: 2), "A processed receipt opens its ledger entry")
    }

    /// The camera opens and can be left again; the simulator's never delivers a photo. Without a camera the sheet says what to do instead.
    func testCamera() throws {
        try launch(signedIn: true, extra: ["SKYCLERK_SCREEN": "snap-receipt"])
        waitFor(element("receipt-from-camera"))
        attachScreenshot("snap-choices")
        element("receipt-from-camera").tap()

        // Not every simulator has a camera, and one that does asks for permission first.
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        if allow.waitForExistence(timeout: 4) { allow.tap() }
        let shutter = app.buttons["PhotoCapture"]
        guard shutter.waitForExistence(timeout: 10) else {
            answerAlert("No camera here", "This device has no camera to use. Choose a photo or a file instead.")
            return
        }
        settleAndShoot("snap-camera")
        app.buttons["DismissButton"].firstMatch.tap()
        XCTAssertTrue(shutter.waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("receipt-from-library").exists)
    }

    /// The Files app opens and can be left again.
    func testFilePicker() throws {
        try launch(signedIn: true, extra: ["SKYCLERK_SCREEN": "snap-receipt"])
        waitFor(element("receipt-from-file"))
        element("receipt-from-file").tap()
        let cancel = app.buttons["Cancel"].firstMatch
        waitFor(cancel, timeout: 20)
        settleAndShoot("snap-files")
        cancel.tap()
        waitFor(element("receipt-from-file"))
    }

    /// A photo goes out with its category, label and note, and shows up in the list as pending.
    func testSendPhoto() async throws {
        let user = try await launchAsNewUser()
        waitFor(element("tab-snapClerk"), timeout: 20)
        element("tab-snapClerk").tap()
        if usesServer {
            waitFor(element("snapclerk-welcome"))
            attachScreenshot("snapclerk-welcome")
        }
        element("snapclerk-snap").tap()
        waitFor(element("receipt-from-library"))
        allowLocation()
        element("receipt-from-library").tap()
        choosePhoto()
        waitFor(element("receipt-preview"), timeout: 30)
        attachScreenshot("snap-details")

        let category = usesServer ? "Advertising" : "Office Supplies"
        element("Category").tap()
        waitFor(element("picker"))
        app.buttons[category].firstMatch.tap()
        XCTAssertTrue(element("picker").waitForNonExistence(timeout: 5))
        XCTAssertEqual(element("Category").value as? String, category)

        element("Labels").tap()
        waitFor(element("picker"))
        app.textFields.firstMatch.tap()
        app.textFields.firstMatch.typeText("Workshop")
        element("picker-add").tap()
        waitFor(element("picker-confirm"))
        element("picker-confirm").tap()
        XCTAssertTrue(element("picker").waitForNonExistence(timeout: 5))
        XCTAssertEqual(element("Labels").value as? String, "Workshop")

        fillNote("Screws and sandpaper")
        settleAndShoot("snap-details-filled")
        element("receipt-send").tap()
        XCTAssertTrue(element("receipt-send").waitForNonExistence(timeout: 5))
        waitFor(app.buttons.matching(NSPredicate(format: "identifier MATCHES 'receipt-[0-9]+' AND label CONTAINS 'Workshop'")).firstMatch, timeout: 30)
        settleAndShoot("snapclerk-sent")

        guard let user else { return }
        let usage = try await user.get("snapclerk/usage")
        XCTAssertEqual(usage["count"] as? Int, 1)
    }

    /// The list and the chosen receipt stand side by side on a wide window.
    func testWide() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("Needs an iPad, which is wide in landscape.") }
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        for look in ["light", "dark"] {
            try launch(signedIn: true, extra: ["SKYCLERK_SCREEN": "snapclerk", "SKYCLERK_LOOK": look])
            waitFor(row("Being read"))
            waitFor(element("receipt-picture"))
            settleAndShoot("wide-snapclerk-\(look)")
            row("Office Depot").tap()
            waitFor(element("receipt-open-entry"))
            waitFor(element("receipt-picture"))
            settleAndShoot("wide-snapclerk-processed-\(look)")
            element("snap-receipt").tap()
            waitFor(element("receipt-from-camera"))
            settleAndShoot("wide-snap-\(look)")
        }
    }

    /// A row of the list by its first line.
    private func row(_ title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier MATCHES 'receipt-[0-9]+' AND label BEGINSWITH %@", title)).firstMatch
    }

    /// Picks the first photo of the simulator's library.
    private func choosePhoto() {
        let photo = app.images.matching(NSPredicate(format: "identifier BEGINSWITH 'PXGGridLayout'")).firstMatch
        waitFor(photo, timeout: 30)
        photo.tap()
        XCTAssertTrue(photo.waitForNonExistence(timeout: 30))
    }

    /// Types the note and puts the keyboard away again.
    private func fillNote(_ text: String) {
        let note = element("Note")
        for _ in 0..<4 where note.frame.maxY > element("receipt-send").frame.minY { app.swipeUp(velocity: .slow) }
        note.tap()
        note.typeText(text)
    }

    /// Answers iOS's question about the location, which only a run against a server asks.
    private func allowLocation() {
        guard usesServer else { return }
        let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"].firstMatch
        if allow.waitForExistence(timeout: 5) { allow.tap() }
    }
}
