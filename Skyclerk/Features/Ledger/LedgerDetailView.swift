//
// LedgerDetailView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One entry with its files and map, and the button that deletes it.
struct LedgerDetailView: View {
    let entryID: Int
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    /// The entry as loaded by this screen, with working file links.
    @State private var entry: LedgerEntry?
    @State private var loadedAt = Date.distantPast

    var body: some View {
        FormPage {
            VStack(spacing: 24) {
                EntryDetailsCard(entry: entry ?? listedEntry)
                if let entry, !entry.files.isEmpty { AttachmentsCard(files: entry.files, onOpen: open) }
                if let place = entry?.coordinate { EntryMapCard(place: place) }
            }
            .padding(.horizontal, 16)
            Button("Delete Entry") { Task { await delete() } }
                .buttonStyle(SmallButtonStyle(gradient: .footerDanger, weight: .medium, fillsWidth: true))
                .padding(.horizontal, 18)
                .padding(.top, 40)
                .padding(.bottom, 8)
        } footer: {
            BackFooter(title: "Go Back to Ledger") { app.router.back() }
        }
        // The hybrid's card is placed from the top of the screen, two points above where the page starts.
        .contentMargins(.top, -2, for: .scrollContent)
        .task { await load() }
    }

    /// The row the user tapped, shown until the full entry arrives.
    private var listedEntry: LedgerEntry? { app.ledger.entries.first { $0.id == entryID } }

    /// Loads the entry, and says why when that fails.
    private func load() async {
        do {
            entry = try await app.api.ledgerEntry(id: entryID)
            loadedAt = Date()
        } catch {
            // Leaving the screen cancels the call, which is no reason for an alert.
            guard !Task.isCancelled else { return }
            await app.overlays.message("Oops!", error.userMessage)
        }
    }

    /// Opens a file in the browser, with a new link when the old one may have run out.
    private func open(_ file: Attachment) {
        Task {
            if AttachmentLinks.areStale(loadedAt: loadedAt) { await load() }
            guard !AttachmentLinks.areStale(loadedAt: loadedAt),
                  let url = entry?.files.first(where: { $0.id == file.id })?.url else { return }
            openURL(url)
        }
    }

    /// Deletes the entry once the user is sure.
    private func delete() async {
        guard await app.overlays.confirm("Delete Ledger Entry", "Are you sure you want to delete this ledger entry?",
                                         cancel: "No, just joking.", confirm: "Yes, I am sure.") else { return }
        do {
            try await app.api.deleteLedgerEntry(id: entryID)
            app.ledgerEntryDeleted()
        } catch {
            await app.overlays.message("Oops!", error.userMessage)
        }
    }
}

/// How long the links to files can be trusted.
enum AttachmentLinks {
    /// The server's links last five minutes; the last one is kept in reserve for a slow browser.
    static let lifetime: TimeInterval = 4 * 60

    /// Whether links loaded then may no longer work now.
    static func areStale(loadedAt: Date, now: Date = Date()) -> Bool { now.timeIntervalSince(loadedAt) > lifetime }
}
