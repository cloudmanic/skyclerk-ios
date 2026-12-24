//
// ContactEditorScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Adds a contact or edits one.
struct ContactEditorScreen: View {
    /// The contact to edit, or nil for one that does not exist yet.
    var contactID: Int?
    /// Called with the saved contact instead of leaving the screen, when another screen opened the editor to get one.
    var onSaved: ((Contact) -> Void)?

    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @Environment(\.leaveScreen) private var leave
    @Environment(\.openURL) private var openURL
    @State private var form = ContactForm()
    @State private var saved: Contact?
    @State private var loadError: String?
    @State private var problem: ContactForm.Problem?
    @State private var showsDetails = false

    private var isReady: Bool { contactID == nil || saved != nil }

    var body: some View {
        Screen(contactID == nil ? "New contact" : "Contact", width: isWide ? .wide : .form) {
            if isReady {
                if let saved { header(saved) }
                if isWide {
                    Columns {
                        VStack(spacing: 14) { names; reach }
                        VStack(spacing: 14) { place; more; delete }
                    }
                } else {
                    names
                    if showsDetails {
                        reach
                        place
                        more
                    } else {
                        Button { Motion.animate(Motion.quick) { showsDetails = true } } label: { Label("More details", systemImage: "chevron.down") }
                            .buttonStyle(.pill(.plain, fills: true))
                            .accessibilityIdentifier("more-details")
                    }
                    delete
                }
            } else if let loadError {
                ErrorState(loadError) { Task { await load() } }
            } else {
                LoadingState("Loading the contact…")
            }
        } bottom: {
            if isReady { SubmitKey(contactID == nil ? "Add contact" : "Save contact") { await save() } }
        }
        .task { await load() }
        // The contact belongs to the account that was open, so another account has nothing to show here.
        .onChange(of: app.session.accountID) { if onSaved == nil { leave() } }
    }

    /// A sheet is no wider than a phone, whatever the window is, so only the full screen gets two columns.
    private var isWide: Bool { layout != .compact && onSaved == nil }

