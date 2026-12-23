//
// SettingsTabView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Profile, account, subscription, links and sign-out. Placeholder.
struct SettingsTabView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 20) {
            Button("Setup Your Subscription") { app.router.push(.paywall) }
            Button("Logout") { app.logOut() }
                .buttonStyle(SmallButtonStyle(gradient: .footerDanger, weight: .medium, fillsWidth: true))
                .padding(.horizontal, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Palette.settingsPage)
    }
}
