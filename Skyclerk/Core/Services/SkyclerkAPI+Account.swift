//
// SkyclerkAPI+Account.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension SkyclerkAPI {
    /// Loads the signed-in user and tells analytics who it is.
    func me() async throws -> User {
        let user = try await client.send(.me())
        tracker.identify(userID: user.id, firstName: user.firstName, lastName: user.lastName, email: user.email)
        return user
    }

    /// Changes the user's name and email.
    func updateProfile(firstName: String, lastName: String, email: String) async throws {
        _ = try await client.send(.updateProfile(
            ProfileRequest(firstName: firstName, lastName: lastName, email: email), accountID: accountID()))
    }

    /// Changes the user's password. The session stays valid.
    func changePassword(current: String, new: String, confirm: String) async throws {
        _ = try await client.send(.changePassword(
            PasswordRequest(current: current, password: new, confirm: confirm), accountID: accountID()))
    }

    /// Loads the active account.
    func account() async throws -> Account {
        try await client.send(.account(accountID: accountID()))
    }

    /// Renames the active account. Loads it first, because the server overwrites every field it is sent.
    func renameAccount(to name: String) async throws -> Account {
        var account = try await account()
        account.name = name
        let saved = try await client.send(.updateAccount(account, accountID: account.id))
        track(.accountUpdate)
        return saved
    }

    /// Deletes the active account and all its data.
    func deleteAccount() async throws {
        _ = try await client.send(.deleteAccount(accountID: accountID()))
        track(.accountDelete)
    }

    /// Loads the active account's subscription.
    func billing() async throws -> Billing {
        try await client.send(.billing(accountID: accountID()))
    }

    /// Tells the server about an App Store subscription. Takes the account explicitly, since a purchase can be
    /// confirmed after the user has switched accounts.
    func reportSubscription(_ plan: SubscriptionPlan, accountID: Int) async throws {
        _ = try await client.send(.reportSubscription(plan, accountID: accountID))
        tracker.track(.subscribed, accountID: accountID)
    }
}
