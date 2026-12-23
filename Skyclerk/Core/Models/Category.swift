//
// Category.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// An income or expense category.
struct Category: Decodable, Sendable, Equatable, Identifiable, Hashable {
    var id: Int
    var name: String
    var kind: EntryKind

    enum CodingKeys: String, CodingKey {
        case id, name
        case kind = "type"
    }

    /// Creates a category directly. An id of 0 means the server should find or create it by name.
    init(id: Int, name: String, kind: EntryKind) {
        self.id = id
        self.name = name
        self.kind = kind
    }

    /// Reads either spelling of the type.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.value(.id, default: 0)
        name = try values.value(.name, default: "")
        kind = EntryKind(serverType: try values.value(.kind, default: ""))
    }
}
