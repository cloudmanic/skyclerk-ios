//
// SearchTabView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The search results. They are the ledger's own list, so a filter chosen there still applies until a new search.
struct SearchTabView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                if !app.ledger.search.isEmpty { ResultsBanner(term: app.ledger.search) }
                header
                LedgerRows()
            }
        }
        .scrollIndicators(.hidden)
    }

    /// The same two rows as on the Ledger tab; here they scroll along with the list.
    @ViewBuilder private var header: some View {
        switch app.home.headerMode {
        case .hidden:
            EmptyView()
        case .account:
            AccountNameHeader(name: app.activeAccount?.name ?? "") { app.home.headerMode = .columns }
            Palette.rowBorder.frame(height: 1)
        case .columns:
            LedgerColumnHeader(height: 42) { app.home.headerMode = .account }
        }
    }
}

/// Repeats what was searched for above the results.
private struct ResultsBanner: View {
    var term: String

    var body: some View {
        VStack(spacing: 0) {
            Text("Your Search Results for")
                .ionicFont(16, .semibold)
                .foregroundStyle(Palette.searchCaption)
                .frame(height: 18)
            Text("\u{201C}\(term)\u{201D}")
                .ionicFont(18)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .frame(minHeight: 21)
                .offset(y: -1 / 3)
                .accessibilityIdentifier("search-term")
        }
        .padding(.top, 15 + 1 / 3)
        .padding(.bottom, 13)
        .frame(maxWidth: .infinity)
        .background(Palette.page)
        .insetShadow(radius: 0, opacity: 0.27, blur: 5, y: 6)
        .overlay(alignment: .bottom) { Palette.rowBorder.frame(height: 1).offset(y: 1) }
        .padding(.bottom, 1)
    }
}
