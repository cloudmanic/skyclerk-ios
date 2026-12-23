//
// SessionStore.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// The four values that make up a session: token, user, account and email.
@MainActor
@Observable
final class SessionStore {
    private enum Key {
        static let userID = "user_id"
        static let accountID = "account_id"
        static let email = "user_email"
    }

    private(set) var token: String?
    private(set) var userID: Int?
    private(set) var accountID: Int?
    private(set) var email: String?

    @ObservationIgnored private let tokens: any TokenStore
    @ObservationIgnored private let defaults: UserDefaults

    /// Signed in means both a token and a user, the same test the hybrid's route guard uses.
    var isSignedIn: Bool { token != nil && userID != nil }

    /// Restores the last session.
    init(tokens: any TokenStore, defaults: UserDefaults) {
        self.tokens = tokens
        self.defaults = defaults
        userID = defaults.object(forKey: Key.userID) as? Int
        accountID = defaults.object(forKey: Key.accountID) as? Int
        email = defaults.string(forKey: Key.email)
        if userID == nil {
            // The Keychain outlives the app, so a token without a user is left over from a deleted install.
            tokens.write(nil)
        } else {
            token = tokens.read()
        }
    }

    /// Starts a session. The account is unknown until the user has been loaded.
    func start(token: String, userID: Int, email: String, accountID: Int?) {
        tokens.write(token)
        defaults.set(userID, forKey: Key.userID)
        defaults.set(email, forKey: Key.email)
        self.token = token
        self.userID = userID
        self.email = email
        if let accountID { select(accountID: accountID) }
    }

    /// Makes an account the active one, also after a restart.
    func select(accountID: Int) {
        defaults.set(accountID, forKey: Key.accountID)
        self.accountID = accountID
    }

    /// Forgets the session. Only local: the hybrid never tells the server either.
    func clear() {
        tokens.write(nil)
        [Key.userID, Key.accountID, Key.email].forEach(defaults.removeObject)
        token = nil
        userID = nil
        accountID = nil
        email = nil
    }
}
