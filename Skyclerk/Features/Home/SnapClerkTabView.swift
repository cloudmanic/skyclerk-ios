//
// SnapClerkTabView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The receipts sent to Snap!Clerk, newest first. The account's name is always shown and scrolls with them.
struct SnapClerkTabView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        PullToRefreshList(action: app.reloadLists) {
            EmptyView()
        } content: { _ in
            AccountNameHeader(name: app.activeAccount?.name ?? "")
            if app.receipts.receipts.isEmpty {
                SnapClerkOnboarding(isVisible: !app.home.isSwitchingAccount) { app.router.push(.uploadReceipt) }
            } else {
                rows
            }
        } footer: {
            EmptyView()
        }
    }

    @ViewBuilder private var rows: some View {
        ForEach(Array(app.receipts.receipts.enumerated()), id: \.element.id) { index, receipt in
            ReceiptRow(receipt: receipt).listRow(isAlternate: index % 2 == 1)
        }
        if app.receipts.canLoadMore {
            LoadMoreRow(isAlternate: app.receipts.receipts.count % 2 == 1) { Task { await app.receipts.loadMore() } }
        }
    }
}
