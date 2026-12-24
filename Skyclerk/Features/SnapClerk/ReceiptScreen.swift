//
// ReceiptScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One Snap!Clerk receipt: the picture or PDF, its status and what was sent with it.
struct ReceiptScreen: View {
    var receiptID: Int

    @Environment(AppModel.self) private var app
    @State private var loaded: Receipt?
    @State private var problem: String?

    /// The list usually has it already, and knows when its status changes.
    private var receipt: Receipt? { app.receipts.receipts.first { $0.id == receiptID } ?? loaded }

    var body: some View {
        Screen("Receipt", width: .wide, hidesHeadline: receipt != nil, showsKeys: receipt.map(ReceiptNextKey.exists) ?? false) {
            if let receipt { ReceiptHead(receipt: receipt).padding(.top, 10) }
        } content: {
            if let receipt {
                content(receipt)
            } else if let problem {
                ErrorState(problem) { Task { await load() } }
            } else {
                LoadingState("Getting your receipt…")
            }
        } bottom: {
            if let receipt { ReceiptNextKey(receipt: receipt) }
        }
        .task { await load() }
    }

    /// The picture and the facts, side by side where there is room.
    private func content(_ receipt: Receipt) -> some View {
        Columns {
            ReceiptPaper(receipt: receipt)
            VStack(alignment: .leading, spacing: 10) {
                ReceiptFacts(receipt: receipt)
                if receipt.state == .rejected {
                    Button { app.addEntry(.expense) } label: { Label("Add the expense by hand", systemImage: "arrow.right") }
                        .buttonStyle(.link)
                }
            }
        }
    }

    /// Looks the receipt up when the list does not have it, as when it is opened from the activity log.
    private func load() async {
        guard receipt == nil else { return }
        problem = nil
        do {
            loaded = try await app.api.receipt(id: receiptID)
            if loaded == nil { problem = "We could not find this receipt." }
        } catch {
            if !Task.isCancelled { problem = error.userMessage }
        }
    }
}
