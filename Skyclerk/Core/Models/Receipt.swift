//
// Receipt.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A receipt photo sent to Snap!Clerk.
struct Receipt: Decodable, Sendable, Equatable, Identifiable {
    var id: Int
    var createdAt: Date
    var status: String
    var contact: String
    var category: String
    var file: Attachment
    /// The photo itself, only on the row shown while it uploads.
    var localImage: Data?

    enum CodingKeys: String, CodingKey {
        case id, status, contact, category, file
        case createdAt = "created_at"
    }

    /// Creates a receipt directly, for the row shown while uploading, sample data and tests.
    init(id: Int, createdAt: Date, status: String, contact: String, category: String,
         file: Attachment = Attachment(id: 0), localImage: Data? = nil) {
        self.id = id
        self.createdAt = createdAt
        self.status = status
        self.contact = contact
        self.category = category
        self.file = file
        self.localImage = localImage
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        createdAt = try values.value(.createdAt, default: Date())
        status = try values.value(.status, default: "")
        contact = try values.value(.contact, default: "")
        category = try values.value(.category, default: "")
        file = try values.value(.file, default: Attachment(id: 0))
    }
}
