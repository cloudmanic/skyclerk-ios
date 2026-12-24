//
// SnapClerkScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Receipts sent in and what became of them, with this month's usage. On a wide window the chosen receipt stands
/// beside the list.
struct SnapClerkScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var selectedID: Int?
    @State private var isLoadingMore = false

    private var store: ReceiptStore { app.receipts }
    private var isEmpty: Bool { store.hasLoaded && store.receipts.isEmpty }

    /// The receipt beside the list: the chosen one, or the newest until one is chosen.
    private var selected: Receipt? {
        store.receipts.first { $0.id == selectedID } ?? store.receipts.first { !$0.isUploading }
    }

    var body: some View {
        Group {
            if !layout.usesSidebar {
                Screen("Snap!Clerk") {
                    page
                } bottom: {
                    Button { app.snapReceipt() } label: { Label("Snap a receipt", systemImage: "camera") }
                        .buttonStyle(.key(.sun, size: .big))
                        .accessibilityIdentifier("snapclerk-snap")
                }
            } else if store.receipts.isEmpty {
                Screen("Snap!Clerk", width: .wide) { page }
            } else {
                Screen("Snap!Clerk", width: .wide, scrolls: false) { sideBySide }
            }
        }
        .refreshable { await app.reloadLists() }
        .onChange(of: app.router.place) { _, place in
            // A receipt may have been read meanwhile. Someone who has loaded more keeps their place in the list.
            guard place == .snapClerk, store.hasLoaded, store.receipts.count <= 25 else { return }
            Task { await store.reload() }
        }
    }

    /// One column, for everything but a wide window with receipts.
    @ViewBuilder private var page: some View {
        if isEmpty {
            SnapClerkWelcome()
            if let usage = store.usage, usage > 0 { counter(usage) }
        } else {
            Columns {
                pitch
                if let usage = store.usage { counter(usage) }
            }
            list
        }
    }

    /// The list on the left and the chosen receipt on the right, each with its own scrolling.
    private var sideBySide: some View {
        HStack(alignment: .top, spacing: 18) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    pitch
                    if let usage = store.usage { counter(usage) }
                    list
                }
                .padding(.bottom, 28)
            }
            .frame(maxWidth: .infinity)
            if let selected {
                ScrollView {
                    VStack(spacing: 14) {
                        ReceiptFacts(receipt: selected)
                        ReceiptNextKey(receipt: selected)
                        ReceiptPaper(receipt: selected)
                    }
                    .padding(.bottom, 28)
                }
                .frame(maxWidth: .infinity)
                .id(selected.id)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("receipt-pane")
            }
        }
        .scrollIndicators(.hidden)
    }

    private var pitch: some View {
        Text("Snap a receipt. We read it and file it in your ledger.")
            .type(Typography.body)
            .foregroundStyle(Theme.ink2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textInset()
    }

    /// The till's counter. The server counts by calendar month.
    private func counter(_ used: Int) -> some View {
        SnapCounter(used: used, limit: ReceiptUsage.monthlyLimit, period: Date().formatted(.dateTime.month(.wide)))
    }

    /// The receipts, or why there are none to show.
    @ViewBuilder private var list: some View {
        if let problem = store.errorMessage {
            ErrorState(problem) { Task { await store.reload() } }
        }
        if store.receipts.isEmpty {
            if store.errorMessage == nil { LoadingState("Getting your receipts…") }
        } else {
            GroupCard {
                ForEach(store.receipts) { receipt in
                    if layout.usesSidebar {
                        ReceiptRow(receipt: receipt, isSelected: receipt.id == selected?.id) { selectedID = receipt.id }
                    } else {
                        ReceiptRow(receipt: receipt, open: { open(receipt) }, snapAgain: { app.snapReceipt() })
                    }
                }
            }
            if store.canLoadMore {
                LoadMoreKey(isLoading: isLoadingMore) { Task { await loadMore() } }
            } else {
                Text("Processed receipts stay attached to their ledger entry.")
                    .type(Typography.small)
                    .foregroundStyle(Theme.mute)
                    .textInset()
            }
        }
    }

    /// Opens the ledger entry once there is one, and until then the receipt.
    private func open(_ receipt: Receipt) {
        if receipt.state == .processed, let entry = receipt.ledgerID {
            app.router.push(.entry(id: entry))
        } else {
            app.router.push(.receipt(id: receipt.id))
        }
    }

    /// Loads the next page.
    private func loadMore() async {
        isLoadingMore = true
        defer { isLoadingMore = false }
        await store.loadMore()
    }
}
