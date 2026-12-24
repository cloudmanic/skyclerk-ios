//
// IntroScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The first screen of the signed-out flow: the sign, what the app does, and the two ways in.
struct IntroScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout

    var body: some View {
        Group {
            if layout == .compact {
                narrow
            } else {
                AuthLayout("Welcome") { features } bottom: { keys }
            }
        }
        .background(Theme.paper.ignoresSafeArea())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("intro")
    }

    /// One column: the sign on top, the keys at the bottom.
    private var narrow: some View {
        ScrollView {
            VStack(spacing: 0) {
                WelcomeSign().padding(.top, 18)
                pitch.padding(.top, 24)
                features.padding(.top, 18)
            }
            .padding(.horizontal, Metrics.gutter)
            .padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            keys.padding(.horizontal, Metrics.gutter).padding(.vertical, 10).background {
                // On a short screen the list fades out under the keys instead of colliding with them.
                LinearGradient(stops: [.init(color: Theme.paper.opacity(0), location: 0), .init(color: Theme.paper, location: 0.22)],
                               startPoint: .top, endPoint: .bottom)
                    .padding(.top, -14)
                    .ignoresSafeArea(edges: .bottom)
            }
        }
    }

    private var pitch: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Know where your money goes.").type(Typography.headline).foregroundStyle(Theme.ink)
            Text("Simple bookkeeping for small businesses.").type(Typography.body).foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textInset()
    }

    private var features: some View {
        GroupCard {
            ListRow("Ledger", subtitle: "Every dollar in and out, in one list") { IconTile(Place.ledger.icon) }
            ListRow("Snap!Clerk", subtitle: "Snap a receipt and we enter it for you") { IconTile(Place.snapClerk.icon) }
            ListRow("Reports", subtitle: "See how the year is going at a glance") { IconTile("chart.bar") }
        }
    }

    private var keys: some View {
        VStack(spacing: 10) {
            Button { app.router.push(.login) } label: { Text("Sign in") }
                .buttonStyle(.key(.sun, size: .big))
                .accessibilityIdentifier("intro-login")
            Button { app.router.push(.register) } label: { Text("Create a free account") }
                .buttonStyle(.key(.plain, size: .big))
                .accessibilityIdentifier("intro-register")
        }
    }
}
