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
        Screen("Billing", trailing: app.activeAccount?.name, width: .wide) {
            if app.user != nil, !app.isAccountOwner {
                EmptyState(icon: "lock", title: "For the owner only", message: "The owner of this account looks after the subscription.")
            } else {
                LoadedContent(billing, loading: "Loading your subscription…", retry: load) { billing in
                    let summary = BillingSummary(billing)
                    Columns {
                        VStack(spacing: 14) {
                            if let trouble = summary.trouble { troubleCard(trouble, isEnded: summary.state == .ended) } else { BillingTill(summary: summary) }
                            payment(summary)
                        }
                        historyCard
                    }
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

    /// What went wrong, in place of the dark card.
    private func troubleCard(_ trouble: (title: String, text: String), isEnded: Bool) -> some View {
        Slip {
            VStack(alignment: .leading, spacing: 10) {
                PenWord(isEnded ? "Ended" : "Payment due", .red)
                Text(trouble.title).type(Typography.headline).foregroundStyle(Theme.ink)
                Text(trouble.text).type(Typography.body).foregroundStyle(Theme.ink2)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("billing-trouble")
    }

    /// The card, the next payment, and where they are changed.
    @ViewBuilder private func payment(_ summary: BillingSummary) -> some View {
        switch summary.billing.processor {
        case .stripe:
            PaperCard {
                VStack(alignment: .leading, spacing: 0) {
                    SectionLabel("Payment").padding(.bottom, 12)
                    InfoRow("Card", summary.card, placeholder: "Not known")
                    if summary.state == .active, let date = summary.billing.periodEnds {
                        InfoRow("Next payment") {
                            VStack(alignment: .trailing, spacing: 2) {
                                if let price = summary.cardPrice { MoneyText(price, sign: .none, tone: .inherit).foregroundStyle(Theme.ink) }
                                Text(MoreDate.day(date)).type(Typography.meta).foregroundStyle(Theme.ink2)
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    Text("The card and the plan are changed on the web, not in the app.")
                        .type(Typography.small).foregroundStyle(Theme.ink2).padding(.top, 6)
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
    private var historyCard: some View {
        RowGroup("History") {
            LoadedContent(history, loading: "Loading the history…", retry: loadHistory) { rows in
                if rows.isEmpty {
                    Text("Nothing here yet.").type(Typography.small).foregroundStyle(Theme.ink2).frame(maxWidth: .infinity, minHeight: 54)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                            if index > 0 { RowRule() }
                            invoice(row)
                        }
                    }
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
                    .padding(.leading, 12)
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

/// The dark card with the days left in the trial, or the plan and its price.
private struct BillingTill: View {
    var summary: BillingSummary
    @Environment(AppModel.self) private var app

    var body: some View {
        TillCard {
            VStack(alignment: .leading, spacing: 10) {
                switch summary.state {
                case let .trial(days): trial(days)
                default: plan
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("billing-status")
    }

    /// The days left, big, over a meter that empties.
    @ViewBuilder private func trial(_ days: Int) -> some View {
        SectionLabel("Free trial")
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(days)").type(Typography.moneyHuge).foregroundStyle(Theme.sun)
            Text(days == 0 ? "days left. It ends today." : days == 1 ? "day left" : "days left").type(Typography.name)
        }
        GeometryReader { bar in
            Capsule().fill(Theme.rule)
            Capsule().fill(Theme.sun).frame(width: max(8, bar.size.width * min(1, CGFloat(days) / CGFloat(BillingSummary.trialLength))))
        }
        .frame(height: 8)
        .accessibilityHidden(true)
        if let end = summary.billing.trialExpires {
            Text("Your trial runs until \(MoreDate.day(end)).").type(Typography.small).foregroundStyle(Theme.sky)
        }
    }

    /// The plan with its price.
    @ViewBuilder private var plan: some View {
        HStack {
            SectionLabel("Your plan")
            Spacer(minLength: 8)
            if summary.state == .active { PenWord("Active", .green) }
        }
        Text(summary.planName).type(Typography.title).foregroundStyle(Theme.sun)
        if let price { Text(price).type(Typography.body) }
        if summary.billing.processor == .apple { Text("Managed by Apple").type(Typography.small).foregroundStyle(Theme.sky) }
    }

    /// "$6.00 a month", in the App Store's price for those who pay there.
    private var price: String? {
        guard let plan = summary.plan else { return nil }
        let amount: String? = switch summary.billing.processor {
        case .apple: app.purchases.prices[plan]
        case .stripe: summary.cardPrice.map(Money.cents)
        default: nil
        }
        return amount.map { "\($0) \(plan == .monthly ? "a month" : "a year")" }
    }
}
