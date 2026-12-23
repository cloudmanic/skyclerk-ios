//
// PaywallView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Sells the two subscriptions. Shown pushed from Settings, and as its own flow when payment is due. Placeholder.
struct PaywallView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    var body: some View {
        FormPage(background: .dark) {
            FormTitle(text: Text("Skyclerk Upgrade"), size: 31, color: .white)
        } footer: {
            BackFooter { app.leavePaywall() }
        }
    }
}
