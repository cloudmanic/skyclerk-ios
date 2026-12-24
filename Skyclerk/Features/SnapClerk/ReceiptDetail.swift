//
// ReceiptDetail.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The receipt itself on a card. A tap opens it over the whole screen, where it can be zoomed.
struct ReceiptPaper: View {
    var receipt: Receipt
    @Environment(AppModel.self) private var app
    @State private var document: ReceiptDocument?
    @State private var hasFailed = false
    @State private var isOpen = false

    var body: some View {
        Group {
            if let document {
                Button { isOpen = true } label: { cover(document) }
                    .buttonStyle(PressDimStyle())
                    .accessibilityLabel("Receipt")
                    .accessibilityHint("Shows it full size")
                    .accessibilityIdentifier("receipt-picture")
                    .fullScreenCover(isPresented: $isOpen) { ReceiptViewer(document: document) }
            } else if hasFailed {
                ErrorState("We could not load the picture of this receipt.") { Task { await load() } }
            } else {
                PaperCard { LoadingState("Getting your receipt…").frame(minHeight: 220) }
            }
        }
        .task(id: receipt.id) { await load() }
    }

    /// The first page, with the way to the full size named on it.
    private func cover(_ document: ReceiptDocument) -> some View {
        VStack(spacing: 0) {
            Image(uiImage: document.cover)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: 420)
                .background(Theme.panel)
            RowRule()
            HStack {
                Label("View full size", systemImage: "arrow.up.left.and.arrow.down.right")
                Spacer()
                if document.pageCount > 1 { Text("\(document.pageCount) pages").foregroundStyle(Theme.ink2) }
            }
            .type(Typography.smallStrong)
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 14)
            .frame(minHeight: Metrics.minTap)
        }
        .inkBox()
        .contentShape(Rectangle())
    }

    /// Loads the file. Its link may have expired since the list was loaded, so a failure asks for a fresh one once.
    private func load() async {
        document = nil
        hasFailed = false
        if let url = receipt.file.url, let loaded = try? await ReceiptDocument.load(url) {
            document = loaded
            return
        }
        guard !Task.isCancelled else { return }
        let fresh = try? await app.api.receipt(id: receipt.id)
        if let url = fresh?.file.url, let loaded = try? await ReceiptDocument.load(url) { document = loaded }
        hasFailed = document == nil && !Task.isCancelled
    }
}

/// What is known about a receipt, and what its status means.
struct ReceiptFacts: View {
    var receipt: Receipt

    var body: some View {
        PaperCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    Text(receipt.title).type(Typography.cardTitle).foregroundStyle(Theme.ink)
                    Spacer(minLength: 0)
                    PenWord(receipt.stamp.text, receipt.stamp.tone, lands: true).fixedSize().padding(.top, 3)
                }
                if receipt.amount != 0 {
                    MoneyText(receipt.amount, style: Typography.moneyHuge.sized(42)).minimumScaleFactor(0.5).padding(.top, 6)
                }
                Text(receipt.explanation)
                    .type(Typography.body)
                    .foregroundStyle(Theme.ink2)
                    .padding(.top, 8)
                    .padding(.bottom, 14)
                InfoRow("Sent", Self.moment(receipt.createdAt))
                if let done = receipt.processedAt { InfoRow("Processed", Self.moment(done)) }
                InfoRow("Category", receipt.category)
                InfoRow("Labels", receipt.labels.joined(separator: ", "))
                if receipt.coordinate != nil { InfoRow("Location", "Saved with the receipt") }
                if !receipt.note.isEmpty { InfoRow("Note", receipt.note) }
            }
        }
    }

    /// "Dec 15, 11:30 AM".
    private static func moment(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().hour().minute())
    }
}

/// The one thing to do next with a receipt: open its entry, or try again. A pending one only needs patience.
struct ReceiptNextKey: View {
    var receipt: Receipt
    @Environment(AppModel.self) private var app

    /// Whether there is anything to do.
    static func exists(for receipt: Receipt) -> Bool {
        receipt.state == .rejected || (receipt.state == .processed && receipt.ledgerID != nil)
    }

    var body: some View {
        if receipt.state == .rejected {
            Button { app.snapReceipt() } label: { Label("Snap it again", systemImage: "camera") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("receipt-snap-again")
        } else if receipt.state == .processed, let entry = receipt.ledgerID {
            Button { app.router.push(.entry(id: entry)) } label: { Label("Open the entry", systemImage: "book") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("receipt-open-entry")
        }
    }
}
