//
// Attachment.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// An uploaded picture or PDF. Its links stop working after five minutes, so reload the entry before opening one.
struct Attachment: Decodable, Sendable, Equatable, Identifiable, Hashable {
    var id: Int
    var name: String
    var contentType: String
    /// Bytes.
    var size: Int
    var url: URL?
    var thumbnailURL: URL?

    var isPDF: Bool { contentType == "application/pdf" }

    enum CodingKeys: String, CodingKey {
        case id, name, size, url
        case contentType = "type"
        case thumbnailURL = "thumb_600_by_600_url"
    }

    /// Creates an attachment directly, for local previews, sample data and tests.
    init(id: Int, name: String = "", contentType: String = "image/jpeg", size: Int = 0,
         url: URL? = nil, thumbnailURL: URL? = nil) {
        self.id = id
        self.name = name
        self.contentType = contentType
        self.size = size
        self.url = url
        self.thumbnailURL = thumbnailURL
    }

    /// Reads links as text first, because an empty string is not a valid URL.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.value(.id, default: 0)
        name = try values.value(.name, default: "")
        contentType = try values.value(.contentType, default: "")
        size = try values.value(.size, default: 0)
        url = URL(string: try values.value(.url, default: ""))
        thumbnailURL = URL(string: try values.value(.thumbnailURL, default: ""))
    }
}
