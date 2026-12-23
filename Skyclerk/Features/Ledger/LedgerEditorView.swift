//
// LedgerEditorView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Adds an income or expense, working on `app.draft`.
struct LedgerEditorView: View {
    let kind: EntryKind
    @Environment(AppModel.self) private var app

    @State private var contacts: [Contact] = []
    @State private var categories: [Category] = []
    @State private var hasStarted = false
    @State private var asksForPhoto = false
    @State private var isSaving = false

    var body: some View {
        FormPage(background: .popup) {
            FormCard {
                FormTitle(text: Text(kind.addTitle),
                          color: kind == .income ? Palette.incomeTitle : Palette.expenseTitle,
                          icon: kind == .income ? .addIncomeIconLarge : .addExpenseIconLarge)
                EntryFields(draft: app.draft, onContacts: pickContact, onCategories: pickCategory, onDate: pickDate)
                    .padding(.top, -1)
                EntryTiles(draft: app.draft, onNote: askForNote, onLabels: { app.router.push(.labels(kind)) },
                           onPicture: { asksForPhoto = true })
                    .photoSource(isPresented: $asksForPhoto, onPick: upload)
                    .padding(.top, 29)
                submitButton
            }
        } footer: {
            BackFooter { app.router.back() }
        }
        .keyboardDoneButton()
        .onAppear(perform: start)
    }

    private var submitButton: some View {
        Button { Task { await save() } } label: {
            HStack(spacing: 5) {
                Image(kind == .income ? .addIncomeIcon : .addExpenseIcon)
                Text(kind.addTitle.uppercased()).offset(y: 0.34)
            }
        }
        .buttonStyle(GradientButtonStyle(gradient: kind == .income ? .success : .danger, glows: false))
        .offset(x: 0.4)
        .containerRelativeFrame(.horizontal) { width, _ in max(0, width - 64) * 0.7 }
        .padding(.top, 25)
        .padding(.bottom, 4)
        .accessibilityLabel(kind.addTitle)
        .accessibilityIdentifier("submit")
    }

    /// Loads the pickers and the position once. Not a view task, because opening the Labels screen would cancel it.
    private func start() {
        guard !hasStarted else { return }
        hasStarted = true
        let draft = app.draft
        Task { contacts = (try? await app.api.contacts()) ?? [] }
        Task { categories = (try? await app.api.categories(kind)) ?? [] }
        Task { draft.coordinate = await app.location.current() }
    }

    /// Offers the known contacts.
    private func pickContact() {
        Task {
            let current = contacts.first { $0.id == app.draft.contact.id } ?? contacts.first { $0.displayName == app.draft.contactText }
            let options = contacts.map { PickerOption(value: $0, label: $0.displayName) }
            guard let contact = await app.overlays.pickOne("Contacts", options: options, selected: current) else { return }
            app.draft.pick(contact)
        }
    }

    /// Offers the categories that fit this kind of entry.
    private func pickCategory() {
        Task {
            let options = categories.map { PickerOption(value: $0, label: $0.name) }
            let current = categories.first { $0.name == app.draft.categoryText }
            guard let category = await app.overlays.pickOne("Categories", options: options, selected: current) else { return }
            app.draft.pick(category)
        }
    }

    /// Opens the wheels.
    private func pickDate() {
        Task {
            guard let day = await app.overlays.pickDate(app.draft.date) else { return }
            app.draft.setDay(day)
        }
    }

    /// Asks for a note. Always starts blank, as in the hybrid, so an empty answer clears the note.
    private func askForNote() {
        Task {
            let fields = [AlertField(placeholder: "Enter a ledger note...")]
            guard let note = await app.overlays.prompt("Ledger Note", fields: fields, confirm: "Add Note")?.first else { return }
            app.draft.note = note
        }
    }

    /// Uploads a photo right away and attaches the result.
    private func upload(_ image: UploadImage?) {
        let draft = app.draft
        Task {
            do {
                guard let image else { throw APIError.invalidResponse }
                let file = try await app.overlays.withLoading("Uploading Image...") { try await app.api.uploadFile(image) }
                draft.files.append(file)
            } catch {
                await app.overlays.message("Oops!", "There was an error uploading your image. Please try again.")
            }
        }
    }

    /// Saves the entry. A second tap while saving is ignored, or the entry would be added twice.
    private func save() async {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        do {
            try await app.api.createLedgerEntry(app.draft.request(accountID: app.api.accountID()))
            app.ledgerEntryCreated()
        } catch {
            await app.overlays.message("Ledger Errors", (error as? APIError)?.bulletedMessage ?? error.userMessage, button: "Ok")
        }
    }
}
