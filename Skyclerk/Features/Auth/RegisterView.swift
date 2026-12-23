//
// RegisterView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Creates a user. Placeholder that already hosts the security check.
struct RegisterView: View {
    @Environment(AppModel.self) private var app
    @State private var challenge = TurnstileChallenge()

    var body: some View {
        FormPage {
            FormCard {
                FormTitle(text: Text("Create your \(Text("FREE").foregroundStyle(Palette.link))\nSkyClerk Account"),
                          color: Palette.incomeTitle)
                TurnstileView(challenge: challenge)
            }
        } footer: {
            BackFooter { app.router.popToRoot() }
        }
        .onAppear { app.forgetSession() }
    }
}
