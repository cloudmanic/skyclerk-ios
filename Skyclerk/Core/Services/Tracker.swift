//
// Tracker.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Product analytics.
protocol Tracker: Sendable {
    /// Tells analytics who is using the app.
    func identify(userID: Int, firstName: String, lastName: String, email: String)
    /// Records something the user did.
    func track(_ event: TrackedEvent, accountID: Int?)
}

/// Something done to a contact, category or label.
enum TrackedChange: String, Sendable {
    case create, update, delete
}

/// The events, with the names the hybrid and web apps use.
enum TrackedEvent: Sendable, Equatable {
    case register
    case ledgerCreate(EntryKind)
    case ledgerUpdate
    case ledgerDelete
    case contact(TrackedChange)
    case category(TrackedChange)
    case label(TrackedChange)
    case fileUpload
    case receiptCreate
    case userInvite
    case userInviteDelete
    case userDelete
    case accountCreate
    case accountClear
    case accountUpdate
    case accountDelete
    case accountStar(accountID: Int, isStarred: Bool)
    case subscribed

    var name: String {
        switch self {
        case .register: "register"
        case .ledgerCreate: "ledger-create"
        case .ledgerUpdate: "ledger-update"
        case .ledgerDelete: "ledger-delete"
        case let .contact(change): "contact-\(change.rawValue)"
        case let .category(change): "category-\(change.rawValue)"
        case let .label(change): "label-\(change.rawValue)"
        case .fileUpload: "file-upload"
        case .receiptCreate: "snapclerk-create"
        case .userInvite: "user-invite"
        case .userInviteDelete: "user-invite-delete"
        case .userDelete: "user-delete"
        case .accountCreate: "account-new"
        case .accountClear: "account-clear"
        case .accountUpdate: "account-update"
        case .accountDelete: "account-delete"
        case .accountStar: "account-star"
        case .subscribed: "account-apple-in-app-token"
        }
    }

    var properties: [String: String] {
        var values = ["app": "mobile"]
        if case let .ledgerCreate(kind) = self { values["ledgerEntryType"] = kind.rawValue }
        if case let .accountStar(accountID, isStarred) = self {
            values["starredAccountId"] = String(accountID)
            values["starred"] = String(isStarred)
        }
        return values
    }
}

/// Sends nothing. Used by Debug builds, tests and sample data so they never reach real analytics.
struct SilentTracker: Tracker {
    /// Does nothing.
    func identify(userID: Int, firstName: String, lastName: String, email: String) {}

    /// Does nothing.
    func track(_ event: TrackedEvent, accountID: Int?) {}
}
