//
// MoreScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The last place: settings, people and the way out. A placeholder until the screen is built,
/// but it already reaches every settings screen and can end the session.
struct MoreScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout

    var body: some View {
        Screen("More", trailing: app.session.email, width: .wide) {
            Columns {
                VStack(spacing: 14) {
                    if app.hasSeveralAccounts {
                        GroupCard("Account", tone: .current) {
                            NavRow(app.activeAccount?.name ?? "Account", subtitle: "Switch to another account", icon: "building.2") {
                                Task { await app.pickAccount() }
                            }
                        }
                    }
                    GroupCard("You") {
                        NavRow("Profile", icon: "person") { app.router.push(.profile) }
                        NavRow("Password", icon: "lock") { app.router.push(.password) }
                    }
                    GroupCard("Help") {
                        NavRow("Support", icon: "questionmark.circle") { app.router.push(.support) }
                    }
                }
                GroupCard("Your business") {
                    NavRow("Account", icon: "building.2") { app.router.push(.accountSettings) }
                    NavRow("Users", icon: "person.2") { app.router.push(.users) }
                    NavRow("Contacts", icon: "person.crop.square") { app.router.push(.contacts) }
                    NavRow("Categories & Labels", icon: "tag") { app.router.push(.categoriesAndLabels) }
                    NavRow("Billing", icon: "creditcard") { app.router.push(.billing) }
                }
            }
            Button { app.logOut() } label: { Label("Log out", systemImage: "rectangle.portrait.and.arrow.right") }
                .buttonStyle(.key(.plain, fills: layout == .compact))
                .padding(.top, 6)
                .accessibilityIdentifier("logout")
        }
    }
}
