//
// Account.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A set of books. A user can have several.
struct Account: Codable, Sendable, Equatable, Identifiable {
    var id: Int
    var ownerID: Int
    var name: String
    var locale: String
    var currency: String

    enum CodingKeys: String, CodingKey {
        case id, name, locale, currency
        case ownerID = "owner_id"
    }

    /// Creates an account directly, for sample data and tests.
    init(id: Int, ownerID: Int, name: String, locale: String = "en-US", currency: String = "USD") {
        self.id = id
        self.ownerID = ownerID
        self.name = name
        self.locale = locale
        self.currency = currency
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        ownerID = try values.value(.ownerID, default: 0)
        name = try values.value(.name, default: "")
        locale = try values.value(.locale, default: "en-US")
        currency = try values.value(.currency, default: "USD")
    }
}
