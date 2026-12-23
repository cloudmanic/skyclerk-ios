//
// EntryDetailsCard.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The card that lists an entry's contact, date, amount, category, labels and note.
struct EntryDetailsCard: View {
    /// Nil while loading, which leaves the values blank.
    var entry: LedgerEntry?

    var body: some View {
        VStack(spacing: 0) {
            EntryCardHeader(contact: entry?.contact)
            EntryDetailRow(label: "Date", value: entry.map { DateText.short($0.date) } ?? "")
            EntryDetailRow(label: "Amount", value: entry.map { Money.plain($0.amount) } ?? "")
            EntryDetailRow(label: "Category", value: entry?.category.name ?? "")
            EntryDetailRow(label: "Labels", value: entry?.labels.map(\.name).joined(separator: ", ") ?? "")
            EntryDetailRow(label: "Note", value: entry?.note ?? "")
        }
        .entryCard()
    }
}

/// The company in small capitals with the person below it, or the person alone in small capitals.
private struct EntryCardHeader: View {
    var contact: Contact?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(contact?.displayName.uppercased() ?? "")
                .font(.system(size: 12, weight: .bold))
                .tracking(0.4)
                .foregroundStyle(Palette.cardText)
                .offset(y: 0.34)
                .frame(minHeight: 15)
                .accessibilityIdentifier("entry-contact")
            // Keeps its place when empty, because the hybrid leaves the gap too.
            Group {
                if let contact, !contact.name.isEmpty, !contact.personName.isEmpty {
                    Text(contact.personName)
                        .ionicFont(28, .bold)
                        .foregroundStyle(.black)
                        .frame(minHeight: 33.6)
                        .accessibilityIdentifier("entry-person")
                } else {
                    Color.clear.frame(height: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 20)
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
    }
}

/// A caption with its value at the right edge and a line below.
private struct EntryDetailRow: View {
    var label: String
    var value: String

    var body: some View {
        HStack(spacing: 0) {
            Text(label).foregroundStyle(.black).fixedSize()
            Spacer(minLength: 16)
            Text(value).foregroundStyle(Palette.noteText)
        }
        .ionicFont(17)
        .offset(y: 0.34)
        .padding(.vertical, 1.5)
        .padding(.trailing, 16)
        .frame(minHeight: 43)
        .padding(.bottom, 1)
        .overlay(alignment: .bottom) { Palette.hairline.frame(height: Metrics.hairline) }
        .padding(.leading, 16)
        .background(.white)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
        .accessibilityIdentifier("entry-\(label)")
    }
}

extension View {
    /// Ionic's light card with rounded corners and a soft shadow.
    func entryCard() -> some View {
        frame(maxWidth: .infinity)
            .background(Palette.settingsPage)
            .clipShape(.rect(cornerRadius: 8, style: .circular))
            .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
    }
}
