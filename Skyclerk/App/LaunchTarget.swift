//
// LaunchTarget.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// What `SKYCLERK_SCREEN` can open at launch: every place, pushed screen and sheet of the app.
enum LaunchTarget: Equatable, Sendable {
    case place(Place)
    case route(Route)
    case sheet(Sheet)

    /// Reads a name such as "ledger", "entry/12" or "add-income". Unknown names give nil.
    init?(name: String) {
        if let fixed = Self.fixed[name] {
            self = fixed
            return
        }
        let parts = name.split(separator: "/", maxSplits: 1).map(String.init)
        guard parts.count == 2, let id = Int(parts[1]) else { return nil }
        switch parts[0] {
        case "entry": self = .route(.entry(id: id))
        case "edit": self = .sheet(.entryEditor(.edit(id: id)))
        case "receipt": self = .route(.receipt(id: id))
        case "contact": self = .route(.contact(id: id))
        default: return nil
        }
    }

    /// Whether the target is a screen of the signed-out flow, so the app must start signed out to show it.
    var isSignedOut: Bool {
        if case let .route(route) = self { return route.isSignedOut }
        return false
    }

    /// The names without a number in them.
    private static let fixed: [String: LaunchTarget] = [
        "dashboard": .place(.dashboard),
        "ledger": .place(.ledger),
        "snapclerk": .place(.snapClerk),
        "more": .place(.more),
        "reports": .route(.reports),
        "income-statement": .route(.incomeStatement),
        "activity": .route(.activity),
        "add": .sheet(.addChooser),
        "add-income": .sheet(.entryEditor(.add(.income))),
        "add-expense": .sheet(.entryEditor(.add(.expense))),
        "snap-receipt": .sheet(.snapReceipt),
        "ledger-filter": .sheet(.ledgerFilter),
        "profile": .route(.profile),
        "password": .route(.password),
        "account": .route(.accountSettings),
        "users": .route(.users),
        "contacts": .route(.contacts),
        "contact/new": .route(.newContact),
        "categories": .route(.categoriesAndLabels),
        "billing": .route(.billing),
        "support": .route(.support),
        "login": .route(.login),
        "register": .route(.register),
        "forgot-password": .route(.forgotPassword),
        "paywall": .route(.paywall),
    ]
}
