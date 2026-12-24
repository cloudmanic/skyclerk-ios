//
// UsersScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Who can open this account, the open invites, and inviting someone.
struct UsersScreen: View {
    @Environment(AppModel.self) private var app
    @State private var people = AccountLoader<AccountPeople>()
    @State private var isInviting = false

    var body: some View {
        Group {
            if isInviting {
                InviteStep {
                    isInviting = false
                    await load()
                }
                .step { isInviting = false }
            } else {
                list
            }
        }
        .task(id: app.booksVersion) { await load() }
        .onChange(of: app.session.accountID) { isInviting = false }
    }

    /// The people and the invites.
    private var list: some View {
        Screen("Users", trailing: app.activeAccount?.name, width: .wide) {
            LoadedContent(people, loading: "Loading the people…", retry: load) { people in
                Columns {
                    RowGroup("People", detail: "\(people.users.count)") {
                        ForEach(people.users, id: \.id) { row($0) }
                    }
                    if !people.invites.isEmpty {
                        RowGroup("Invited", detail: "\(people.invites.count)") {
                            ForEach(people.invites) { row($0) }
                        }
                    } else if people.users.count == 1 {
                        EmptyState(icon: "person.2", title: "Just you so far", message: "Invite your partner or your bookkeeper, and keep the books together.")
                    }
                }
                LooseText("Everyone here can see and change all entries. Account settings and billing stay with the owner.")
            }
        } bottom: {
            Button { isInviting = true } label: { Label("Invite someone", systemImage: "envelope") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("invite")
        }
    }

    /// One person on the account.
    private func row(_ user: User) -> some View {
        let isMe = user.id == app.user?.id
        let isOwner = user.id == app.activeAccount?.ownerID
        let seen = user.lastActivity.map { "\nLast here \(MoreDate.day($0))" } ?? ""
        return ListRow(user.listName + (isMe ? " (you)" : ""), subtitle: user.email + seen) {
            Avatar(name: user.listName)
        } trailing: {
            if isOwner { PenWord("Owner", .green) }
            if AccountPeople.canRemove(user, me: app.user?.id, owner: app.activeAccount?.ownerID) {
                Button("Remove") { Task { await remove(user) } }
                    .buttonStyle(.pill(.plain, size: .small))
                    .accessibilityLabel("Remove \(user.listName)")
                    .accessibilityIdentifier("remove-user-\(user.id)")
            }
        }
    }

    /// Someone who has not joined yet.
    private func row(_ invite: Invite) -> some View {
        let name = [invite.firstName, invite.lastName].filter { !$0.isEmpty }.joined(separator: " ")
        let ends = invite.expiresAt.map { "\nOpen until \(MoreDate.day($0))" } ?? ""
        return ListRow(name.isEmpty ? invite.email : name, subtitle: invite.email + ends) {
            Avatar(name: name.isEmpty ? invite.email : name)
        } trailing: {
            VStack(alignment: .trailing, spacing: 4) {
                PenWord("Pending", .blue)
                Button("Remove") { Task { await remove(invite, name: name) } }
                    .buttonStyle(.pill(.plain, size: .small))
                    .accessibilityLabel("Remove the invite for \(name)")
                    .accessibilityIdentifier("remove-invite-\(invite.id)")
            }
            .padding(.vertical, 4)
        }
    }

    /// Loads both lists.
    private func load() async { await people.load(app) { try await AccountPeople.load(app.api) } }

    /// Takes a person off the account after asking.
    private func remove(_ user: User) async {
        guard await app.overlays.confirm("Remove \(user.listName)?", "They can no longer open these books. Their entries stay.",
                                         confirm: "Remove", isDestructive: true) else { return }
        guard await app.succeeds({ try await app.api.removeUser(id: user.id) }) else { return }
        app.overlays.toast("\(user.listName) has been removed.")
        await load()
    }

    /// Withdraws an invite after asking.
    private func remove(_ invite: Invite, name: String) async {
        guard await app.overlays.confirm("Withdraw this invite?", "The link in the email to \(invite.email) stops working.",
                                         confirm: "Withdraw", isDestructive: true) else { return }
        guard await app.succeeds({ try await app.api.removeInvite(id: invite.id) }) else { return }
        app.overlays.toast("The invite has been withdrawn.")
        await load()
    }
}

/// The form that invites someone, in place of the list.
private struct InviteStep: View {
    var onSent: () async -> Void

    @Environment(AppModel.self) private var app
    @State private var form = InviteForm()
    @State private var showsProblems = false

    var body: some View {
        Screen("Invite someone", width: .form) {
            LooseText("We send them an email with a link to join. They can see and change every entry of \(app.activeAccount?.name ?? "this account").")
            PaperCard {
                VStack(spacing: 14) {
                    TextEntryField("First name", text: $form.firstName, kind: .name, problem: problem(.firstName))
                    TextEntryField("Last name", text: $form.lastName, kind: .name, problem: problem(.lastName))
                    TextEntryField("Email", text: $form.email, kind: .email, problem: problem(.email))
                    NoteField("Message", text: $form.message, prompt: "A few words, if you like")
                }
            }
        } bottom: {
            SubmitKey("Send invite") { await send() }
        }
    }

    /// The problem under a field, once sending has been tried.
    private func problem(_ field: InviteForm.Field) -> String? { showsProblems ? form.problem(field) : nil }

    /// Sends the invite and returns to the list.
    private func send() async {
        showsProblems = true
        guard form.isValid else { return Haptics.warning() }
        guard await app.succeeds({ try await form.send(app.api) }) else { return }
        Haptics.success()
        app.overlays.toast("User successfully invited!")
        await onSent()
    }
}
