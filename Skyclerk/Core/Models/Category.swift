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
    /// How many entries use it. Only the category list fills this in, and an income and an expense category with the
    /// same name both carry the sum of the two.
    var count: Int

    enum CodingKeys: String, CodingKey {
        case id, name, count
        case kind = "type"
    }

    /// Creates a category directly. An id of 0 means the server should find or create it by name.
    init(id: Int, name: String, kind: EntryKind, count: Int = 0) {
        self.id = id
        self.name = name
        self.kind = kind
        self.count = count
    }

    /// Reads either spelling of the type.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.value(.id, default: 0)
        name = try values.value(.name, default: "")
        kind = EntryKind(serverType: try values.value(.kind, default: ""))
        count = try values.value(.count, default: 0)
    }
}
