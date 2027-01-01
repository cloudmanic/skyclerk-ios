//
// PaywallScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Offers the subscription, as a pushed screen or as the flow that cannot be left when payment is due.
struct PaywallScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase
    @State private var billing: Billing?
    @State private var plan = SubscriptionPlan.yearly
    @State private var isBusy = false

    private var isForced: Bool { app.router.flow == .paywall }
    private var saving: Int? { SubscriptionPlan.yearlySaving(app.purchases.amounts) }

    var body: some View {
        Screen("Subscribe", width: .regular, hidesHeadline: true, placement: .side) {
            pitch
        } content: {
            VStack(alignment: .leading, spacing: 12) {
                RowGroup("Choose a plan") {
                    ForEach([SubscriptionPlan.yearly, .monthly], id: \.self) { option in
                        PlanRow(plan: option, price: price(option), saving: option == .yearly ? saving : nil, isOn: plan == option) {
                            plan = option
                        }
                    }
                }
                terms
            }
            PaywallFeatures()
            PaywallQuestions()
            if isForced { wayOut }
        } bottom: {
            // A pushed paywall has its Back link; only a trial may leave the forced one.
            if isForced, billing?.isTrial == true {
                Button("Not now") { app.leavePaywall() }
                    .buttonStyle(.pill(.plain, size: .big, fills: false))
                    .accessibilityIdentifier("paywall-later")
            }
            Button { Task { await buy() } } label: {
                if isBusy { ButtonSpinner(size: 8) } else { Text("Subscribe for \(price(plan)) \(plan.period)") }
            }
            .buttonStyle(.pill(.main, size: .big))
            .disabled(isBusy)
            .accessibilityIdentifier("subscribe")
        }
        .environment(\.switchAccount, app.hasSeveralAccounts ? SwitchAccountAction { Task { await switchAccount() } } : nil)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("paywall")
        .task { await app.purchases.loadProducts() }
        // Coming back to the app checks again, since the account may have been paid for on the website meanwhile.
        .task(id: scenePhase) { if scenePhase == .active { await loadBilling() } }
    }

    // MARK: Parts

    /// Why the paywall is here, the chosen plan's price under the highlighter, and what happens next.
    private var pitch: some View {
        let words = PaywallPitch(billing)
        return VStack(alignment: .leading, spacing: 10) {
            Text(words.headline)
                .type(Typography.titleSmall)
                .foregroundStyle(Theme.heroInk)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            // The App Store may still be looking the price up, and an empty swipe would look broken.
            if !price(plan).isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Figure(price(plan), style: Typography.moneyHuge)
                    Text(plan == .yearly ? saving.map { "A year · save \($0)%" } ?? "A year" : "A month")
                        .type(Typography.verb)
                        .foregroundStyle(Theme.heroInk)
                }
            }
            Text(words.detail).type(Typography.body).foregroundStyle(Theme.heroInk2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 8)
    }

    /// What the App Store requires beside a subscription: how it renews, restoring, and the two pages.
    private var terms: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Charged to your Apple account. It renews every \(plan == .monthly ? "month" : "year") until you cancel in your Apple account settings.")
                .type(Typography.small)
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Button("Restore purchases") { Task { await restore() } }
                .buttonStyle(.link)
                .disabled(isBusy)
                .accessibilityIdentifier("restore")
            LegalLinks()
        }
    }

    /// The ways out for someone who does not want to pay.
    private var wayOut: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel("Not for you?")
            Text("Sign out and come back later, or cancel your account and delete its data.")
                .type(Typography.small)
                .foregroundStyle(Theme.ink2)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { wayOutKeys }
                VStack(alignment: .leading, spacing: 10) { wayOutKeys }
            }
            if app.hasSeveralAccounts {
                Button { Task { await switchAccount() } } label: { Label("Switch to another account", systemImage: "arrow.right") }
                    .buttonStyle(.link)
                    .accessibilityIdentifier("paywall-switch")
            }
        }
    }

    /// Leaving for now, and leaving for good.
    @ViewBuilder private var wayOutKeys: some View {
        Button("Log out") { app.logOut() }.buttonStyle(.pill()).accessibilityIdentifier("logout")
        Button("Cancel my account") { Task { await cancelAccount() } }.buttonStyle(.pill(.danger)).accessibilityIdentifier("cancel-account")
    }

    /// The App Store's price for a plan.
    private func price(_ plan: SubscriptionPlan) -> String { app.purchases.prices[plan] ?? "" }

    // MARK: Actions

    /// Finds out whether the paywall may be left. An account that already pays some other way has nothing to buy here.
    private func loadBilling() async {
        guard let loaded = try? await app.api.billing() else { return }
        billing = loaded
        // The purchase itself also closes the paywall, and must not close the screen below it too.
        guard loaded.processor != .none, isForced || app.router.path.last == .paywall else { return }
        app.leavePaywall()
    }

    /// Buys the chosen plan. The purchase service closes the paywall on success; closing the App Store sheet is not an error.
    private func buy() async {
        await run {
            guard try await app.purchases.buy(plan) == .pending else { return }
            await app.overlays.message("Waiting for approval", "Your plan starts as soon as the purchase is approved.")
        }
    }

    /// Finds a subscription this Apple account already pays for.
    private func restore() async {
        await run {
            guard try await !app.purchases.restore() else { return }
            await app.overlays.message("Nothing to restore", "We could not find a Skyclerk subscription for this Apple account.")
        }
    }

    /// Runs one App Store action at a time and shows its error.
    private func run(_ action: () async throws -> Void) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await action()
        } catch {
            guard !error.isPurchaseCancelled else { return }
            Haptics.warning()
            await app.overlays.message("Oops!", error.purchaseMessage)
        }
    }

    /// Opens another account's books. The server says again when payment is due there too.
    private func switchAccount() async {
        let current = app.session.accountID
        await app.pickAccount()
        if app.session.accountID != current { app.leavePaywall() }
    }

    /// Deletes the account after asking, then opens another one or signs out.
    private func cancelAccount() async {
        let name = app.activeAccount?.name ?? "this account"
        guard await app.overlays.confirm("Cancel your account?", "Are you sure you want to delete \(name)? All of its data will be lost forever.",
                                         cancel: "Keep it", confirm: "Delete", isDestructive: true) else { return }
        do {
            let left = try await app.overlays.withLoading("Closing your account…") { try await app.api.deleteAccount() }
            await app.overlays.message("Account deleted", "Your account was successfully deleted.")
            await app.accountClosed(left: left)
            if isForced { app.leavePaywall() }
        } catch {
            await app.overlays.message("Oops!", error.userMessage)
        }
    }
}
