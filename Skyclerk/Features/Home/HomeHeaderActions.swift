//
// HomeHeaderActions.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// What sits above the segments: search on the Search tab, upload on Snap!Clerk, and the add buttons elsewhere.
struct HomeHeaderActions: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        switch app.home.tab {
        case .ledger, .settings:
            HStack(spacing: 10) {
                addButton(.income, .success, .addIncomeIcon)
                addButton(.expense, .danger, .addExpenseIcon)
            }
            .padding(9)
        case .snapClerk:
            HeaderButton(title: "Upload New Receipt", icon: .upload, gradient: .success) {
                app.router.push(.uploadReceipt)
            }
            .padding(9)
        case .search:
            SearchField()
        }
    }

    /// Add Income or Add Expense.
    private func addButton(_ kind: EntryKind, _ gradient: ButtonGradient, _ icon: ImageResource) -> some View {
        HeaderButton(title: kind.addTitle, icon: icon, gradient: gradient) { app.addEntry(kind) }
    }
}

/// A large header button with an icon before its title.
private struct HeaderButton: View {
    var title: String
    var icon: ImageResource
    var gradient: ButtonGradient
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(icon)
                Text(title.uppercased()).offset(x: 1 / 3, y: 1 / 3)
            }
        }
        .buttonStyle(GradientButtonStyle(gradient: gradient, height: 50, glows: false))
        .accessibilityLabel(title)
    }
}

/// The search text and its button. Only the button searches; return just closes the keyboard, as in the hybrid.
private struct SearchField: View {
    @Environment(AppModel.self) private var app
    @FocusState private var isFocused: Bool

    var body: some View {
        @Bindable var home = app.home
        HStack(spacing: 6) {
            TextField("", text: $home.searchText, prompt: Text("Search...").foregroundStyle(.black.opacity(0.5)))
                .ionicFont(17)
                .foregroundStyle(.black)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused($isFocused)
                .padding(.horizontal, 16)
                .padding(.bottom, 2 / 3)
                .frame(height: 40)
                .background(Palette.field, in: .rect(cornerRadius: 5, style: .circular))
                .insetShadow(radius: 5, blur: 2, y: 1)
                .contentShape(Rectangle())
                .onTapGesture { isFocused = true }
                .accessibilityLabel("Search")
                .accessibilityIdentifier("search-field")
            GrayIconButton(image: .search, width: 46, height: 40, imageOffset: CGSize(width: 1 / 3, height: 11 / 6), label: "Search") {
                isFocused = false
                app.runSearch()
            }
            .accessibilityIdentifier("search-button")
            // The hybrid's button cuts its own glow off this close to its edges.
            .padding(EdgeInsets(top: 2, leading: 6, bottom: 2, trailing: 8))
            .clipped()
            .padding(EdgeInsets(top: -2, leading: -6, bottom: -2, trailing: -8))
        }
        .padding(EdgeInsets(top: 6, leading: 20, bottom: 6, trailing: 12))
    }
}
