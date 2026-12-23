//
// LoginView.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Signs in with an email and password.
struct LoginView: View {
    @Environment(AppModel.self) private var app
    @State private var email = ""
    @State private var password = ""
    @State private var isBusy = false

    var body: some View {
        GeometryReader { page in
            FormPage {
                FormCard {
                    FormTitle(text: Text("Add Your Account"), size: 30, color: .white).frame(height: 50)
                    CredentialField(label: "Email Address *", text: $email, kind: .email).textContentType(.username)
                    CredentialField(label: "Password *", text: $password, kind: .password).textContentType(.password)
                    submitButton
                    // The hybrid reserves 30% of the screen here, status bar and footer included.
                    registerOffer.frame(height: 0.3 * (page.size.height + page.safeAreaInsets.top + page.safeAreaInsets.bottom))
                }
            } footer: {
                BackFooter { app.router.popToRoot() }
            }
        }
        .onAppear { app.forgetSession() }
    }

    private var submitButton: some View {
        Button { Task { await submit() } } label: {
            HStack(spacing: 5) {
                Image(.plus)
                Text("Add Your Skyclerk Account").offset(y: 1 / 3)
            }
        }
        .buttonStyle(GradientButtonStyle(gradient: .light))
        .padding(.horizontal, 2)
        .padding(.vertical, 16)
        .accessibilityIdentifier("login-submit")
    }

    private var registerOffer: some View {
        VStack(spacing: 4) {
            Text("Don’t have an account?").ionicFont(16).foregroundStyle(.white).frame(height: 18).offset(y: -1 / 3)
            Button { app.router.push(.register) } label: {
                // A little looser than -0.03em, which is how the hybrid's web view renders it.
                Text("Register for a Skyclerk account now!").tracking(-0.36)
                    .ionicFont(13, .medium)
                    .foregroundStyle(Palette.link)
                    .frame(height: 27.3)
                    .offset(y: -2 / 3)
            }
            .buttonStyle(TextButtonStyle())
            .accessibilityIdentifier("login-register")
        }
        .padding(.bottom, 4)
    }

    /// Signs in. The fields keep their text after an error, and a second tap while waiting does nothing.
    private func submit() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await app.logIn(email: email, password: password)
        } catch {
            await app.overlays.message("Oops! Login Error", error.userMessage)
        }
    }
}
