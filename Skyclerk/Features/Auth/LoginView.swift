//
// LoginView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Signs in with an email and password. Placeholder.
struct LoginView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        FormPage {
            FormCard { FormTitle(text: Text("Add Your Account"), size: 30, color: .white) }
        } footer: {
            BackFooter { app.router.popToRoot() }
        }
        .onAppear { app.forgetSession() }
    }
}
