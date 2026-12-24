//
// RegisterScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Creates a user with a first account.
struct RegisterScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var form = RegisterForm()
    @State private var challenge = TurnstileChallenge()
    @State private var isBusy = false
    /// Fields are marked only after the first try, so nobody is told off for a form they have not filled in yet.
    @State private var hasTried = false

    var body: some View {
        AuthLayout("Create your account") {
            Text("Free for 15 days. No card needed.")
                .type(Typography.body)
                .foregroundStyle(Theme.ink2)
                .textInset()
            PaperCard {
                VStack(alignment: .leading, spacing: 14) {
                    SectionLabel("About you")
                    names
                    TextEntryField("Email address", text: $form.email, kind: .email, problem: problem(.email))
                    TextEntryField("Password", text: $form.password, kind: .newPassword, problem: problem(.password))
                    TextEntryField("Confirm password", text: $form.confirmation, kind: .newPassword, problem: problem(.confirmation))
                }
            }
            PaperCard {
                VStack(alignment: .leading, spacing: 14) {
                    SectionLabel("Your business")
                    TextEntryField("Company name", text: $form.company, prompt: form.defaultCompany, kind: .name)
                    Text("Optional. You can change it later.").type(Typography.meta).foregroundStyle(Theme.mute)
                }
            }
            TurnstileView(challenge: challenge)
            footer
        } bottom: {
            Button { Task { await submit() } } label: {
                if isBusy { KeySpinner(size: 8) } else { Text("Create account") }
            }
            .buttonStyle(.key(.sun, size: .big))
            .disabled(isBusy)
            .accessibilityIdentifier("register-submit")
        }
        .onAppear { app.forgetSession() }
    }

    /// The two names, side by side while the text is small enough for that.
    private var names: some View {
        let line = dynamicType > .xLarge ? AnyLayout(VStackLayout(spacing: 14)) : AnyLayout(HStackLayout(alignment: .top, spacing: 10))
        return line {
            TextEntryField("First name", text: $form.firstName, kind: .name, problem: problem(.firstName))
            TextEntryField("Last name", text: $form.lastName, kind: .name, problem: problem(.lastName))
        }
    }

    /// The terms, and the way to Login for someone who has an account.
    private var footer: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("By creating an account you agree to our terms and privacy policy.")
                .type(Typography.small)
                .foregroundStyle(Theme.mute)
            LegalLinks()
            HStack(spacing: 6) {
                Text("Have an account?").type(Typography.small).foregroundStyle(Theme.mute)
                Button("Sign in", action: signIn).buttonStyle(.link).accessibilityIdentifier("register-login")
            }
        }
        .textInset()
    }

    /// The message for a field, once the user has tried to send the form.
    private func problem(_ field: RegisterForm.Field) -> String? {
        guard hasTried, let problem = form.problem, problem.field == field else { return nil }
        return problem.message
    }

    /// Goes to Login, back to it when that is where the user came from.
    private func signIn() {
        let cameFromLogin = app.router.path.contains(.login)
        app.router.back()
        if !cameFromLogin { app.router.push(.login) }
    }

    /// Checks the form, then registers. The token is spent by any answer from the server, so a failure starts a new check.
    private func submit() async {
        guard !isBusy else { return }
        hasTried = true
        if let problem = form.problem?.message ?? challenge.problem { return await show(problem) }
        isBusy = true
        defer { isBusy = false }
        do {
            try await app.register(firstName: form.firstName.withoutEdgeSpaces, lastName: form.lastName.withoutEdgeSpaces, email: form.email.withoutEdgeSpaces,
                                   password: form.password, company: form.company.withoutEdgeSpaces, turnstileToken: challenge.token ?? "")
        } catch {
            challenge.reset()
            isBusy = false
            await show(error.userMessage)
        }
    }

    /// Shows why registering did not work.
    private func show(_ message: String) async {
        Haptics.warning()
        await app.overlays.message("Oops! Register Error", message)
    }
}

/// The two pages the App Store wants within reach wherever an account or a subscription starts.
struct LegalLinks: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(spacing: 18) {
            Button("Terms of Service") { openURL(AppConfig.Links.termsOfService) }.accessibilityIdentifier("terms")
            Button("Privacy Policy") { openURL(AppConfig.Links.privacyPolicy) }.accessibilityIdentifier("privacy")
        }
        .buttonStyle(.link)
    }
}
