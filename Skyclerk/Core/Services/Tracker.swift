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

/// The events the hybrid sends, with its names.
enum TrackedEvent: Sendable, Equatable {
    case register
    case ledgerCreate(EntryKind)
    case ledgerDelete
    case receiptCreate
    case accountUpdate
    case accountDelete
    case subscribed

    var name: String {
        switch self {
        case .register: "register"
        case .ledgerCreate: "ledger-create"
        case .ledgerDelete: "ledger-delete"
        case .receiptCreate: "snapclerk-create"
        case .accountUpdate: "account-update"
        case .accountDelete: "account-delete"
        case .subscribed: "account-apple-in-app-token"
        }
    }

    var properties: [String: String] {
        var values = ["app": "mobile"]
        if case let .ledgerCreate(kind) = self { values["ledgerEntryType"] = kind.rawValue }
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
