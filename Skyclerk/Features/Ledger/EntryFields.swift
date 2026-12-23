//
// EntryFields.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Contact, category, date and amount of the entry being added.
struct EntryFields: View {
    @Bindable var draft: EntryDraft
    var onContacts: () -> Void
    var onCategories: () -> Void
    var onDate: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            PickerField(label: "Contact Name", buttonLabel: "Contacts", action: onContacts) {
                FormTextField(label: "Contact Name", text: $draft.contactText).plainTyping()
            }
            PickerField(label: "Category", buttonLabel: "Categories", action: onCategories) {
                FormTextField(label: "Category", text: $draft.categoryText).plainTyping()
            }
            HStack(alignment: .top, spacing: 10) {
                FormField(label: "Date") { DateField(label: "Date", date: draft.date, action: onDate) }
                FormField(label: "Amount") {
                    FormTextField(label: "Amount", text: $draft.amountText, placeholder: "0.00").keyboardType(.decimalPad)
                }
            }
        }
        .padding(.vertical, 5)
        // The hybrid cuts the picker buttons' glow off at the edge of the form.
        .clipped()
    }
}

/// The Note, Labels and Picture tiles with their counts.
struct EntryTiles: View {
    var draft: EntryDraft
    var onNote: () -> Void
    var onLabels: () -> Void
    var onPicture: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            TileButton(image: .note, caption: "Note", count: draft.note.isEmpty ? 0 : 1, badgeInset: 2, captionOffset: -2, action: onNote)
            Spacer(minLength: 0)
            TileButton(image: .tags, caption: "Labels", count: draft.labels.count, badgeInset: 13, action: onLabels)
            Spacer(minLength: 0)
            TileButton(image: .attach, caption: "Picture", count: draft.files.count, badgeInset: 19, captionOffset: 2, action: onPicture)
        }
        .padding(.horizontal, 2)
    }
}

extension View {
    /// Leaves what is typed alone, as Ionic's inputs do.
    func plainTyping() -> some View { textInputAutocapitalization(.never).autocorrectionDisabled() }
}
