//
// Contact.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A company or person money moves to or from.
struct Contact: Decodable, Sendable, Equatable, Identifiable, Hashable {
    var id: Int
    var name: String
    var firstName: String
    var lastName: String
    var email: String

    /// The company name, or the person's name when there is none.
    var displayName: String { name.isEmpty ? personName : name }

    /// "First Last", without stray spaces when a part is missing.
    var personName: String { [firstName, lastName].filter { !$0.isEmpty }.joined(separator: " ") }

    enum CodingKeys: String, CodingKey {
        case id, name, email
        case firstName = "first_name"
        case lastName = "last_name"
    }

    /// Creates a contact directly. An id of 0 means the server should find or create it by name.
    init(id: Int, name: String, firstName: String = "", lastName: String = "", email: String = "") {
        self.id = id
        self.name = name
        self.firstName = firstName
        self.lastName = lastName
        self.email = email
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.value(.id, default: 0)
        name = try values.value(.name, default: "")
        firstName = try values.value(.firstName, default: "")
        lastName = try values.value(.lastName, default: "")
        email = try values.value(.email, default: "")
    }
}
