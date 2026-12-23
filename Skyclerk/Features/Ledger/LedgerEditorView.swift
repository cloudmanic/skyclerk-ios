//
// LedgerEditorView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Adds an income or expense, working on `app.draft`. Placeholder.
struct LedgerEditorView: View {
    let kind: EntryKind
    @Environment(AppModel.self) private var app

    var body: some View {
        FormPage(background: .popup) {
            FormCard {
                FormTitle(text: Text(kind.addTitle),
                          color: kind == .income ? Palette.incomeTitle : Palette.expenseTitle,
                          icon: kind == .income ? .addIncomeIconLarge : .addExpenseIconLarge)
                TileButton(image: .tags, caption: "Labels", count: app.draft.labels.count, badgeInset: 13) {
                    app.router.push(.labels(kind))
                }
            }
        } footer: {
            BackFooter { app.router.back() }
        }
    }
}
