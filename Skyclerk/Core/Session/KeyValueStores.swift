//
// KeyValueStores.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Security

/// Holds the access token. A protocol so tests and sample data never touch the real Keychain.
protocol TokenStore: Sendable {
    /// Returns the saved token.
    func read() -> String?
    /// Saves a token, or removes it when nil.
    func write(_ token: String?)
}

/// Keeps the token in the Keychain, readable after the first unlock so a background upload can finish.
struct KeychainTokenStore: TokenStore {
    var service = "com.cloudmanic.skyclerk"

    private var query: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: "access_token",
        ]
    }

    /// Returns the saved token.
    func read() -> String? {
        var item: CFTypeRef?
        let lookup = query.merging([kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne]) { $1 }
        guard SecItemCopyMatching(lookup as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Replaces the saved token. Deleting first avoids a separate update path.
    func write(_ token: String?) {
        SecItemDelete(query as CFDictionary)
        guard let token else { return }
        let item = query.merging([
            kSecValueData: Data(token.utf8),
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]) { $1 }
        SecItemAdd(item as CFDictionary, nil)
    }
}

/// Forgets everything when the app quits; used by tests and sample data.
final class MemoryTokenStore: TokenStore {
    private let token = Locked<String?>(nil)

    /// Returns the saved token.
    func read() -> String? { token.value }

    /// Replaces the saved token.
    func write(_ token: String?) { self.token.value = token }
}
