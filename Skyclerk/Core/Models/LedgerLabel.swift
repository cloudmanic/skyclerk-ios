//
// LedgerLabel.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A label on ledger entries. Not called Label because SwiftUI has one.
struct LedgerLabel: Codable, Sendable, Equatable, Identifiable, Hashable {
    var id: Int
    var accountID: Int
    var name: String
    /// How many entries carry it. Only the label list fills this in.
    var count: Int

    enum CodingKeys: String, CodingKey {
        case id, name, count
        case accountID = "account_id"
    }

    /// Creates a label directly.
    init(id: Int, accountID: Int = 0, name: String, count: Int = 0) {
        self.id = id
        self.accountID = accountID
        self.name = name
        self.count = count
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        accountID = try values.value(.accountID, default: 0)
        name = try values.value(.name, default: "")
        count = try values.value(.count, default: 0)
    }

    /// Leaves the count out, because the server works it out itself.
    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(accountID, forKey: .accountID)
        try values.encode(name, forKey: .name)
    }
}
