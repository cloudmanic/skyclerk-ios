//
// SkyclerkAPI+Account.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension SkyclerkAPI {
    /// Creates a user with their first account, or in the account they were invited to. Starting the session with the
    /// answer is up to AppModel. Security-check tokens work once, so reset the challenge when this throws.
    func register(firstName: String, lastName: String, email: String, password: String, company: String = "",
                  inviteToken: String = "", turnstileToken: String) async throws -> RegisterResponse {
        try await client.send(.register(RegisterRequest(
            first: firstName, last: lastName, email: email, password: password, company: company,
            clientID: AppConfig.clientID, token: inviteToken, turnstileToken: turnstileToken)))
    }

    /// Emails a link to set a new password, which opens in the browser.
    func forgotPassword(email: String) async throws {
        _ = try await client.send(.forgotPassword(email: email))
    }

    /// Sends a message to support. The token has to come from a security check with the action "support_contact" on a
    /// page of skyclerk.com; one from the register screen is refused.
    func contactSupport(name: String, email: String, phone: String = "", message: String, turnstileToken: String) async throws {
        _ = try await client.send(.contactSupport(SupportRequest(
            fullName: name, email: email, phone: phone, message: message, turnstileToken: turnstileToken)))
    }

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

    /// Renames the active account.
    func renameAccount(to name: String) async throws -> Account {
        try await updateAccount { $0.name = name }
    }

    /// Changes the active account's name, owner, or currency and locale. Loads it first, because the server overwrites
    /// every field it is sent. Only the owner may do this. Call `AppModel.accountRenamed(_:)` afterwards.
    func updateAccount(_ change: (inout Account) -> Void) async throws -> Account {
        var account = try await account()
        change(&account)
        // An answer of "saved" is not proof that the change is kept, so it is read back and sent again if needed.
        for _ in 0..<Self.accountSaveTries {
            let saved = try await client.send(.updateAccount(account, accountID: account.id))
            try await Task.sleep(for: Self.accountSavePause)
            guard try await self.account().hasSameSettings(as: saved) else { continue }
            track(.accountUpdate)
            return saved
        }
        throw APIError.server(status: 0, message: "Your changes were not saved. Please try again.", fields: [:])
    }

    /// How often an account is sent before giving up, and how long the server gets before it is read back.
    private static let accountSaveTries = 5
    private static let accountSavePause = Duration.milliseconds(250)

    /// Creates another account under the active account's subscription. Check first that the name is
    /// not empty or in use.
    func createAccount(name: String) async throws -> Account {
        let account = try await client.send(.createAccount(name: name, accountID: accountID()))
        tracker.track(.accountCreate, accountID: account.id)
        return account
    }

    /// Turns an account's star on or off and returns the account as the server now has it. Anyone who can open the
    /// account may do this. Screens call `AppModel.toggleStar(accountID:)`, which also changes the lists.
    func starAccount(id: Int, isStarred: Bool) async throws -> Account {
        let account = try await client.send(.starAccount(isStarred, accountID: id))
        track(.accountStar(accountID: id, isStarred: isStarred))
        return account
    }

    /// Deletes everything in the active account and puts the default categories back. Only the owner may do this.
    func clearAccount() async throws {
        _ = try await client.send(.clearAccount(accountID: accountID()))
        track(.accountClear)
    }

    /// Deletes the active account and all its data. Only the owner may do this. Returns the accounts that are left.
    @discardableResult
    func deleteAccount() async throws -> [Account] {
        let left = try await client.send(.deleteAccount(accountID: accountID()))
        track(.accountDelete)
        return left
    }

    /// Loads the active account's subscription.
    func billing() async throws -> Billing {
        try await client.send(.billing(accountID: accountID()))
    }

    /// Lists the trial and every payment of the active account.
    func billingHistory() async throws -> [BillingInvoice] {
        try await client.send(.billingHistory(accountID: accountID()))
    }

    /// Lists the people who can open the active account.
    func users() async throws -> [User] {
        try await client.send(.users(accountID: accountID()))
    }

    /// Lists the invites that are still open. They end after seven days.
    func invites() async throws -> [Invite] {
        try await client.send(.invites(accountID: accountID()))
    }

    /// Invites someone by email. A person who has a login already is added at once and never shows up as an invite.
    func inviteUser(firstName: String, lastName: String, email: String, message: String = "") async throws {
        _ = try await client.send(.inviteUser(
            InviteRequest(firstName: firstName, lastName: lastName, email: email, message: message), accountID: accountID()))
        track(.userInvite)
    }

    /// Takes a person off the active account. Do not offer it for the signed-in user or the owner.
    func removeUser(id: Int) async throws {
        _ = try await client.send(.removeUser(id: id, accountID: accountID()))
        track(.userDelete)
    }

    /// Withdraws an invite.
    func removeInvite(id: Int) async throws {
        _ = try await client.send(.removeInvite(id: id, accountID: accountID()))
        track(.userInviteDelete)
    }

    /// Tells the server about an App Store subscription. Takes the account explicitly, since a purchase can be
    /// confirmed after the user has switched accounts.
    func reportSubscription(_ plan: SubscriptionPlan, accountID: Int) async throws {
        _ = try await client.send(.reportSubscription(plan, accountID: accountID))
        tracker.track(.subscribed, accountID: accountID)
    }
}
