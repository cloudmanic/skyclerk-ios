//
// AuthMessages.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Body of the login call.
struct LoginRequest: Encodable, Sendable {
    var username: String
    var password: String
    var clientID: String
    var grantType = "password"

    enum CodingKeys: String, CodingKey {
        case username, password
        case clientID = "client_id"
        case grantType = "grant_type"
    }
}

/// Answer to a login.
struct LoginResponse: Decodable, Sendable, Equatable {
    var accessToken: String
    var userID: Int

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case userID = "user_id"
    }
}

/// Body of the registration call.
struct RegisterRequest: Encodable, Sendable, Equatable {
    var first: String
    var last: String
    var email: String
    var password: String
    /// Names the first account. Without it the server uses the first name.
    var company = ""
    var clientID: String
    /// The invite token from the invitation link. Invited people join an account instead of getting a new one.
    var token = ""
    var turnstileToken: String

    enum CodingKeys: String, CodingKey {
        case first, last, email, password, company, token
        case clientID = "client_id"
        case turnstileToken = "turnstile_token"
    }

    /// Splits a full name. Only two words are taken as first and last; the server needs a last name, so others get "Unknown".
    static func split(name: String) -> (first: String, last: String) {
        let parts = name.components(separatedBy: " ")
        return parts.count == 2 ? (parts[0], parts[1]) : (name, "Unknown")
    }
}

/// Answer to a registration.
struct RegisterResponse: Decodable, Sendable, Equatable {
    var accessToken: String
    var userID: Int
    var accountID: Int

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case userID = "user_id"
        case accountID = "account_id"
    }
}

/// Public settings for the register screen.
struct RegistrationConfig: Decodable, Sendable, Equatable {
    var siteKey: String

    enum CodingKeys: String, CodingKey { case siteKey = "site_key" }
}

/// Answer to a ping: "ok", "delinquent", "expired" or "logout".
struct PingResponse: Decodable, Sendable, Equatable {
    var status: String
}

/// Body for asking for a link to set a new password.
struct ForgotPasswordRequest: Encodable, Sendable, Equatable {
    var email: String
}

/// Body for a message to support. Its security check is separate from the one for registration.
struct SupportRequest: Encodable, Sendable, Equatable {
    var fullName: String
    var email: String
    var phone = ""
    var message: String
    var turnstileToken: String

    enum CodingKeys: String, CodingKey {
        case fullName, email, phone, message
        case turnstileToken = "turnstile_token"
    }
}
