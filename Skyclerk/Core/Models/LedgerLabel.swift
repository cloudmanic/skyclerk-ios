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

    enum CodingKeys: String, CodingKey {
        case id, name
        case accountID = "account_id"
    }

    /// Creates a label directly.
    init(id: Int, accountID: Int = 0, name: String) {
        self.id = id
        self.accountID = accountID
        self.name = name
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        accountID = try values.value(.accountID, default: 0)
        name = try values.value(.name, default: "")
    }
}
