//
// EntryDetailScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import MapKit
import SwiftUI

/// One ledger entry in full: who, how much, what for, its files, where it was made and what happened to it.
/// Pushed on a stack, or shown beside the list on a wide window.
struct EntryDetailScreen: View {
    var entryID: Int

    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @Environment(\.screenContext) private var context

    /// The entry as loaded by this screen, with working file links.
    @State private var loaded: LedgerEntry?
    @State private var loadedAt = Date.distantPast
    @State private var history: [Activity]?
    @State private var problem: String?
    /// After deleting, the screen stays a moment and must not load what is gone.
    @State private var isDeleted = false
    @State private var viewer = FileViewer()
    /// The picture or PDF open over the whole screen.
    @State private var shown: ShownFile?

    /// The full entry, or the row the user tapped until that arrives.
    private var entry: LedgerEntry? { loaded ?? app.ledger.entries.first { $0.id == entryID } }

    /// Beside the list the entry lies on paper, so the window has one hero and not two.
    private var tone: Surface { context == .pane ? .paper : .hero }

    var body: some View {
        Group {
            if let entry, !isDeleted {
                Screen(entry.isExpense ? "Money out" : "Money in", tone: tone, width: layout == .compact ? .regular : .wide, hidesHeadline: true) {
                    EntryHero(entry: entry)
                } content: {
                    if let problem { ErrorState(problem) { Task { await load() } } }
                    Columns {
                        VStack(spacing: 18) {
                            EntryFacts(entry: entry, onCategory: showCategory, onLabel: showLabel)
                            if !entry.note.isEmpty { note(entry.note) }
                        }
                        VStack(spacing: Metrics.sectionGap) {
                            if !entry.files.isEmpty { FileGrid(files: entry.files, onOpen: openFile) }
                            if let place = entry.coordinate { PlaceMap(place: place, name: entry.contact.displayName) }
                            HistoryRows(history: history)
                        }
                    }
                } bottom: {
                    Button("Edit") { app.editEntry(id: entryID) }
                        .buttonStyle(.pill(.main, size: .big))
                        .accessibilityIdentifier("entry-edit")
                    Button("Delete") { Task { await delete() } }
                        .buttonStyle(.pill(.danger, size: .big, fills: false))
                        .accessibilityIdentifier("entry-delete")
                }
            } else {
                Screen("Entry", tone: tone) {
                    if let problem, !isDeleted { ErrorState(problem) { Task { await load() } } } else { LoadingState("Loading the entry…") }
                }
            }
        }
        .fullScreenCover(item: $shown) { ReceiptViewer(document: $0.document, file: $0.url) }
        .onChange(of: shown?.url) { old, new in if new == nil, let old { FileViewer.discard(old) } }
        .quickLookPreview($viewer.url)
        .onChange(of: viewer.url) { old, new in if new == nil, let old { FileViewer.discard(old) } }
        .task(id: app.booksVersion) { await load() }
    }

    /// The note, on the paper that means "note" everywhere.
    private func note(_ text: String) -> some View {
        Slip {
            VStack(alignment: .leading, spacing: 4) {
                Text("Note").type(Typography.labelSmall).foregroundStyle(Theme.ink2)
                Text(text).type(Typography.slip).foregroundStyle(Theme.ink).textSelection(.enabled).accessibilityIdentifier("entry-note")
            }
        }
    }

    // MARK: Loading

    /// Loads the entry and its history. What is on screen stays when that fails.
    private func load() async {
        guard !isDeleted else { return }
        problem = nil
        async let lines = try? app.api.ledgerHistory(id: entryID)
        do {
            loaded = try await app.api.ledgerEntry(id: entryID)
            loadedAt = Date()
        } catch {
            // Leaving the screen cancels the call, which is no reason for a message.
            if !Task.isCancelled, !(error is CancellationError) { problem = error.userMessage }
        }
        let known = await lines
        if !Task.isCancelled { history = known ?? history ?? [] }
    }

    // MARK: Actions

    /// Offers the other entries of this category.
    private func showCategory(_ category: Category) {
        offer(category.name, question: "Show every entry in this category?", filter: LedgerFilter(category: .init(category)))
    }

    /// Offers the other entries with this label.
    private func showLabel(_ label: LedgerLabel) {
        offer(label.name, question: "Show every entry with this label?", filter: LedgerFilter(labels: [.init(label)]))
    }

