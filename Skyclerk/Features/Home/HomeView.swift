//
// HomeView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The signed-in root: header with the four segments, the selected tab and the footer.
struct HomeView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            HomeHeader(selection: app.home.tab, onSelect: select) { headerActions }
            tab.frame(maxWidth: .infinity, maxHeight: .infinity).clipped()
            FooterBar(logoAction: { Task { await app.footerLogoTapped() } }) {
                filterButton("ALL", .footerGray, nil)
                filterButton("INCOME", .footerSuccess, .income)
                filterButton("EXPENSES", .footerDanger, .expense)
            }
        }
        .pageBackground(.page)
    }

    @ViewBuilder private var tab: some View {
        switch app.home.tab {
        case .ledger: LedgerTabView()
        case .snapClerk: SnapClerkTabView()
        case .search: SearchTabView()
        case .settings: SettingsTabView()
        }
    }

    /// The buttons above the segments. Placeholder for Snap!Clerk and Search.
    @ViewBuilder private var headerActions: some View {
        HStack(spacing: 10) {
            addButton(.income, .success, .addIncomeIcon)
            addButton(.expense, .danger, .addExpenseIcon)
        }
        .padding(9)
    }

    /// Add Income or Add Expense.
    private func addButton(_ kind: EntryKind, _ gradient: ButtonGradient, _ icon: ImageResource) -> some View {
        Button { app.addEntry(kind) } label: {
            HStack(spacing: 8) {
                Image(icon)
                Text(kind.addTitle.uppercased())
            }
        }
        .buttonStyle(GradientButtonStyle(gradient: gradient, height: 50, glows: false))
        .accessibilityLabel(kind.addTitle)
    }

    /// One of the footer's filters.
    private func filterButton(_ title: String, _ gradient: ButtonGradient, _ kind: EntryKind?) -> some View {
        Button(title) { app.filterLedger(kind) }.buttonStyle(SmallButtonStyle(gradient: gradient))
    }

    /// Switches tab. The Ledger segment also clears the search and filter.
    private func select(_ tab: HomeTab) {
        if tab == .ledger { app.openLedgerTab() } else { app.home.tab = tab }
    }
}
