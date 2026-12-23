//
// PaywallView.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Sells the two subscriptions. Shown pushed from Settings, and as its own flow when payment is due.
struct PaywallView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    /// Only a trial can go on without paying, so there is no way back until the server says it is one.
    @State private var canLeave = false
    @State private var isBuying = false

    var body: some View {
        GeometryReader { page in
            ScrollView {
                VStack(spacing: 0) {
                    PaywallCard().padding(.top, PaywallCard.top).padding(.bottom, 20)
                    planButton(.monthly).padding(.bottom, 20)
                    planButton(.yearly).padding(.bottom, 20)
                    closingText
                }
                .padding(.bottom, 120)
                .frame(maxWidth: .infinity)
                // The lighter gray covers at least a screen; pulling further shows the darker page.
                .frame(minHeight: page.size.height + page.safeAreaInsets.top + page.safeAreaInsets.bottom, alignment: .top)
                .background(Palette.paywallPage)
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: canLeave ? .top : .vertical)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if canLeave { BackFooter { app.leavePaywall() } }
        }
        .pageBackground(.dark)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("paywall")
        .task { await loadBilling() }
    }

    /// One of the two buttons, with the App Store's price.
    private func planButton(_ plan: SubscriptionPlan) -> some View {
        Button { Task { await buy(plan) } } label: {
            Text("Choose \(plan.rawValue) - \(app.purchases.prices[plan] ?? "")".uppercased()).offset(y: 1 / 3)
        }
        .buttonStyle(GradientButtonStyle(gradient: .success, height: 50, glows: false))
        .frame(width: 321)
        // Centered it would start on half a point, which the hybrid rounds up.
        .offset(x: 0.5)
        .accessibilityIdentifier("buy-\(plan.rawValue)")
    }

    private var closingText: some View {
        VStack(spacing: 16) {
            Text("It's Time To Choose a Plan").ionicFont(16, .bold).frame(height: 18)
            Text("We hope you’ve enjoyed Skyclerk!").ionicFont(16).frame(height: 18)
            HStack(spacing: 0) {
                link("Privacy Policy", AppConfig.Links.privacyPolicy)
                Text(" | ").ionicFont(16)
                link("Terms of Service", AppConfig.Links.termsOfService)
            }
            .frame(height: 18)
        }
        .offset(y: 1 / 3)
        .foregroundStyle(.white)
    }

    /// A blue text that opens a page in the browser.
    private func link(_ title: String, _ url: URL) -> some View {
        Button { openURL(url) } label: { Text(title).underline().ionicFont(16).foregroundStyle(Palette.primary) }
            .buttonStyle(TextButtonStyle())
    }

    /// Finds out whether the paywall may be left. An account that already pays some other way has nothing to buy here.
    private func loadBilling() async {
        guard let billing = try? await app.api.billing() else { return }
        canLeave = billing.isTrial
        if billing.processor != .none { app.leavePaywall() }
    }

    /// Buys a plan. The purchase service takes the user Home on success; closing the App Store sheet is not an error.
    private func buy(_ plan: SubscriptionPlan) async {
        guard !isBuying else { return }
        isBuying = true
        defer { isBuying = false }
        do {
            _ = try await app.purchases.buy(plan)
        } catch {
            await app.overlays.message("Oops!", error.purchaseMessage)
        }
    }
}
