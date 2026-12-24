//
// PasswordScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Changes the password.
struct PasswordScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.leaveScreen) private var leave
    @State private var form = PasswordForm()
    @State private var showsProblems = false

    var body: some View {
        Screen("Password", width: .form) {
            PaperCard {
                TextEntryField("Current password", text: $form.current, kind: .password, problem: problem(.current))
            }
            PaperCard {
                VStack(spacing: 14) {
                    TextEntryField("New password", text: $form.new, kind: .newPassword, problem: problem(.new))
                    TextEntryField("New password again", text: $form.confirm, kind: .newPassword, problem: problem(.confirm))
                }
            }
            LooseText("At least \(PasswordForm.minimumLength) characters. You stay signed in on this device.")
        } bottom: {
            SubmitKey("Change password") { await save() }
        }
    }

    /// The problem under a field, once saving has been tried.
    private func problem(_ field: PasswordForm.Field) -> String? { showsProblems ? form.problem(field) : nil }

    /// Changes the password and goes back.
    private func save() async {
        showsProblems = true
        guard form.isValid else { return Haptics.warning() }
        guard await app.succeeds({
            try await app.api.changePassword(current: form.current, new: form.new, confirm: form.confirm)
        }) else { return }
        Haptics.success()
        app.overlays.toast("Your password was successfully updated.")
        leave()
    }
}
