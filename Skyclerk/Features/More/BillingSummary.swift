//
// BillingSummary.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A subscription in words: where it stands, what comes next and what the user can do about it here.
struct BillingSummary: Equatable {
    /// Where a subscription stands.
    enum State: Equatable { case trial(daysLeft: Int), active, pastDue, ended, unknown }

    /// The one thing to do about it.
    enum Action: Equatable {
        case paywall
        /// Apple's own sheet for changing and cancelling.
        case manageApple
        /// The web app, which is the only place that can change a card.
        case web
    }

    static let trialLength = 15

    var state: State
    var billing: Billing

    /// Reads a subscription on a given day.
    init(_ billing: Billing, now: Date = Date()) {
        self.billing = billing
        state = switch billing.status {
        case "Trial": .trial(daysLeft: Self.daysLeft(until: billing.trialExpires, now: now))
        case "Active": .active
        case "Delinquent": .pastDue
        case "Expired": .ended
        default: .unknown
        }
    }

    /// Whole days left, as the web app counts them.
    static func daysLeft(until end: Date?, now: Date) -> Int {
        guard let end else { return 0 }
        return max(0, Int(end.timeIntervalSince(now) / 86_400))
    }

    /// The word beside "Billing" on the More screen.
    var shortStatus: String {
        switch state {
        case let .trial(days): days == 0 ? "Trial ends today" : "\(days) \(days == 1 ? "day" : "days") left"
        case .active: planName
        case .pastDue: "Payment due"
        case .ended: "Ended"
        case .unknown: ""
        }
    }

    /// Where the subscription stands as the headline of the Billing screen.
    var sentence: String {
        if let trouble { return "\(trouble.title)." }
        return switch state {
        case .trial(0): "Your trial ends today."
        case .trial: "Your free trial is on."
        case .active: plan.map { "You’re on the \($0.rawValue) plan." } ?? "Your plan is active."
        case .pastDue, .ended, .unknown: "Billing"
        }
    }

    var plan: SubscriptionPlan? { SubscriptionPlan(rawValue: billing.subscription) }
    var planName: String { plan?.rawValue ?? "Active" }

    /// What the button at the bottom does. Someone who pays by card is never sent to the App Store, which would charge them twice.
    var action: Action {
        switch (state, billing.processor) {
        case (.trial, .none), (.pastDue, .none), (.ended, .none), (.active, .none), (.unknown, .none): .paywall
        case (.ended, .apple), (.trial, .apple): .paywall
        case (_, .apple): .manageApple
        case (_, .stripe), (_, .unknown): .web
        }
    }

    /// The price the web app charges a card. Apple's comes from the App Store.
    var cardPrice: Decimal? { plan.map { $0 == .monthly ? 6 : 60 } }

    /// "Visa ending in 4242", or nil when no card is known.
    var card: String? {
        guard !billing.cardLast4.isEmpty else { return nil }
        return "\(billing.cardBrand.isEmpty ? "Card" : billing.cardBrand) ending in \(billing.cardLast4)"
    }

    /// The headline and the explanation of a subscription that needs attention, or nil when all is well.
    var trouble: (title: String, text: String)? {
        switch (state, billing.processor) {
        case (.ended, .none): ("Your free trial has ended", "Your books are safe. Pick a plan to open them again.")
        case (.ended, .stripe), (.ended, .unknown): ("Your subscription has ended", "Your books are safe. Start it again on the web to go on.")
        case (.ended, .apple): ("Your subscription has ended", "Your books are safe. Pick a plan to go on.")
        case (.pastDue, .apple): ("Apple could not take the payment", "Check the payment method of your Apple account. Your books are safe.")
        case (.pastDue, .none): ("A payment is due", "Your books are safe. Pick a plan to go on.")
        case (.pastDue, _): ("Your last payment did not go through", "Check the card on the web. Your books are safe.")
        default: nil
        }
    }

    /// What closing the account means for the money, or nil when nothing is being paid.
    func closingNote(hasOtherAccounts: Bool) -> String? {
        switch (state, billing.processor) {
        case (.trial, _), (.ended, _), (_, .none): nil
        case (_, .apple): "Apple bills your subscription, and closing the account does not cancel it. Cancel it under Billing first."
        case _ where hasOtherAccounts: "If another account of yours is on the same subscription, that subscription goes on."
        default: "You won't be charged again."
        }
    }

    /// Compares what decides the rest.
    static func == (left: BillingSummary, right: BillingSummary) -> Bool { left.state == right.state && left.billing == right.billing }
}
