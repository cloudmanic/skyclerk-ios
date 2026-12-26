//
// ContactsScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The people and companies money moves to and from.
struct ContactsScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var contacts = AccountLoader<[Contact]>()
    @State private var search = ""

    var body: some View {
        Screen("Contacts", trailing: count, width: layout == .compact ? .regular : .wide) {
            if contacts.value?.isEmpty == false {
                SearchField(text: $search, prompt: "Search contacts")
                    .frame(maxWidth: layout == .compact ? .infinity : 420)
                    .padding(.top, 16)
            }
        } content: {
            LoadedContent(contacts, loading: "Loading your contacts…", retry: load) { all in
                if all.isEmpty {
                    EmptyState(icon: "person.crop.square", title: "No contacts yet",
                               message: "Everyone you pay or bill ends up here. Adding an entry adds its contact too.")
                } else {
                    let found = ContactBook.matching(search, in: all)
                    if found.isEmpty {
                        EmptyState(icon: "magnifyingglass", title: "Nobody by that name", message: "Try a shorter word, or add them.")
                    } else {
                        book(found)
                    }
                }
            }
        } bottom: {
            Button { app.router.push(.newContact) } label: { Label("New contact", systemImage: "plus") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("new-contact")
        }
        .task(id: app.booksVersion) { await load() }
        .onChange(of: app.session.accountID) { search = "" }
    }

    /// "12 contacts", once they are loaded.
    private var count: String? {
        contacts.value.flatMap { $0.isEmpty ? nil : "\($0.count) \($0.count == 1 ? "contact" : "contacts")" }
    }

    /// The contacts in one or two columns, under letters when there are many.
    private func book(_ found: [Contact]) -> some View {
        HStack(alignment: .top, spacing: 40) {
            if found.count >= ContactBook.lettersFrom {
                let columns = ContactBook.columns(ContactBook.sections(found), count: layout.columns) { $0.contacts.count + 1 }
                ForEach(Array(columns.enumerated()), id: \.offset) { _, sections in
                    LazyVStack(spacing: Metrics.sectionGap) {
                        ForEach(sections) { section in
                            RowGroup(section.letter) { ForEach(section.contacts) { row($0) } }
                        }
                    }
                }
            } else {
                let columns = ContactBook.columns(found, count: found.count > 3 ? layout.columns : 1)
                ForEach(Array(columns.enumerated()), id: \.offset) { _, contacts in
                    RowGroup { ForEach(contacts) { row($0) } }
                }
            }
        }
    }

    /// One contact, which opens the editor.
    private func row(_ contact: Contact) -> some View {
        Button {
            // A search field that still has the focus gets its keyboard back on return, on top of the button at the bottom.
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            app.router.push(.contact(id: contact.id))
        } label: {
            ListRow(contact.displayName, subtitle: ContactBook.detail(of: contact)) {
                Avatar(name: contact.displayName, url: contact.avatarURL)
            } trailing: {
                Chevron()
            }
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityIdentifier("contact-\(contact.id)")
    }

    /// Loads all contacts.
    private func load() async { await contacts.load(app) { try await ContactBook.loadAll(app.api) } }
}
