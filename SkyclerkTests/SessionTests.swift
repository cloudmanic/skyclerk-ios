//
// SessionTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// What is remembered between launches.
@MainActor
struct SessionTests {
    /// A session survives a restart.
    @Test func persists() {
        let tokens = MemoryTokenStore(), defaults = Make.defaults()
        SessionStore(tokens: tokens, defaults: defaults).start(token: "t", userID: 3, email: "e", accountID: 7)
        let restored = SessionStore(tokens: tokens, defaults: defaults)
        #expect(restored.isSignedIn && restored.token == "t" && restored.accountID == 7 && restored.email == "e")
    }

    /// The Keychain survives deleting the app; a token found without a user is thrown away.
    @Test func dropsOrphanedToken() {
        let tokens = MemoryTokenStore()
        tokens.write("old")
        #expect(!SessionStore(tokens: tokens, defaults: Make.defaults()).isSignedIn)
        #expect(tokens.read() == nil)
    }

    /// Clearing leaves nothing behind.
    @Test func clears() {
        let tokens = MemoryTokenStore(), defaults = Make.defaults()
        let session = SessionStore(tokens: tokens, defaults: defaults)
        session.start(token: "t", userID: 3, email: "e", accountID: 7)
        session.clear()
        #expect(!SessionStore(tokens: tokens, defaults: defaults).isSignedIn && tokens.read() == nil && session.accountID == nil)
    }

    /// The real Keychain keeps, replaces and removes a token.
    @Test func keychain() {
        let store = KeychainTokenStore(service: "com.cloudmanic.skyclerk.tests")
        store.write("one")
        store.write("two")
        #expect(store.read() == "two")
        store.write(nil)
        #expect(store.read() == nil)
    }
}