    /// Who this is, with the ways to reach them.
    private func header(_ contact: Contact) -> some View {
        TillCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    Avatar(name: contact.displayName, url: contact.avatarURL, size: .large)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(contact.displayName).type(Typography.cardTitle).lineLimit(2).minimumScaleFactor(0.8)
                        if !contact.name.isEmpty, !contact.personName.isEmpty {
                            Text(contact.personName).type(Typography.small).foregroundStyle(Theme.sky).lineLimit(1)
                        }
                    }
                }
                let links = reachLinks(contact)
                if !links.isEmpty {
                    HStack(spacing: 10) {
                        ForEach(links, id: \.title) { link in
                            Button { openURL(link.url) } label: { Label(link.title, systemImage: link.icon) }
                                .buttonStyle(.pill(.plain, size: .small, fills: layout == .compact))
                        }
                    }
                }
            }
        }
    }

    /// The links that work for this contact.
    private func reachLinks(_ contact: Contact) -> [(title: String, icon: String, url: URL)] {
        [("Email", "envelope", ContactForm.link(email: contact.email)), ("Call", "phone", ContactForm.link(phone: contact.phone)),
         ("Website", "globe", ContactForm.link(website: contact.website))].compactMap { title, icon, url in url.map { (title, icon, $0) } }
    }

    private var names: some View {
        PaperCard {
            VStack(spacing: 14) {
                TextEntryField("Company", text: $form.contact.name, kind: .name, problem: text(for: .company))
                TextEntryField("First name", text: $form.contact.firstName, kind: .name)
                TextEntryField("Last name", text: $form.contact.lastName, kind: .name, problem: text(for: .lastName))
                if contactID == nil {
                    Text("A company, or a first and last name. The rest can wait.")
                        .type(Typography.small).foregroundStyle(Theme.ink2).frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var reach: some View {
        section("How to reach them") {
            TextEntryField("Email", text: $form.contact.email, kind: .email)
            TextEntryField("Phone", text: $form.contact.phone)
            if contactID == nil { TextEntryField("Fax", text: $form.contact.fax) }
            TextEntryField("Website", text: $form.contact.website, kind: .email)
        }
    }

    private var place: some View {
        section("Where they are") {
            TextEntryField("Address", text: $form.contact.address, kind: .name)
            TextEntryField("City", text: $form.contact.city, kind: .name)
            HStack(alignment: .top, spacing: 10) {
                TextEntryField("State", text: $form.contact.state, kind: .name)
                TextEntryField("Zip", text: $form.contact.zip)
            }
            TextEntryField("Country", text: $form.contact.country, kind: .name)
        }
    }

    private var more: some View {
        section("Anything else") {
            if contactID == nil {
                TextEntryField("Account number", text: $form.contact.accountNumber)
            } else {
                // The server keeps these two as they were when the contact was added.
                VStack(alignment: .leading, spacing: 0) {
                    InfoRow("Account number", form.contact.accountNumber)
                    InfoRow("Fax", form.contact.fax)
                    Text("These two are set when a contact is added and stay as they are.")
                        .type(Typography.meta).foregroundStyle(Theme.ink2)
                }
            }
            TextEntryField("Twitter", text: $form.contact.twitter, kind: .email)
            TextEntryField("Facebook", text: $form.contact.facebook, kind: .email)
            TextEntryField("LinkedIn", text: $form.contact.linkedin, kind: .email)
        }
    }

    /// The key that deletes a contact that exists.
    @ViewBuilder private var delete: some View {
        if let saved, onSaved == nil {
            Button { Task { await delete(saved) } } label: { Label("Delete contact", systemImage: "trash") }
                .buttonStyle(.pill(.danger, fills: true))
                .padding(.top, 6)
                .accessibilityIdentifier("delete-contact")
        }
    }

    /// A card of fields under a heading.
    private func section(_ title: String, @ViewBuilder fields: () -> some View) -> some View {
        PaperCard {
            VStack(alignment: .leading, spacing: 14) {
                Text(title).type(Typography.name).foregroundStyle(Theme.ink).accessibilityAddTraits(.isHeader)
                fields()
            }
        }
    }

    /// The message under a field, or nil.
    private func text(for field: ContactForm.Field) -> String? { problem?.field == field ? problem?.text : nil }

    /// Loads the contact to edit, once.
    private func load() async {
        guard let contactID, saved == nil else { return }
        loadError = nil
        do {
            let contact = try await app.api.contact(id: contactID)
            form = ContactForm(contact)
            showsDetails = form.hasDetails
            saved = contact
        } catch {
            if !Task.isCancelled { loadError = error.userMessage }
        }
    }

    /// Saves, then hands the contact over or goes back.
    private func save() async {
        problem = form.problem
        guard problem == nil else { return Haptics.warning() }
        do {
            let contact = try await form.save(app.api)
            Haptics.success()
            app.booksChanged()
            if let onSaved { return onSaved(contact) }
            app.overlays.toast(contactID == nil ? "\(contact.displayName) has been added." : "The contact has been saved.")
            leave()
        } catch {
            Haptics.warning()
            problem = form.problem(from: error)
            if problem == nil { await app.overlays.message("Oops!", error.userMessage) }
        }
    }

    /// Deletes after asking. The server refuses while an entry uses the contact.
    private func delete(_ contact: Contact) async {
        guard await app.overlays.confirm("Delete \(contact.displayName)?", "This contact will be gone for good.",
                                         confirm: "Delete", isDestructive: true) else { return }
        guard await app.succeeds({ try await app.api.deleteContact(id: contact.id) }) else { return }
        app.booksChanged()
        app.overlays.toast("\(contact.displayName) has been deleted.")
        leave()
    }
}
