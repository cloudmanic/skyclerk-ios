//
// PlanOffer.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension SubscriptionPlan {
    /// The word after the price, e.g. "a year".
    var period: String { self == .monthly ? "a month" : "a year" }

    /// How much cheaper a year is than twelve months, in whole percent and never rounded up. Nil when it is not cheaper.
    static func yearlySaving(_ amounts: [SubscriptionPlan: Decimal]) -> Int? {
        guard let month = amounts[.monthly], let year = amounts[.yearly], month > 0 else { return nil }
        let share = (month * 12 - year) / (month * 12) * 100
        let percent = Int(NSDecimalNumber(decimal: share).doubleValue.rounded(.down))
        return percent > 0 ? percent : nil
    }
}

/// The words at the top of the paywall, which depend on why it is shown.
struct PaywallPitch: Equatable {
    var headline: String
    var detail: String

    /// Picks the words for a subscription, or neutral ones while it is not known.
    init(_ billing: Billing?, now: Date = Date()) {
        switch billing?.status {
        case "Trial":
            headline = "Keep the books going."
            let seconds = billing?.trialExpires?.timeIntervalSince(now) ?? 0
            let days = Int((seconds / 86_400).rounded(.up))
            detail = days > 0 ? "Your free trial has \(days) \(days == 1 ? "day" : "days") left. Pick a plan and nothing changes."
                : "Pick a plan and nothing changes."
        case "Expired":
            headline = "It’s time to choose a plan."
            detail = "Your free trial is over. We hope you have enjoyed Skyclerk. Pick a plan and carry on where you left off."
        case "Delinquent":
            headline = "It’s time to choose a plan."
            detail = "Your last payment did not go through. Pick a plan and carry on where you left off."
        default:
            headline = "One price, everything included."
            detail = "Pick the plan that suits you. You can cancel any time."
        }
    }
}
