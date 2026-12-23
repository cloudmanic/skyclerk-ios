//
// User.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The signed-in person and the accounts they can open.
struct User: Decodable, Sendable, Equatable {
    var id: Int
    var email: String
    var firstName: String
    var lastName: String
    var accounts: [Account]

    enum CodingKeys: String, CodingKey {
        case id, email, accounts
        case firstName = "first_name"
        case lastName = "last_name"
    }

    /// Creates a user directly, for sample data and tests.
    init(id: Int, email: String, firstName: String, lastName: String, accounts: [Account]) {
        self.id = id
        self.email = email
        self.firstName = firstName
        self.lastName = lastName
        self.accounts = accounts
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        email = try values.value(.email, default: "")
        firstName = try values.value(.firstName, default: "")
        lastName = try values.value(.lastName, default: "")
        accounts = try values.value(.accounts, default: [])
    }
}
