//
// ForgotPasswordScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Emails a link to set another password. The link opens a page in the browser, which does the rest.
struct ForgotPasswordScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var email = ""
    @State private var isBusy = false
    /// The address the link went to.
    @State private var sentTo: String?

    var body: some View {
        AuthLayout("Forgot password") {
            // With room for two columns the sign already hangs in the shop front.
            if layout == .compact {
                WelcomeSign(width: 216).frame(maxWidth: .infinity).padding(.bottom, 4)
            }
            if let sentTo { confirmation(sentTo) } else { question }
        } bottom: {
            if sentTo == nil {
                Button { Task { await submit() } } label: {
                    if isBusy { KeySpinner(size: 8) } else { Text("Email me a link") }
                }
                .buttonStyle(.key(.sun, size: .big))
                .disabled(isBusy)
                .accessibilityIdentifier("forgot-submit")
            } else {
                Button("Back to sign in", action: signIn)
                    .buttonStyle(.key(.sun, size: .big))
                    .accessibilityIdentifier("forgot-done")
            }
        }
    }

    /// Asks for the address.
    @ViewBuilder private var question: some View {
        Text("It happens. Tell us your email address and we will send you a link to set a new one.")
            .type(Typography.body)
            .foregroundStyle(Theme.ink2)
            .textInset()
        PaperCard {
            TextEntryField("Email address", text: $email, kind: .email)
                .submitLabel(.send)
                .onSubmit { Task { await submit() } }
        }
    }

    /// Says where to look next.
    private func confirmation(_ address: String) -> some View {
        NoteCard {
            VStack(alignment: .leading, spacing: 12) {
                Stamp("Sent", .green, lands: true)
                Text("Please check your email for further instructions.")
                    .type(Typography.cardTitle)
                    .foregroundStyle(Theme.ink)
                    .accessibilityIdentifier("forgot-sent")
                Text("The link went to \(address). Not there? Have a look in your spam folder.")
                    .type(Typography.body)
                    .foregroundStyle(Theme.ink2)
                Button("Use another address") { sentTo = nil }.buttonStyle(.link)
            }
        }
    }

    /// Asks the server for the email.
    private func submit() async {
        guard !isBusy else { return }
        guard !email.withoutEdgeSpaces.isEmpty else { return await show("Please provide an email.") }
        isBusy = true
        defer { isBusy = false }
        do {
            try await app.api.forgotPassword(email: email.withoutEdgeSpaces)
            Haptics.success()
            sentTo = email.withoutEdgeSpaces
        } catch {
            isBusy = false
            await show(error.userMessage)
        }
    }

    /// Returns to Login, or opens it when this screen was not opened from there.
    private func signIn() {
        app.router.back()
        if app.router.path.last != .login { app.router.push(.login) }
    }

    /// Shows why the email was not sent.
    private func show(_ message: String) async {
        Haptics.warning()
        await app.overlays.message("Oops!", message)
    }
}
