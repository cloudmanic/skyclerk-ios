//
// UsersModel.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The people who can open an account, and those who were asked to.
struct AccountPeople: Equatable, Sendable {
    var users: [User]
    var invites: [Invite]

    /// Loads both lists of the active account.
    @MainActor static func load(_ api: SkyclerkAPI) async throws -> AccountPeople {
        async let users = api.users()
        async let invites = api.invites()
        return try await AccountPeople(users: users, invites: invites)
    }

    /// Whether to offer removing a person. The server would also remove the owner or the person asking, which would
    /// lock them out of the account.
    static func canRemove(_ user: User, me: Int?, owner: Int?) -> Bool {
        guard let me, let owner else { return false }
        return user.id != me && user.id != owner
    }
}

/// An invitation while it is being written.
struct InviteForm: Equatable {
    /// The fields that can have a problem.
    enum Field { case firstName, lastName, email }

    var firstName = ""
    var lastName = ""
    var email = ""
    var message = ""

    /// What is wrong with a field, or nil.
    func problem(_ field: Field) -> String? {
        switch field {
        case .firstName: firstName.trimmed.isEmpty ? "First name field is required." : nil
        case .lastName: lastName.trimmed.isEmpty ? "Last name field is required." : nil
        case .email: email.trimmed.isEmpty ? "Email field is required." : FormCheck.isEmail(email.trimmed) ? nil : "Email address is not valid."
        }
    }

    var isValid: Bool { [.firstName, .lastName, .email].allSatisfy { problem($0) == nil } }

    /// Sends the invitation.
    @MainActor func send(_ api: SkyclerkAPI) async throws {
        try await api.inviteUser(firstName: firstName.trimmed, lastName: lastName.trimmed, email: email.trimmed, message: message.trimmed)
    }
}
