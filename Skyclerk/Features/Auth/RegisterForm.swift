//
// RegisterForm.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// What the user typed on the register screen, and what is wrong with it.
struct RegisterForm: Equatable {
    /// The fields that can hold a problem.
    enum Field: Equatable {
        case firstName
        case lastName
        case email
        case password
        case confirmation
    }

    /// The server refuses shorter passwords.
    static let minPasswordLength = 6

    var firstName = ""
    var lastName = ""
    var email = ""
    var password = ""
    var confirmation = ""
    /// Names the first account. The server makes up a name from the first name without it.
    var company = ""

    /// The first problem, from top to bottom, and the field it belongs to.
    var problem: (field: Field, message: String)? {
        if firstName.withoutEdgeSpaces.isEmpty { return (.firstName, "Please provide your first name.") }
        if lastName.withoutEdgeSpaces.isEmpty { return (.lastName, "Please provide your last name.") }
        if email.withoutEdgeSpaces.isEmpty { return (.email, "Please provide an email.") }
        if password.count < Self.minPasswordLength {
            return (.password, "Your password needs at least \(Self.minPasswordLength) characters.")
        }
        if password != confirmation { return (.confirmation, "Your passwords did not match each other.") }
        return nil
    }

    /// What the server calls the account when no company name is given.
    var defaultCompany: String { firstName.withoutEdgeSpaces.isEmpty ? "" : "\(firstName.withoutEdgeSpaces)'s Skyclerk" }
}

extension String {
    /// The text without spaces and line breaks around it, which autofill likes to add.
    var withoutEdgeSpaces: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
