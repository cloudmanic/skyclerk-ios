//
// ReceiptForm.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// What the user has filled in on the snap sheet. Only the picture or PDF is needed.
struct ReceiptForm: Equatable {
    var file: UploadFile?
    /// The category's name, or empty.
    var category = ""
    var note = ""
    /// Label names.
    var labels: [String] = []
    var coordinate: Coordinate?

    /// The chosen labels as the screen lists them.
    var labelText: String { labels.joined(separator: ", ") }

    /// The upload, or nil without a file, which the server would refuse.
    var upload: ReceiptUpload? {
        file.map {
            ReceiptUpload(file: $0, note: note.trimmingCharacters(in: .whitespacesAndNewlines), category: category,
                          labels: labels, coordinate: coordinate)
        }
    }
}
