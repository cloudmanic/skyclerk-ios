//
// EntryScreenTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// The small decisions behind the entry, label and receipt forms.
@MainActor
struct EntryScreenTests {
    /// A receipt needs a photo; everything else is optional.
    @Test func receiptForm() throws {
        var form = ReceiptForm()
        form.labels = ["A", "B"]
        form.note = "Hi"
        #expect(form.upload == nil && form.labelText == "A, B")
        form.image = UploadImage(jpeg: Data("JPEG".utf8), takenAt: Date(timeIntervalSince1970: 1))
        let upload = try #require(form.upload)
        #expect(upload.labels == ["A", "B"] && upload.note == "Hi" && upload.category.isEmpty && upload.coordinate == nil)
    }
}
