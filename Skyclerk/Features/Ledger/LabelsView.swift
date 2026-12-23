//
// LabelsView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Picks and creates labels for the entry being added. Writes to `app.draft.labels` on save. Placeholder.
struct LabelsView: View {
    let kind: EntryKind
    @Environment(AppModel.self) private var app

    var body: some View {
        FormPage(background: .popup) {
            FormCard {
                FormTitle(text: Text("Add Labels"), color: kind == .income ? Palette.incomeTitle : Palette.expenseTitle)
            }
        } footer: {
            BackFooter { app.router.back() }
        }
    }
}