    /// Asks before leaving the entry for a filtered list.
    private func offer(_ title: String, question: String, filter: LedgerFilter) {
        Task {
            if await app.overlays.confirm(title, question, cancel: "Stay here", confirm: "Show all") { await app.showLedger(filter) }
        }
    }

    /// Fetches a file and shows it full screen, with a new link when the old one may have run out.
    private func openFile(_ file: Attachment) {
        Task {
            do {
                let url = try await app.overlays.withLoading("Opening the file…") {
                    if AttachmentLinks.areStale(loadedAt: loadedAt) {
                        loaded = try await app.api.ledgerEntry(id: entryID)
                        loadedAt = Date()
                    }
                    let fresh = loaded?.files.first { $0.id == file.id } ?? file
                    return try await FileViewer.fetch(fresh)
                }
                // Pictures and PDFs open in the app's viewer. The system's viewer takes any other kind.
                if let data = try? Data(contentsOf: url), let document = ReceiptDocument(data: data) {
                    shown = ShownFile(url: url, document: document)
                } else {
                    viewer.url = url
                }
            } catch {
                await app.overlays.message("Oops!", error.userMessage)
            }
        }
    }

    /// Deletes the entry once the user is sure.
    private func delete() async {
        guard await app.overlays.confirm("Delete this entry?", "Are you sure you want to delete this ledger entry?",
                                         confirm: "Delete", isDestructive: true) else { return }
        do {
            try await app.overlays.withLoading("Deleting…") { try await app.api.deleteLedgerEntry(id: entryID) }
            isDeleted = true
            app.entryDeleted()
        } catch {
            await app.overlays.message("Oops!", error.userMessage)
        }
    }
}

/// A file on this device, read and ready for the viewer.
private struct ShownFile: Identifiable {
    let id = UUID()
    var url: URL
    var document: ReceiptDocument
}

/// What the screen is about, said in one breath: who, how much, and when.
private struct EntryHero: View {
    var entry: LedgerEntry

    @Environment(\.moneyAccount) private var account
    @Environment(\.surface) private var surface

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 18) {
                Avatar(name: entry.contact.displayName, url: entry.contact.avatarURL, size: .large)
                Text(entry.contact.displayName)
                    .type(Typography.titleSmall.sized(30))
                    .foregroundStyle(surface.ink)
                    .lineSpacing(-4)
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                    .accessibilityIdentifier("entry-contact")
            }
            Figure(Money.text(entry.amount, in: account, sign: .none), style: Typography.moneyHuge, flow: entry.isExpense ? .outgoing : .incoming)
                // The eye reads the direction in the line below; VoiceOver gets it with the amount.
                .accessibilityLabel(Money.text(entry.amount, in: account, sign: .both))
                .accessibilityIdentifier("entry-amount")
                .padding(.top, 18)
            Text(EntryWords.sentence(entry))
                .type(Typography.verb)
                .foregroundStyle(surface.ink)
                .padding(.top, 10)
                .accessibilityIdentifier("entry-date")
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// What the entry was for, as lines of a form. The category and the labels lead to the entries that share them.
private struct EntryFacts: View {
    var entry: LedgerEntry
    var onCategory: (Category) -> Void
    var onLabel: (LedgerLabel) -> Void

    /// The person, when the company's name is already on top.
    private var person: String? {
        entry.contact.name.isEmpty || entry.contact.personName.isEmpty ? nil : entry.contact.personName
    }

