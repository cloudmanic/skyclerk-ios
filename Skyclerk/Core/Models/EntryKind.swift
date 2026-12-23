//
// EntryKind.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Whether money came in or went out.
enum EntryKind: String, Sendable, Hashable, CaseIterable {
    case income
    case expense

    /// Reads a category's type. `/categories` says "income" and "expense", while ledger entries carry the stored "2" and "1".
    init(serverType: String) {
        self = serverType == "expense" || serverType == "1" ? .expense : .income
    }

    /// The stored form, the only one that is safe to send: anything else corrupts the category.
    var serverType: String { self == .expense ? "1" : "2" }

    /// "Add Income" or "Add Expense", used as a title and on buttons.
    var addTitle: String { self == .income ? "Add Income" : "Add Expense" }
}
