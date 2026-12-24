//
// EntryDetailScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One ledger entry in full. A placeholder until the screen is built.
struct EntryDetailScreen: View {
    var entryID: Int

    var body: some View {
        Screen("Entry", trailing: "#\(entryID)") {
            PlaceholderNote()
        }
    }
}
