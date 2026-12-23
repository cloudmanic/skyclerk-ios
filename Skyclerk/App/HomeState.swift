//
// HomeState.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Observation

/// Home's four in-page tabs.
enum HomeTab: String, CaseIterable, Sendable {
    case ledger = "Ledger"
    case snapClerk = "Snap!Clerk"
    case search = "Search"
    case settings = "Settings"
}

/// The row above the ledger: the account's name or the column titles. Tapping it swaps the two.
enum LedgerHeaderMode: Sendable {
    case account
    case columns
}

/// Home's state that has to survive pushed screens and be reachable from them.
@MainActor
@Observable
final class HomeState {
    var tab = HomeTab.ledger
    var headerMode = LedgerHeaderMode.columns
    /// The text in the search field, before the search button is tapped.
    var searchText = ""

    /// Back to a fresh Home, for a sign-out.
    func reset() {
        tab = .ledger
        headerMode = .columns
        searchText = ""
    }
}
