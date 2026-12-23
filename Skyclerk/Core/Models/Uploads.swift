//
// Uploads.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A photo ready to send: an upright JPEG no wider than 1200 pixels.
struct UploadImage: Sendable, Equatable {
    var jpeg: Data
    var name: String

    /// Names the file the way the hybrid does, which the back office recognizes as coming from the phone.
    init(jpeg: Data, takenAt: Date = Date()) {
        self.jpeg = jpeg
        name = "sc-mobile-\(Int(takenAt.timeIntervalSince1970 * 1000)).jpeg"
    }

    /// The multipart part. The server only accepts a field called "file".
    var formFile: MultipartForm.File {
        MultipartForm.File(field: "file", name: name, contentType: "image/jpeg", data: jpeg)
    }
}

/// Everything the Upload Receipt screen collects.
struct ReceiptUpload: Sendable, Equatable {
    var image: UploadImage
    var note: String
    var category: String
    var labels: [String]
    var coordinate: Coordinate?
}
