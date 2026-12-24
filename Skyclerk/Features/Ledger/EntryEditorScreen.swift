//
// EntryEditorScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Adds an income or expense, or edits an entry. Shown in a sheet. A placeholder until the screen is built.
struct EntryEditorScreen: View {
    var mode: EntryEditorMode

    var body: some View {
        Screen(title) {
            PlaceholderNote()
        }
    }

    /// What the sheet is for.
    private var title: String {
        switch mode {
        case let .add(kind): kind.addTitle
        case .edit: "Edit entry"
        }
    }
}
