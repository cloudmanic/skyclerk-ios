//
// ReceiptFormTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
import UIKit
@testable import Skyclerk

/// What the snap sheet sends.
struct ReceiptFormTests {
    /// Without a file there is nothing to send.
    @Test func needsAFile() {
        #expect(ReceiptForm(category: "Meals", note: "Hi").upload == nil)
    }

    /// A photo goes out with everything that was filled in.
    @Test func photo() throws {
        let photo = UploadImage(jpeg: Data([0xFF, 0xD8, 0xFF]), takenAt: Date(timeIntervalSince1970: 1))
        let form = ReceiptForm(file: UploadFile(photo), category: "Meals", note: " Hi \n", labels: ["A", "B"],
                               coordinate: Coordinate(latitude: 1, longitude: 2))
        let upload = try #require(form.upload)
        #expect(form.labelText == "A, B")
        #expect(upload.file.contentType == "image/jpeg" && upload.file.name == "sc-mobile-1000.jpeg")
        #expect(upload.note == "Hi" && upload.category == "Meals" && upload.labels == ["A", "B"])
        #expect(upload.coordinate == Coordinate(latitude: 1, longitude: 2))
    }

    /// A PDF is sent as it is, under its own name, and everything else is optional.
    @Test func pdf() throws {
        let form = ReceiptForm(file: try UploadFile(data: Data("%PDF-1.4".utf8), name: "invoice.pdf"))
        let upload = try #require(form.upload)
        #expect(upload.file.isPDF && upload.file.name == "invoice.pdf")
        #expect(upload.note.isEmpty && upload.category.isEmpty && upload.labels.isEmpty && upload.coordinate == nil)
    }
}
