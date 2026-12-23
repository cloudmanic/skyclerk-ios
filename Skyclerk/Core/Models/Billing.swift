//
// Billing.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The two plans sold in the App Store. Raw values are what the server stores.
enum SubscriptionPlan: String, Sendable, CaseIterable {
    case monthly = "Monthly"
    case yearly = "Yearly"

    var productID: String {
        switch self {
        case .monthly: "monthly_6"
        case .yearly: "yearly_60"
        }
    }
}

/// An account's subscription.
struct Billing: Decodable, Sendable, Equatable {
    /// Who collects the money. Unknown values are kept apart so no screen offers a second subscription.
    enum Processor: String, Sendable {
        case none = "None"
        case apple = "Apple In-App"
        case stripe = "Stripe"
        case unknown
    }

    var processor: Processor
    var subscription: String
    var status: String
    var trialExpires: Date?

    /// The paywall can only be left during a trial.
    var isTrial: Bool { status == "Trial" }

    enum CodingKeys: String, CodingKey {
        case subscription, status
        case processor = "payment_processor"
        case trialExpires = "trial_expire"
    }

    /// Creates a subscription directly, for sample data and tests.
    init(processor: Processor, subscription: String, status: String, trialExpires: Date? = nil) {
        self.processor = processor
        self.subscription = subscription
        self.status = status
        self.trialExpires = trialExpires
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        processor = Processor(rawValue: try values.value(.processor, default: "")) ?? .unknown
        subscription = try values.value(.subscription, default: "")
        status = try values.value(.status, default: "")
        trialExpires = try values.setDate(.trialExpires)
    }
}
