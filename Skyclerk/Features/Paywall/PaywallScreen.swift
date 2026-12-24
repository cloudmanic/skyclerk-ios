//
// PaywallScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Offers the subscription, as a pushed screen or as the flow that cannot be left.
/// A placeholder until the screen is built; the forced one can already end the session.
struct PaywallScreen: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Screen("Subscribe") {
            PlaceholderNote()
        } bottom: {
            if app.router.flow == .paywall {
                Button { app.logOut() } label: { Label("Log out", systemImage: "rectangle.portrait.and.arrow.right") }
                    .buttonStyle(.key(.plain, size: .big))
                    .accessibilityIdentifier("logout")
            }
        }
    }
}
