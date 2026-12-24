//
// LoginScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Signs in with an email and password.
struct LoginScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var email = ""
    @State private var password = ""
    @State private var isBusy = false

    var body: some View {
        AuthLayout("Sign in") {
            // With room for two columns the sign already hangs in the shop front.
            if layout == .compact {
                WelcomeSign(width: 216).frame(maxWidth: .infinity).padding(.bottom, 4)
            }
            PaperCard {
                VStack(spacing: 14) {
                    TextEntryField("Email address", text: $email, kind: .email)
                    TextEntryField("Password", text: $password, kind: .password)
                        .onSubmit { Task { await submit() } }
                }
            }
            HStack(spacing: 4) {
                Button("Forgot password?") { app.router.push(.forgotPassword) }
                    .buttonStyle(.link)
                    .accessibilityIdentifier("login-forgot")
                Spacer(minLength: 8)
                Button("Create a free account") { app.router.push(.register) }
                    .buttonStyle(.link)
                    .accessibilityIdentifier("login-register")
            }
            .textInset()
        } bottom: {
            Button { Task { await submit() } } label: {
                if isBusy { KeySpinner(size: 8) } else { Text("Sign in") }
            }
            .buttonStyle(.key(.sun, size: .big))
            .disabled(isBusy)
            .accessibilityIdentifier("login-submit")
        }
        .onAppear { app.forgetSession() }
    }

    /// Signs in. The fields keep their text after an error, and a second tap while waiting does nothing.
    private func submit() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await app.logIn(email: email, password: password)
        } catch {
            Haptics.warning()
            await app.overlays.message("Oops! Login Error", error.userMessage)
        }
    }
}
