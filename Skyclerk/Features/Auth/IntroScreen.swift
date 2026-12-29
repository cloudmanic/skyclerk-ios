//
// IntroScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The first screen of the signed-out flow: what the app does, and the two ways in.
struct IntroScreen: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        AuthLayout("Welcome", headline: "Know where your money goes.") { features } bottom: { keys }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("intro")
    }

    /// The three things the app does, in a line each.
    private var features: some View {
        RowGroup {
            ListRow("Ledger", subtitle: "Every dollar in and out, in one list") { RowIcon(Place.ledger.icon) }
            ListRow("Snap!Clerk", subtitle: "Snap a receipt and we enter it for you") { RowIcon(Place.snapClerk.icon) }
            ListRow("Reports", subtitle: "See how the year is going at a glance") { RowIcon(Place.dashboard.icon) }
        }
    }

    /// The two ways in, the usual one on top.
    private var keys: some View {
        VStack(spacing: 10) {
            Button { app.router.push(.login) } label: { Text("Sign in") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("intro-login")
            Button { app.router.push(.register) } label: { Text("Create a free account") }
                .buttonStyle(.pill(.plain, size: .big))
                .accessibilityIdentifier("intro-register")
        }
    }
}
