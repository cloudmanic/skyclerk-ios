//
// SettingsForms.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The user's name and email while they are being edited.
struct ProfileForm: Equatable {
    /// The fields in order.
    enum Field { case firstName, lastName, email }

    var firstName = ""
    var lastName = ""
    var email = ""

    /// Starts with what is saved.
    init(_ user: User?) {
        firstName = user?.firstName ?? ""
        lastName = user?.lastName ?? ""
        email = user?.email ?? ""
    }

    /// What is wrong with a field, or nil.
    func problem(_ field: Field) -> String? {
        switch field {
        case .firstName: firstName.trimmed.isEmpty ? "First name field is required." : nil
        case .lastName: lastName.trimmed.isEmpty ? "Last name field is required." : nil
        case .email:
            email.trimmed.isEmpty ? "Email field is required." : FormCheck.isEmail(email.trimmed) ? nil : "Email address is not a valid format."
        }
    }

    var isValid: Bool { [.firstName, .lastName, .email].allSatisfy { problem($0) == nil } }

    /// Saves the form and shows the new name everywhere.
    @MainActor func save(_ app: AppModel) async throws {
        let (first, last, email) = (firstName.trimmed, lastName.trimmed, email.trimmed)
        try await app.api.updateProfile(firstName: first, lastName: last, email: email)
        guard var user = app.user else { return }
        (user.firstName, user.lastName, user.email) = (first, last, email)
        app.setUser(user)
    }
}

/// A change of password while it is being typed.
struct PasswordForm: Equatable {
    /// The fields in order.
    enum Field { case current, new, confirm }

    /// The server's minimum.
    static let minimumLength = 6
    static let incomplete = "Please fill out all fields."

    var current = ""
    var new = ""
    var confirm = ""

    /// What is wrong with a field, or nil.
    func problem(_ field: Field) -> String? {
        switch field {
        case .current: current.isEmpty ? Self.incomplete : nil
        case .new: new.isEmpty ? Self.incomplete : new.count < Self.minimumLength ? "Please use at least \(Self.minimumLength) characters." : nil
        case .confirm: confirm.isEmpty ? Self.incomplete : confirm != new ? "Passwords did not match." : nil
        }
    }

    var isValid: Bool { [.current, .new, .confirm].allSatisfy { problem($0) == nil } }
}
