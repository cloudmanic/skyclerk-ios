//
// ProfileScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The user's name and email.
struct ProfileScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.leaveScreen) private var leave
    /// Nil until the user is loaded, which can be after the screen opens.
    @State private var form: ProfileForm?
    @State private var showsProblems = false
    @State private var didFail = false

    var body: some View {
        Screen("Profile", width: .form) {
            if let form {
                TillCard {
                    HStack(spacing: 14) {
                        Avatar(name: "\(form.firstName) \(form.lastName)", size: .large)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("\(form.firstName) \(form.lastName)".trimmed).type(Typography.cardTitle)
                            Text(form.email).type(Typography.small).foregroundStyle(Theme.sky)
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    }
                }
                .accessibilityHidden(true)
                PaperCard {
                    VStack(spacing: 14) {
                        TextEntryField("First name", text: binding(\.firstName), kind: .name, problem: problem(.firstName))
                        TextEntryField("Last name", text: binding(\.lastName), kind: .name, problem: problem(.lastName))
                        TextEntryField("Email", text: binding(\.email), kind: .email, problem: problem(.email))
                    }
                }
                LooseText("You sign in with this email address.")
            } else if didFail {
                ErrorState("We could not load your profile. Please check your connection and try again.") { Task { await load() } }
            } else {
                LoadingState("Loading your profile…")
            }
        } bottom: {
            if form != nil { SubmitKey("Save profile") { await save() } }
        }
        .task { await load() }
    }

    /// Fills the form once, loading the user first when the app has not yet.
    private func load() async {
        didFail = false
        if app.user == nil { await app.refresh() }
        guard form == nil else { return }
        if let user = app.user { form = ProfileForm(user) } else { didFail = true }
    }

    /// A binding to one field of the loaded form.
    private func binding(_ field: WritableKeyPath<ProfileForm, String>) -> Binding<String> {
        Binding { form?[keyPath: field] ?? "" } set: { form?[keyPath: field] = $0 }
    }

    /// The problem under a field, once saving has been tried.
    private func problem(_ field: ProfileForm.Field) -> String? { showsProblems ? form?.problem(field) : nil }

    /// Saves and goes back.
    private func save() async {
        guard let form else { return }
        showsProblems = true
        guard form.isValid else { return Haptics.warning() }
        guard await app.succeeds({ try await form.save(app) }) else { return }
        Haptics.success()
        app.overlays.toast("Your profile has been updated.")
        leave()
    }
}
