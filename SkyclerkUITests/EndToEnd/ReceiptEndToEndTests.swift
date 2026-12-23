//
// ReceiptEndToEndTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Snap!Clerk from Home: the upload row, uploads in the background, long lists and refreshing.
final class ReceiptEndToEndTests: EndToEndTestCase {
    /// Without receipts there is a way to start, and the upload screen explains itself.
    func testOnboarding() async throws {
        try openHome(as: try await requiredUser())
        element("tab-Snap!Clerk").tap()
        waitFor(element("get-started"))
        XCTAssertTrue(isYellow(try color(of: scrollTo("get-started"), x: 12, y: 38)))
        element("get-started").tap()
        waitFor(app.staticTexts["Just snap a photo of your receipt and we'll pull out the details."])
        XCTAssertTrue(app.staticTexts["The receipt will be added to your ledger."].exists)
        allowLocation()
        element("back").tap()
        waitFor(element("get-started"))
        XCTAssertTrue(element("tab-Snap!Clerk").isSelected)
    }

    /// The row says "Uploading..." until the server has the receipt, then shows the server's own.
    func testUploadRow() async throws {
        let user = try await requiredUser(), proxy = try await makeProxy()
        proxy.rules.withLock { $0.delays["POST snapclerk"] = 8 }
        try openHome(as: user, through: proxy)
        openUpload()
        app.buttons["Categories"].firstMatch.tap()
        let alert = element("alert")
        waitFor(alert.buttons["Commissions & Fees"])
        XCTAssertFalse(alert.buttons["Cancel"].exists)
        let income = Set(try await user.rows("categories").filter { $0["type"] as? String == "income" }.compactMap { $0["name"] as? String })
        XCTAssertTrue(income.isDisjoint(with: alert.buttons.allElementsBoundByIndex.map(\.label)))
        alert.buttons["Commissions & Fees"].tap()
        closeAlert("Select")
        scrollTo("submit").tap()

        expectToast("Uploading receipt... (You can close the app)")
        let uploading = receipt(containing: "Uploading...")
        waitFor(uploading)
        XCTAssertTrue(uploading.label.contains("Pending"))
        attachScreenshot("e2e-receipt-uploading")
        XCTAssertTrue(isYellow(try color(inRow: uploading, x: -80)))
        let picture = try color(inRow: uploading, x: 36)
        XCTAssertLessThan(min(picture.red, picture.green, picture.blue), 240, "The photo itself is the thumbnail")

        XCTAssertTrue(uploading.waitForNonExistence(timeout: 30))
        let saved = try await user.rows("snapclerk")
        XCTAssertEqual(saved.count, 1)
        waitFor(element("receipt-\(try XCTUnwrap(saved.first?["id"] as? Int))"))
        XCTAssertTrue(receipt(containing: "Commissions & Fees").exists)
    }

    /// Leaving the app right after submitting does not lose the receipt.
    func testUploadFinishesInBackground() async throws {
        let user = try await requiredUser(), proxy = try await makeProxy()
        proxy.rules.withLock { $0.delays["POST snapclerk"] = 6 }
        try openHome(as: user, through: proxy)
        openUpload()
        scrollTo("submit").tap()
        XCUIDevice.shared.press(.home)
        var saved = try await user.rows("snapclerk")
        XCTAssertTrue(saved.isEmpty, "The upload must still be running when the app leaves")
        for _ in 0..<40 where saved.isEmpty {
            try await Task.sleep(for: .milliseconds(500))
            saved = try await user.rows("snapclerk")
        }
        XCTAssertNotEqual(app.state, .runningForeground)
        XCTAssertEqual(saved.count, 1)
        app.activate()
        waitFor(element("receipt-\(try XCTUnwrap(saved.first?["id"] as? Int))"))
        XCTAssertFalse(receipt(containing: "Uploading...").exists)
    }

    /// The hundred newest come first, the rest on request, and pulling down brings in new ones.
    func testLoadMoreAndRefresh() async throws {
        let user = try await requiredUser()
        try await user.addReceipts(103, category: "Batch")
        try openHome(as: user)
        element("tab-Snap!Clerk").tap()
        waitFor(receipt(containing: "Batch 103"))
        try await user.addReceipts(1, category: "Fresh")
        pullDown()
        waitFor(app.staticTexts["Refreshing..."], timeout: 3)
        waitFor(receipt(containing: "Fresh 1"))
        XCTAssertTrue(app.staticTexts["Refreshing..."].waitForNonExistence(timeout: 5))

        let more = element("load-more")
        for _ in 0..<30 where !(more.exists && more.isHittable && more.frame.maxY < element("footer-logo").frame.minY - 8) {
            app.swipeUp(velocity: .fast)
        }
        XCTAssertFalse(receipt(containing: "Batch 1,").exists)
        more.tap()
        XCTAssertTrue(more.waitForNonExistence(timeout: 5))
        for _ in 0..<5 where !receipt(containing: "Batch 1,").exists { app.swipeUp() }
        waitFor(receipt(containing: "Batch 1,"))
    }

    /// Waiting is yellow, refused is red and anything else green. Nobody reviews receipts on the test server.
    func testStatusColors() throws {
        try openSample()
        element("tab-Snap!Clerk").tap()
        waitFor(element("receipt-1"))
        XCTAssertTrue(isYellow(try color(inRow: receipt(containing: "Pending"), x: -80)))
        XCTAssertTrue(isRed(try color(inRow: receipt(containing: "Rejected"), x: -80)))
        XCTAssertTrue(isGreen(try color(inRow: receipt(containing: "Processed"), x: -80)))
    }

    /// Goes to the upload screen the way a user does and picks a photo.
    private func openUpload() {
        element("tab-Snap!Clerk").tap()
        app.buttons["Upload New Receipt"].tap()
        waitFor(app.buttons["Add receipt"])
        allowLocation()
        app.buttons["Add receipt"].tap()
        choosePhoto()
        waitFor(element("receipt-photo"))
    }

    /// A row of the list by something it says.
    private func receipt(containing text: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'receipt-' AND label CONTAINS %@", text)).firstMatch
    }
}
