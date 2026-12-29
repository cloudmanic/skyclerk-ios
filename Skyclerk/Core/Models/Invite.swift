//
// Invite.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Someone who was asked to join the account and has not signed up yet.
struct Invite: Decodable, Sendable, Equatable, Identifiable {
    var id: Int
    var email: String
    var firstName: String
    var lastName: String
    /// The note sent along, as HTML.
    var message: String
    var expiresAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, email, message
        case firstName = "first_name"
        case lastName = "last_name"
        case expiresAt = "expires_at"
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        email = try values.value(.email, default: "")
        firstName = try values.value(.firstName, default: "")
        lastName = try values.value(.lastName, default: "")
        message = try values.value(.message, default: "")
        expiresAt = try values.setDate(.expiresAt)
    }
}

/// Body for inviting someone. The first three are required.
struct InviteRequest: Encodable, Sendable, Equatable {
    var firstName: String
    var lastName: String
    var email: String
    var message: String

    enum CodingKeys: String, CodingKey {
        case email, message
        case firstName = "first_name"
        case lastName = "last_name"
    }
}
