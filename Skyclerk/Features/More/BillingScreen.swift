//
// BillingScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import StoreKit
import SwiftUI

/// The subscription, how it is paid and what was paid so far. For the owner only.
struct BillingScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @State private var billing = AccountLoader<Billing>()
    @State private var history = AccountLoader<[BillingInvoice]>()
    @State private var showsAppleSheet = false

    var body: some View {
        let summary = app.isAccountOwner ? billing.value.map { BillingSummary($0) } : nil
        Screen("Billing", headline: summary?.sentence, trailing: app.activeAccount?.name) {
            if let summary { BillingStatus(summary: summary) }
        } content: {
            if app.user != nil, !app.isAccountOwner {
                EmptyState(icon: "lock", title: "For the owner only", message: "The owner of this account looks after the subscription.")
            } else {
                LoadedContent(billing, loading: "Loading your subscription…", retry: load) { billing in
                    payment(BillingSummary(billing))
                    invoices
                }
            }
        } bottom: {
            if app.isAccountOwner, let value = billing.value { key(BillingSummary(value)) }
        }
        // Prices and history are always US dollars, whatever the books are kept in.
        .environment(\.moneyAccount, nil)
        .manageSubscriptionsSheet(isPresented: $showsAppleSheet)
        .task(id: "\(app.booksVersion) \(app.isAccountOwner)") { await load() }
        .onChange(of: showsAppleSheet) { _, isOpen in if !isOpen { Task { await load() } } }
    }

    /// The card, the next payment, and where they are changed.
    @ViewBuilder private func payment(_ summary: BillingSummary) -> some View {
        switch summary.billing.processor {
        case .stripe:
            FormSection("Payment", hint: "The card and the plan are changed on the web, not in the app.") {
                InfoRow("Card", summary.card, placeholder: "Not known")
                if summary.state == .active, let date = summary.billing.periodEnds {
                    InfoRow("Next payment") {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            if let price = summary.cardPrice {
                                MoneyText(price, sign: .none, tone: .inherit, style: Typography.field).foregroundStyle(Theme.ink)
                            }
                            Text(MoreDate.day(date)).type(Typography.label).foregroundStyle(Theme.ink2)
                        }
                    }
                }
            }
        case .apple:
            LooseText("Apple takes the payments. You can change the plan or cancel it there at any time.")
        case .unknown:
            LooseText("This subscription is looked after on the web, not in the app.")
        case .none:
            if case .trial = summary.state {
                LooseText("Everything works during the trial. If you do nothing, it simply ends, and nothing is charged.")
            }
        }
    }

    /// The trial and every payment. It has its own loading and error, so a slow history does not hold up the rest.
    private var invoices: some View {
        RowGroup("History") {
            LoadedContent(history, loading: "Loading the history…", retry: loadHistory) { rows in
                if rows.isEmpty {
                    LooseText("Nothing here yet.").frame(minHeight: 54)
                } else {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in invoice(row) }
                }
            }
        }
    }

    /// One line of the history, with its PDF when there is one.
    private func invoice(_ row: BillingInvoice) -> some View {
        let method = row.paymentMethod.isEmpty ? "" : " · \(row.paymentMethod)"
        return VStack(alignment: .leading, spacing: 0) {
            ListRow(row.transaction, subtitle: MoreDate.day(row.date) + method) { EmptyView() } trailing: {
                if row.amount == 0 { Text("Free").type(Typography.smallStrong).foregroundStyle(Theme.ink2) } else {
                    MoneyText(row.amount, sign: .negative, tone: .inherit).foregroundStyle(Theme.ink)
                }
            }
            if let url = row.invoiceURL {
                Button { openURL(url) } label: { Label("Open the invoice", systemImage: "arrow.up.right") }
                    .buttonStyle(.link)
            }
        }
    }

    /// The one thing to do about this subscription.
    @ViewBuilder private func key(_ summary: BillingSummary) -> some View {
        switch summary.action {
        case .paywall:
            Button(summary.trouble == nil ? "Upgrade" : "See the plans") { app.router.push(.paywall) }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("upgrade")
        case .manageApple:
            Button("Manage subscription") { showsAppleSheet = true }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("manage-subscription")
        case .web:
            Button { openURL(AppConfig.Links.webBilling) } label: { Label("Open billing on the web", systemImage: "arrow.up.right") }
                .buttonStyle(.pill(summary.trouble == nil ? .plain : .main, size: .big))
                .accessibilityIdentifier("web-billing")
        }
    }

    /// Loads the subscription and the history.
    private func load() async {
        if app.user == nil { await app.refresh() }
        guard app.isAccountOwner else { return }
        async let first: Void = billing.load(app) { try await app.api.billing() }
        async let second: Void = loadHistory()
        _ = await (first, second)
    }

    /// Loads the history, newest first. The server puts the trial before everything else.
    private func loadHistory() async {
        await history.load(app) { try await app.api.billingHistory().sorted { $0.date > $1.date } }
    }
}

/// The figure under the sentence in the hero: the days left in the trial or the price, or what is wrong, in red pen.
private struct BillingStatus: View {
    var summary: BillingSummary
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let trouble = summary.trouble {
                PenWord(summary.state == .ended ? "Ended" : "Payment due", .red)
                Text(trouble.text).type(Typography.body).foregroundStyle(Theme.heroInk2)
            } else if case let .trial(days) = summary.state {
                if days > 0 { figure("\(days)", days == 1 ? "day left" : "days left") }
                if let trialEnd { Text(trialEnd).type(Typography.body).foregroundStyle(Theme.heroInk2) }
            } else {
                if let price { figure(price.amount, price.period) }
                if summary.state == .active {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        PenWord("Active", .green)
                        if summary.billing.processor == .apple {
                            Text("Managed by Apple").type(Typography.body).foregroundStyle(Theme.heroInk2)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityIdentifier(summary.trouble == nil ? "billing-status" : "billing-trouble")
    }

    /// The one figure of the screen on the highlighter, with its unit after it.
    private func figure(_ text: String, _ unit: String) -> some View {
        HStack(alignment: .bottom, spacing: 10) {
            Figure(text, style: Typography.moneyHuge.sized(62))
            Text(unit).type(Typography.verb).foregroundStyle(Theme.heroInk).lineLimit(1).fixedSize().padding(.bottom, 10)
        }
    }

    /// The last day of the trial in words.
    private var trialEnd: String? { summary.billing.trialExpires.map { "Your trial runs until \(MoreDate.day($0))." } }

    /// "$6.00" and "a month", in the App Store's price for those who pay there.
    private var price: (amount: String, period: String)? {
        guard let plan = summary.plan else { return nil }
        let amount: String? = switch summary.billing.processor {
        case .apple: app.purchases.prices[plan]
        case .stripe: summary.cardPrice.map(Money.cents)
        default: nil
        }
        return amount.map { ($0, plan == .monthly ? "a month" : "a year") }
    }

    /// All of it for VoiceOver, which reads the headline as the plain name of the screen.
    private var spoken: String {
        var parts = [summary.sentence]
        if let trouble = summary.trouble {
            parts.append(trouble.text)
        } else if case let .trial(days) = summary.state {
            if days > 0 { parts.append("\(days) \(days == 1 ? "day" : "days") left.") }
            if let trialEnd { parts.append(trialEnd) }
        } else {
            if let price { parts.append("\(price.amount) \(price.period).") }
            if summary.state == .active, summary.billing.processor == .apple { parts.append("Managed by Apple.") }
        }
        return parts.joined(separator: " ")
    }
}
