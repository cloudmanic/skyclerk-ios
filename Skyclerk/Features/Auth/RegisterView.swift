//
// RegisterView.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Creates a user with a first account.
struct RegisterView: View {
    @Environment(AppModel.self) private var app
    @State private var form = RegisterForm()
    @State private var challenge = TurnstileChallenge()
    @State private var isBusy = false

    var body: some View {
        FormPage {
            FormCard {
                FormTitle(text: Text("Create your \(Text("FREE").foregroundStyle(Palette.link))\nSkyClerk Account"),
                          color: Palette.incomeTitle)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(height: 98, alignment: .top)
                CredentialField(label: "Name *", text: $form.name, kind: .name)
                CredentialField(label: "Email Address *", text: $form.email, kind: .email)
                CredentialField(label: "Password *", text: $form.password, kind: .password)
                CredentialField(label: "Confirm Password *", text: $form.confirmation, kind: .password)
                TurnstileView(challenge: challenge)
                submitButton
            }
        } footer: {
            BackFooter { app.router.popToRoot() }
        }
        .onAppear { app.forgetSession() }
    }

    private var submitButton: some View {
        Button { Task { await submit() } } label: {
            HStack(spacing: 10) {
                Text("Create Account").offset(y: 1)
                Image(.doubleChevronRight).offset(x: -1 / 3)
            }
            .padding(.trailing, 5)
        }
        .buttonStyle(GradientButtonStyle(gradient: .success, fontSize: 26))
        .padding(.horizontal, 2)
        .padding(.top, 16)
        .padding(.bottom, 4)
        .accessibilityIdentifier("register-submit")
    }

    /// Checks the form, then registers. The token is spent by any answer from the server, so a failure starts a new check.
    private func submit() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        if let problem = form.problem ?? challenge.problem { return await show(problem) }
        do {
            try await app.register(name: form.name, email: form.email, password: form.password, turnstileToken: challenge.token ?? "")
        } catch {
            challenge.reset()
            await show(error.userMessage)
        }
    }

    /// Shows why registering did not work.
    private func show(_ message: String) async {
        await app.overlays.message("Oops! Register Error", message)
    }
}
