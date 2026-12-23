//
// UploadReceiptTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// Sending a receipt to Snap!Clerk.
final class UploadReceiptTests: EntryUITestCase {
    /// Photo, category, labels and note all arrive at the server.
    func testUploadWithEverything() async throws {
        let server = try await freshUser()
        for name in ["Client Work", "Home Office", "Tax Deductible"] { try await server?.addLabel(name) }
        open("upload-receipt", as: server)
        waitFor(element("receipt-labels"))
        attachScreenshot("Upload receipt empty")
        app.buttons["Add receipt"].tap()
        choosePhoto()
        waitFor(element("receipt-photo"))
        let category = usesServer ? "Commissions & Fees" : "Supplies"
        pick([category], from: "Categories", screenshot: "Receipt categories alert")
        waitForValue(category, of: "Category (optional)")
        type("Screws and sandpaper", into: "Note (optional)")
        pick(["Client Work", "Tax Deductible"], from: "receipt-labels", screenshot: "Receipt labels alert")
        XCTAssertEqual(element("receipt-label-names").label, "Client Work, Tax Deductible")
        attachScreenshot("Upload receipt filled")
        scrollTo("submit").tap()
        waitForHome()

        guard let server else { return }
        var rows = try await server.rows("snapclerk")
        for _ in 0..<20 where rows.isEmpty {
            try await Task.sleep(for: .milliseconds(500))
            rows = try await server.rows("snapclerk")
        }
        let receipt = try XCTUnwrap(rows.first)
        XCTAssertEqual(receipt["category"] as? String, category)
        XCTAssertEqual(receipt["labels"] as? String, "Client Work, Tax Deductible")
        XCTAssertEqual(receipt["note"] as? String, "Screws and sandpaper")
        XCTAssertEqual(receipt["status"] as? String, "Pending")
    }

    /// Without a photo there is nothing to send. Without labels the label button is missing.
    func testNoPhotoAndNoLabels() async throws {
        let server = try await freshUser()
        open("upload-receipt", as: server)
        element("submit").tap()
        waitFor(app.staticTexts["Please add a photo of your receipt."])
        closeAlert("OK")
        if server != nil { XCTAssertFalse(element("receipt-labels").exists) }
        element("back").tap()
        waitFor(element("tab-Settings"))
    }
}