    var body: some View {
        RuledStack {
            if let person { InfoRow("Contact", person) }
            InfoRow("Category") {
                if entry.category.name.isEmpty { InfoValue(text: nil, placeholder: "None") } else {
                    Button { onCategory(entry.category) } label: {
                        HStack(spacing: 8) {
                            InfoValue(text: entry.category.name, placeholder: "")
                            Spacer(minLength: 0)
                            Chevron()
                        }
                        .frame(minHeight: Metrics.minTap)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressDimStyle())
                    .padding(.vertical, -8)
                    // The row leaves a gap after its value, and the arrow belongs at the edge.
                    .padding(.trailing, -12)
                    .accessibilityIdentifier("entry-category")
                }
            }
            InfoRow(entry.labels.count == 1 ? "Label" : "Labels") {
                if entry.labels.isEmpty { InfoValue(text: nil, placeholder: "None") } else {
                    WrapRow(spacing: 10, lineSpacing: -12) {
                        ForEach(entry.labels) { label in
                            Button { onLabel(label) } label: {
                                LabelChip(label.name).frame(minWidth: Metrics.minTap, minHeight: Metrics.minTap, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(PressDimStyle())
                            .accessibilityIdentifier("entry-label-\(label.name)")
                        }
                    }
                    .padding(.vertical, -8)
                }
            }
            InfoRow("Date", EntryWords.day(entry.date))
        }
    }
}

/// The entry's files as thumbnails.
private struct FileGrid: View {
    var files: [Attachment]
    var onOpen: (Attachment) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(files.count == 1 ? "1 file" : "\(files.count) files").type(Typography.mini).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 92, maximum: 130), spacing: 10)], alignment: .leading, spacing: 10) {
                ForEach(files) { file in
                    Button { onOpen(file) } label: {
                        VStack(alignment: .leading, spacing: 5) {
                            FileThumb(url: file.thumbnailURL, isPDF: file.isPDF)
                            Text(file.name).type(Typography.meta).foregroundStyle(Theme.ink2).lineLimit(1).truncationMode(.middle)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(PressDimStyle())
                    .accessibilityLabel(file.name)
                    .accessibilityHint("Opens the file")
                    .accessibilityIdentifier("entry-file-\(file.id)")
                }
            }
        }
    }
}

/// A square picture of a file with a thin edge. A PDF says so in the corner.
struct FileThumb: View {
    var image: UIImage?
    var url: URL?
    var isPDF: Bool

    var body: some View {
        Theme.panel
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image { Image(uiImage: image).resizable().scaledToFill() } else {
                    AsyncImage(url: url) { phase in
                        if let picture = phase.image { picture.resizable().scaledToFill() } else {
                            Image(systemName: isPDF ? "doc.text" : "photo").font(.system(size: 24, weight: .bold)).foregroundStyle(Theme.ink2)
                        }
                    }
                }
            }
            .overlay(alignment: .bottomLeading) { if isPDF { LabelChip("PDF").padding(7) } }
            .sheetBox(Theme.panel)
    }
}

/// Where the entry was made.
private struct PlaceMap: View {
    var place: Coordinate
    var name: String
    @Environment(\.openURL) private var openURL

    var body: some View {
        let center = CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude)
        VStack(spacing: 0) {
            // It does not move, or a scroll that starts on it would get stuck.
            Map(initialPosition: .region(MKCoordinateRegion(center: center, latitudinalMeters: 1200, longitudinalMeters: 1200)),
                interactionModes: []) {
                Marker(name, coordinate: center).tint(Theme.red)
            }
            .frame(height: 170)
            .accessibilityLabel("Map of where this entry was made")
            .accessibilityIdentifier("entry-map")
            HStack {
                Text("Added here").type(Typography.mini).foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                Button("Open in Maps") { openURL(Self.link(to: place, name: name)) }
                    .buttonStyle(.pill(size: .small))
                    .accessibilityIdentifier("entry-open-maps")
            }
            .padding(.leading, Metrics.Space.l)
            .padding(.trailing, Metrics.Space.m)
            .padding(.vertical, 6)
        }
        .sheetBox()
        .id("\(place.latitude),\(place.longitude)")
    }

    /// Apple's link that opens the Maps app with a pin.
    static func link(to place: Coordinate, name: String) -> URL {
        URL(string: "https://maps.apple.com/")!.appending(queryItems: [
            URLQueryItem(name: "ll", value: "\(place.latitude),\(place.longitude)"), URLQueryItem(name: "q", value: name)])
    }
}

/// What happened to the entry, latest first.
private struct HistoryRows: View {
    /// Nil while it loads.
    var history: [Activity]?

    var body: some View {
        RowGroup("History") {
            if let history, !history.isEmpty {
                ForEach(history) { line in
                    HStack(alignment: .top, spacing: 11) {
                        RowIcon(line.change == .created ? "plus" : line.change == .updated ? "pencil" : "clock")
                        VStack(alignment: .leading, spacing: 3) {
                            Text(line.message).type(Typography.small).foregroundStyle(Theme.ink)
                            Text(EntryWords.moment(line.createdAt)).type(Typography.meta).foregroundStyle(Theme.ink2)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 11)
                    .accessibilityElement(children: .combine)
                }
            } else {
                Text(history == nil ? "Loading…" : "Nothing recorded for this entry.")
                    .type(Typography.small)
                    .foregroundStyle(Theme.ink2)
                    .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
            }
        }
        .accessibilityIdentifier("entry-history")
    }
}
