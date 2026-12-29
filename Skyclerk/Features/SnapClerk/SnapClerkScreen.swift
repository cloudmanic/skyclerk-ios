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

    /// Whether the list and the chosen receipt stand beside each other.
    private var isSideBySide: Bool { layout.usesSidebar && !store.receipts.isEmpty }

    var body: some View {
        Screen("Snap!Clerk", headline: "Snap it. We’ll do the typing.", tone: .sun, width: layout.usesSidebar ? .wide : .regular,
               scrolls: !isSideBySide, showsKeys: !layout.usesSidebar, placement: layout.usesSidebar ? .top : .side) {
            hero
        } content: {
            if isEmpty { SnapClerkWelcome() } else if isSideBySide { sideBySide } else { list }
        } bottom: {
            snapKey
        }
        .refreshable { await app.reloadLists() }
        .onChange(of: app.router.place) { _, place in
            // A receipt may have been read meanwhile. Someone who has loaded more keeps their place in the list.
            guard place == .snapClerk, store.hasLoaded, store.receipts.count <= 25 else { return }
            Task { await store.reload() }
        }
    }

    /// This month's usage, once there is some. On a wide window the snap button joins it, because the two panes
    /// below scroll on their own and leave no common foot to put it at.
    private var hero: some View {
        HStack(spacing: 24) {
            if let usage = store.usage, usage > 0 || !isEmpty {
                // The server counts by calendar month.
                SnapCounter(used: usage, limit: ReceiptUsage.monthlyLimit, period: "this month")
            } else {
                Spacer(minLength: 0)
            }
            if layout.usesSidebar { snapKey.fixedSize() }
        }
        .padding(.top, 14)
    }

    /// The one thing to do here.
    private var snapKey: some View {
        Button { app.snapReceipt() } label: { Label("Snap a receipt", systemImage: "camera.fill") }
            .buttonStyle(.pill(.main, size: layout.usesSidebar ? .regular : .big))
            .accessibilityIdentifier("snapclerk-snap")
    }

    /// The list on the left and the chosen receipt on the right, each with its own scrolling.
    private var sideBySide: some View {
        HStack(alignment: .top, spacing: 32) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) { list }.padding(.bottom, 28)
            }
            .frame(maxWidth: .infinity)
            if let selected {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        ReceiptHead(receipt: selected)
                        ReceiptNextKey(receipt: selected)
                        ReceiptFacts(receipt: selected)
                        ReceiptPaper(receipt: selected)
                    }
                    // The highlighter reaches a little past the figure, and the pane would cut it off.
                    .padding(.leading, 8)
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

    /// The receipts, or why there are none to show.
    @ViewBuilder private var list: some View {
        if let problem = store.errorMessage {
            ErrorState(problem) { Task { await store.reload() } }
        }
        if store.receipts.isEmpty {
            if store.errorMessage == nil { LoadingState("Getting your receipts…") }
        } else {
            RowGroup("Sent in") {
                ForEach(store.receipts) { receipt in
                    if layout.usesSidebar {
                        ReceiptRow(receipt: receipt, isSelected: receipt.id == selected?.id) { selectedID = receipt.id }
                    } else {
                        ReceiptRow(receipt: receipt, open: { open(receipt) }, snapAgain: { app.snapReceipt() })
                    }
                }
            }
            if store.canLoadMore {
                LoadMoreButton(isLoading: isLoadingMore) { Task { await loadMore() } }
            } else {
                Text("Processed receipts stay attached to their ledger entry.")
                    .type(Typography.small)
                    .foregroundStyle(Theme.ink2)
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
