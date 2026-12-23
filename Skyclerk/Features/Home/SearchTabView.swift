//
// SearchTabView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The search results, which share the ledger's list. Placeholder.
struct SearchTabView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        LedgerTabView()
    }
}
