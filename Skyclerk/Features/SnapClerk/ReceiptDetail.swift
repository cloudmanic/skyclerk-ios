//
// ReceiptDetail.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The receipt itself on a sheet with a thin edge. A tap opens it over the whole screen, where it can be zoomed.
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
                LoadingState("Getting your receipt…").frame(minHeight: 220).sheetBox()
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
        .sheetBox()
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

/// Whose receipt it is, how it is doing, the amount once it is known, and what the status means.
/// It opens the receipt's own screen in the hero, and the pane beside the list on paper, where it speaks a size smaller.
struct ReceiptHead: View {
    var receipt: Receipt
    @Environment(\.surface) private var surface
    @Environment(\.moneyAccount) private var account

    var body: some View {
        let isPane = surface == .paper
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 14) {
                Text(receipt.title)
                    .type(isPane ? Typography.headline : Typography.titleSmall)
                    .foregroundStyle(surface.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                PenWord(receipt.stamp.text, receipt.stamp.tone, lands: true).fixedSize()
            }
            if receipt.amount != 0 {
                Figure(MoneyText.text(receipt.amount, in: account), style: Typography.moneyHuge.sized(isPane ? 46 : 62),
                       flow: MoneyFlow(signOf: receipt.amount))
                    .padding(.vertical, 2)
            }
            Text(receipt.explanation)
                .type(Typography.body)
                .foregroundStyle(surface.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What is known about a receipt, line by line, and the note that was sent with it.
struct ReceiptFacts: View {
    var receipt: Receipt

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            RuledStack {
                InfoRow("Sent", Self.moment(receipt.createdAt))
                if let done = receipt.processedAt { InfoRow("Processed", Self.moment(done)) }
                InfoRow("Category", receipt.category)
                if receipt.labels.isEmpty { InfoRow("Labels", nil) } else { InfoRow("Labels") { labels } }
                if receipt.coordinate != nil { InfoRow("Location", "Saved with the receipt") }
            }
            if !receipt.note.isEmpty {
                Slip {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Note").type(Typography.labelSmall).foregroundStyle(Theme.ink2)
                        Text(receipt.note).type(Typography.slip).foregroundStyle(Theme.ink)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    /// The labels as tags, or in words when they do not fit on one line, so none is ever left out.
    private var labels: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 9) { ForEach(receipt.labels, id: \.self) { LabelChip($0) } }
            InfoValue(text: receipt.labels.joined(separator: ", "), placeholder: "None")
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
            Button { app.snapReceipt() } label: { Label("Snap it again", systemImage: "camera.fill") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("receipt-snap-again")
        } else if receipt.state == .processed, let entry = receipt.ledgerID {
            Button { app.router.push(.entry(id: entry)) } label: { Label("Open the entry", systemImage: "book.fill") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("receipt-open-entry")
        }
    }
}
