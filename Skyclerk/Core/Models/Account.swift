//
// Account.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A set of books. A user can have several.
struct Account: Codable, Sendable, Equatable, Identifiable {
    var id: Int
    var ownerID: Int
    var name: String
    var locale: String
    var currency: String
    /// Starred accounts come first in every list. Everyone who can open the account sees the same star.
    var isStarred: Bool

    enum CodingKeys: String, CodingKey {
        case id, name, locale, currency
        case ownerID = "owner_id"
        case isStarred = "starred"
    }

    /// Creates an account directly, for sample data and tests.
    init(id: Int, ownerID: Int, name: String, locale: String = "en-US", currency: String = "USD", isStarred: Bool = false) {
        self.id = id
        self.ownerID = ownerID
        self.name = name
        self.locale = locale
        self.currency = currency
        self.isStarred = isStarred
    }

    /// Whether the name, owner, currency and locale agree, which is all a save can change.
    func hasSameSettings(as other: Account) -> Bool {
        (name, ownerID, currency, locale) == (other.name, other.ownerID, other.currency, other.locale)
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(Int.self, forKey: .id)
        ownerID = try values.value(.ownerID, default: 0)
        name = try values.value(.name, default: "")
        locale = try values.value(.locale, default: "en-US")
        currency = try values.value(.currency, default: "USD")
        isStarred = try values.value(.isStarred, default: false)
    }
}

extension [Account] {
    /// The order of every list of accounts: the starred ones, then the others, each by name.
    var starredFirst: [Account] { filter(\.isStarred).byName + filter { !$0.isStarred }.byName }

    /// Sorted by name. Case and accents do not count, a number in a name counts as a number, and the id decides between
    /// equal names, the same as in the web app.
    private var byName: [Account] {
        sorted {
            switch $0.name.compare($1.name, options: [.caseInsensitive, .diacriticInsensitive, .numeric], locale: .current) {
            case .orderedAscending: true
            case .orderedDescending: false
            case .orderedSame: $0.id < $1.id
            }
        }
    }
}
