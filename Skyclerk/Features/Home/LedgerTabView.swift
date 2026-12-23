//
// LedgerTabView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The ledger under its header row, with the profit and loss bar below.
struct LedgerTabView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        PullToRefreshList(action: app.reloadLists) {
            header
        } content: { height in
            // One point of the page stays visible under the panel, as in the hybrid.
            LedgerRows(firstRunHeight: max(140, height - 2))
        } footer: {
            footer
        }
    }

    /// The account's name or the column titles. Tapping either shows the other.
    @ViewBuilder private var header: some View {
        switch app.home.headerMode {
        case .hidden:
            Palette.page.frame(height: 44)
        case .account:
            AccountNameHeader(name: app.activeAccount?.name ?? "") { app.home.headerMode = .columns }
        case .columns:
            VStack(spacing: 0) {
                LedgerColumnHeader { app.home.headerMode = .account }
                Palette.page.frame(height: 1)
            }
        }
    }

    /// The bar, or the empty space it leaves until the total is known.
    private var footer: some View {
        VStack(spacing: 0) {
            // The account row is lower than the column titles, and the hybrid's list does not quite fill the difference.
            if app.home.headerMode == .account { Palette.page.frame(height: 1) }
            if app.ledger.profitAndLoss.year > 0 {
                ProfitBar(total: app.ledger.profitAndLoss)
            } else {
                Palette.page.frame(height: 44)
            }
        }
    }
}
