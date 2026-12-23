//
// ProfileRequests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Body for changing the user's profile.
struct ProfileRequest: Encodable, Sendable, Equatable {
    var firstName: String
    var lastName: String
    var email: String

    enum CodingKeys: String, CodingKey {
        case email
        case firstName = "first_name"
        case lastName = "last_name"
    }
}

/// Body for changing the password.
struct PasswordRequest: Encodable, Sendable, Equatable {
    var current: String
    var password: String
    var confirm: String
}
