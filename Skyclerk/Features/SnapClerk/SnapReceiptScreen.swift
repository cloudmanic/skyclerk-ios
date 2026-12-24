//
// SnapReceiptScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Takes or picks a receipt, asks for the optional details and sends it in. Shown in a sheet.
struct SnapReceiptScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    @State private var form = ReceiptForm()
    @State private var preview: ReceiptDocument?
    @State private var source: ReceiptSource?
    /// Where the file on screen came from, which decides whether it can be retaken.
    @State private var lastSource = ReceiptSource.library
    /// Shows the three choices again, although there is a file already.
    @State private var isChanging = false
    @State private var showsFullSize = false
    @State private var categories: [Category] = []
    @State private var labels: [LedgerLabel] = []

    var body: some View {
        Group {
            if form.file != nil, isChanging {
                choices.step { isChanging = false }
            } else if form.file == nil {
                choices
            } else {
                details
            }
        }
        .receiptSource($source, onPick: take(from:_:))
        .task { form.coordinate = await app.location.current() }
        .task { categories = (try? await app.api.categories(.expense)) ?? [] }
        .task { labels = (try? await app.api.labels()) ?? [] }
    }

    // MARK: Choosing

    /// The three ways to hand in a receipt.
    private var choices: some View {
        Screen("Snap a receipt", width: .form) {
            VStack(spacing: 16) {
                DrawnReceipt(scale: 1.35).dynamicTypeSize(.large)
                Text("Lay it flat, fill the frame, and we do the rest.")
                    .type(Typography.body)
                    .foregroundStyle(Theme.ink2)
                    .multilineTextAlignment(.center)
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            // Takes up what the keys leave, so they end up low on a tall screen.
            .containerRelativeFrame(.vertical) { height, _ in max(250, height * 0.46) }
            .overlay {
                RoundedRectangle(cornerRadius: Metrics.Radius.card)
                    .strokeBorder(Theme.dashed, style: StrokeStyle(lineWidth: Metrics.Border.card, dash: [6, 5]))
            }
            .padding(.bottom, 8)
            choice("Take a photo", icon: "camera", source: .camera, variant: .main)
            choice("Choose from photos", icon: "photo.on.rectangle", source: .library)
            choice("Choose a file", icon: "doc", source: .file)
            Text("Photos, images and PDFs up to 50 MB.")
                .type(Typography.small)
                .foregroundStyle(Theme.ink2)
                .frame(maxWidth: .infinity)
        }
    }

    /// One of the three keys.
    private func choice(_ title: String, icon: String, source: ReceiptSource, variant: PillButtonStyle.Variant = .plain) -> some View {
        Button { open(source) } label: { Label(title, systemImage: icon) }
            .buttonStyle(.pill(variant, size: .big))
            .accessibilityIdentifier("receipt-from-\(source)")
    }

    /// Opens a source. Without a usable camera it says what to do instead.
    private func open(_ kind: ReceiptSource) {
        guard kind == .camera else { return source = kind }
        switch ReceiptSource.cameraAccess {
        case .ready:
            source = .camera
        case .missing:
            Task { await app.overlays.message("No camera here", "This device has no camera to use. Choose a photo or a file instead.") }
        case .denied:
            Task {
                guard await app.overlays.confirm("Camera is off", "Turn the camera on for Skyclerk in Settings, or choose a photo instead.",
                                                 cancel: "Not now", confirm: "Open Settings"),
                      let settings = URL(string: UIApplication.openSettingsURLString) else { return }
                openURL(settings)
            }
        }
    }

    /// Shows the chosen file, or says why it cannot be used.
    private func take(from kind: ReceiptSource, _ result: Result<UploadFile, APIError>) {
        switch result {
        case let .success(file):
            guard let document = ReceiptDocument(data: file.data) else {
                return take(from: kind, .failure(ReceiptFile.unreadable))
            }
            preview = document
            form.file = file
            lastSource = kind
            isChanging = false
            Haptics.select()
        case let .failure(error):
            Task { await app.overlays.message("Oops!", error.userMessage) }
        }
    }

    // MARK: Details

    /// The chosen receipt and what may be said about it.
    private var details: some View {
        Screen("Snap a receipt", width: .form) {
            if let preview { chosen(preview) }
            PaperCard {
                VStack(alignment: .leading, spacing: 14) {
                    Text("All optional. It helps us file the receipt your way.")
                        .type(Typography.small)
                        .foregroundStyle(Theme.ink2)
                    PickerRow("Category", value: form.category, placeholder: "Let us pick one") { Task { await pickCategory() } }
                    PickerRow("Labels", value: form.labelText, placeholder: "None") { Task { await pickLabels() } }
                    NoteField(text: $form.note, prompt: "What was it for?")
                }
            }
        } bottom: {
            Button(action: send) { Label("Send", systemImage: "paperplane") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("receipt-send")
        }
    }

    /// The picture with the way to change it.
    private func chosen(_ document: ReceiptDocument) -> some View {
        PaperCard(padding: 14) {
            HStack(spacing: 16) {
                Button { showsFullSize = true } label: {
                    Image(uiImage: document.cover)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 104, height: 136, alignment: .top)
                        .inkBox(radius: Metrics.Radius.small)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressDimStyle())
                .accessibilityLabel("Your receipt")
                .accessibilityHint("Shows it full size")
                .accessibilityIdentifier("receipt-preview")
                VStack(alignment: .leading, spacing: 4) {
                    Text("Got it.").type(Typography.cardTitle).foregroundStyle(Theme.ink)
                    Text(summary(document)).type(Typography.small).foregroundStyle(Theme.ink2).lineLimit(2)
                    if lastSource == .camera {
                        Button { open(.camera) } label: { Label("Retake", systemImage: "camera") }
                            .buttonStyle(.pill(size: .small))
                            .padding(.top, 4)
                    }
                    Button { isChanging = true } label: { Label("Change", systemImage: "arrow.triangle.2.circlepath") }
                        .buttonStyle(.pill(size: .small))
                        .accessibilityIdentifier("receipt-change")
                }
                Spacer(minLength: 0)
            }
        }
        .fullScreenCover(isPresented: $showsFullSize) { ReceiptViewer(document: document) }
    }

    /// "Photo · 240 KB", or a PDF's name and pages.
    private func summary(_ document: ReceiptDocument) -> String {
        guard let file = form.file else { return "" }
        if file.isPDF { return "\(file.name) · \(document.pageCount) \(document.pageCount == 1 ? "page" : "pages")" }
        return "Photo · \(file.data.count.formatted(.byteCount(style: .file)))"
    }

    /// Offers the expense categories, since a receipt is never income.
    private func pickCategory() async {
        if categories.isEmpty { categories = await fetch("Getting your categories…") { try await app.api.categories(.expense) } ?? [] }
        let none = form.category.isEmpty ? [] : [PickerOption(value: "", label: "No category")]
        let options = none + categories.map { PickerOption(value: $0.name, label: $0.name) }
        let picked = await app.overlays.pickOne("Category", options: options, selected: form.category, addNew: AddNew("category") { name in
            guard let category = await fetch("Adding…", { try await app.api.createCategory(name: name, kind: .expense) }) else { return nil }
            categories.append(category)
            app.booksChanged()
            return PickerOption(value: category.name, label: category.name)
        })
        if let picked { form.category = picked }
    }

    /// Offers the labels.
    private func pickLabels() async {
        if labels.isEmpty { labels = await fetch("Getting your labels…") { try await app.api.labels() } ?? [] }
        let options = labels.map { PickerOption(value: $0.name, label: $0.name) }
        let picked = await app.overlays.pickMany("Labels", options: options, selected: Set(form.labels), addNew: AddNew("label") { name in
            guard let label = await fetch("Adding…", { try await app.api.createLabel(name: name) }) else { return nil }
            labels.append(label)
            app.booksChanged()
            return PickerOption(value: label.name, label: label.name)
        })
        if let picked { form.labels = picked }
    }

    /// Runs a call under the loading card and shows its error.
    private func fetch<Value>(_ text: String, _ call: () async throws -> Value) async -> Value? {
        do {
            return try await app.overlays.withLoading(text, call)
        } catch {
            await app.overlays.message("Oops!", error.userMessage)
            return nil
        }
    }

    /// Closes the sheet. The upload goes on behind the list.
    private func send() {
        guard let upload = form.upload else { return }
        app.submitReceipt(upload)
    }
}
