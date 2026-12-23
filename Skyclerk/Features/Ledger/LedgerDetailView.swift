//
// LedgerDetailView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One entry with its files and map. Placeholder.
struct LedgerDetailView: View {
    let entryID: Int
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    var body: some View {
        FormPage {
            Text("Entry \(entryID)").foregroundStyle(.white)
        } footer: {
            BackFooter(title: "Go Back to Ledger") { app.router.back() }
        }
    }
}
