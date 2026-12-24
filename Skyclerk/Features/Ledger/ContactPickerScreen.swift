//
// ContactPickerScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Every contact with its picture, to pick one for an entry. A step inside the editor's sheet.
struct ContactPickerScreen: View {
    var kind: EntryKind
    var selectedID: Int?
    var onPick: (Contact) -> Void
    var onAddNew: () -> Void

    @Environment(AppModel.self) private var app
    @State private var contacts: [Contact]?
    @State private var problem: String?
    @State private var search = ""

    var body: some View {
        Screen(kind == .income ? "Who paid you?" : "Who got paid?", width: .form) {
            if contacts?.isEmpty == false { SearchField(text: $search, prompt: "Search contacts").padding(.top, 16) }
        } content: {
            if let contacts {
                if contacts.isEmpty {
                    EmptyState(icon: "person.2", title: "No contacts yet", message: "Add the first one and it stays on this list.")
                } else {
                    let matches = Self.matches(contacts, search: search)
                    if matches.isEmpty {
                        EmptyState(icon: "magnifyingglass", title: "Nobody by that name", message: "Check the spelling, or add a new contact.")
                    } else {
                        list(matches)
                    }
                }
            } else if let problem {
                ErrorState(problem) { Task { await load() } }
            } else {
                LoadingState("Loading your contacts…")
            }
        } bottom: {
            Button(action: onAddNew) { Label("Add new contact", systemImage: "plus") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("contact-add")
        }
        .task { await load() }
    }

    /// The rows. Built as they scroll in, because there can be a thousand with a picture each.
    private func list(_ matches: [Contact]) -> some View {
        LazyVStack(spacing: 0) {
            Theme.rule2.frame(height: Metrics.Border.rule2).accessibilityHidden(true)
            ForEach(matches) { contact in
                Button { onPick(contact) } label: {
                    ListRow(contact.displayName, subtitle: contact.name.isEmpty || contact.personName.isEmpty ? nil : contact.personName) {
                        Avatar(name: contact.displayName, url: contact.avatarURL)
                    } trailing: {
                        if contact.id == selectedID { CheckMark(isOn: true, isRound: true) }
                    }
                }
                .buttonStyle(RowButtonStyle())
                .accessibilityAddTraits(contact.id == selectedID ? .isSelected : [])
                .accessibilityIdentifier("contact-\(contact.id)")
                RowRule()
            }
        }
    }

    /// Loads the contacts.
    private func load() async {
        problem = nil
        do { contacts = try await app.api.contacts() } catch {
            if !Task.isCancelled { problem = error.userMessage }
        }
    }

    /// The contacts whose company or person contains the text, by the name on screen. The server sorts by company and
    /// so puts all people first.
    static func matches(_ contacts: [Contact], search: String) -> [Contact] {
        let needle = search.trimmingCharacters(in: .whitespaces)
        return contacts
            .filter { needle.isEmpty || $0.name.localizedStandardContains(needle) || $0.personName.localizedStandardContains(needle) }
            .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }
}
