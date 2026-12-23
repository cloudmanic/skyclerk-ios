//
// SettingsTabView.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Profile, account, subscription, links and sign-out.
struct SettingsTabView: View {
    @Environment(AppModel.self) private var app

    var body: some View { SettingsList(model: SettingsModel(app: app)) }
}

/// The scrolling page. Its model lives as long as the tab is open, so every visit loads fresh data.
private struct SettingsList: View {
    @State var model: SettingsModel
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                accountSection
                supportSection
                SettingsSection(title: "Documents") {
                    SettingsRow(title: "Privacy Policy") { openURL(AppConfig.Links.privacyPolicy) }
                    SettingsRow(title: "Terms of Service") { openURL(AppConfig.Links.termsOfService) }
                }
                SettingsSection(title: "App Info") { SettingsVersionRow() }
                Button("Logout") { app.logOut() }
                    .buttonStyle(SmallButtonStyle(gradient: .footerDanger, weight: .medium, fillsWidth: true))
                    .padding(.horizontal, 18)
                    .padding(.top, 16)
                    .accessibilityIdentifier("logout")
            }
            .padding(.top, 30)
            .padding(.bottom, 25)
        }
        .scrollIndicators(.hidden)
        .background(Palette.settingsPage)
        .task { await model.load() }
    }

    private var accountSection: some View {
        SettingsSection(title: "Account") {
            SettingsRow(title: "User Profile") { run(model.editProfile) }
            SettingsRow(title: "Account Name") { run(model.renameAccount) }
            SettingsRow(title: "Change Password") { run(model.changePassword) }
            switch model.billing?.processor {
            case .apple?:
                SettingsRow(title: "Manage Subscription") { openURL(AppConfig.Links.appleSubscriptions) }
            case .stripe?:
                SettingsRow(title: "Manage Subscription") {
                    run { if await model.offersWebBilling() { openURL(AppConfig.Links.webBilling) } }
                }
            case Billing.Processor.none?:
                SettingsRow(title: "Setup Your Subscription") { app.router.push(.paywall) }
            case .unknown?, nil:
                EmptyView()
            }
        }
    }

    private var supportSection: some View {
        SettingsSection(title: "Support") {
            SettingsRow(title: "Help Center") { openURL(AppConfig.Links.helpCenter) }
            SettingsRow(title: "Contact Support") { openURL(AppConfig.Links.contactSupport) }
            SettingsRow(title: "Close My Account") { run(model.closeAccount) }
        }
    }

    /// Starts a dialog from a tap.
    private func run(_ action: @escaping @MainActor () async -> Void) { Task { await action() } }
}
