//
// ReceiptForm.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// What the user has filled in on Upload Receipt.
struct ReceiptForm: Equatable {
    var image: UploadImage?
    var category = ""
    var note = ""
    var labels: [String] = []
    var coordinate: Coordinate?

    /// The chosen labels as the screen lists them.
    var labelText: String { labels.joined(separator: ", ") }

    /// The upload, or nil without a photo, which the server would refuse.
    var upload: ReceiptUpload? {
        image.map { ReceiptUpload(image: $0, note: note, category: category, labels: labels, coordinate: coordinate) }
    }
}
