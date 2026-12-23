//
// LedgerTabView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The ledger list with its header row and profit and loss bar. Placeholder.
struct LedgerTabView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(spacing: 0) {
            if app.home.headerMode == .account {
                AccountNameHeader(name: app.activeAccount?.name ?? "") { app.home.headerMode = .columns }
            } else {
                LedgerColumnHeader { app.home.headerMode = .account }
            }
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(app.ledger.entries) { entry in
                        Button("\(entry.contact.displayName)  \(Money.cents(entry.amount))") {
                            app.router.push(.ledgerDetail(id: entry.id))
                        }
                        .frame(maxWidth: .infinity, minHeight: 60)
                        .background(Palette.row)
                    }
                    if app.ledger.canLoadMore {
                        LoadMoreButton { Task { await app.ledger.loadMore() } }.padding(12).background(Palette.row)
                    }
                }
            }
        }
    }
}
