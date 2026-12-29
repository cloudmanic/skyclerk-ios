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
    /// The card and period are only known for subscriptions paid through Stripe.
    var cardBrand: String
    var cardLast4: String
    var periodEnds: Date?

    /// The paywall can only be left during a trial.
    var isTrial: Bool { status == "Trial" }

    enum CodingKeys: String, CodingKey {
        case subscription, status
        case processor = "payment_processor"
        case trialExpires = "trial_expire"
        case cardBrand = "card_brand"
        case cardLast4 = "card_last_4"
        case periodEnds = "current_period_end"
    }

    /// Creates a subscription directly, for sample data and tests.
    init(processor: Processor, subscription: String, status: String, trialExpires: Date? = nil,
         cardBrand: String = "", cardLast4: String = "", periodEnds: Date? = nil) {
        self.processor = processor
        self.subscription = subscription
        self.status = status
        self.trialExpires = trialExpires
        self.cardBrand = cardBrand
        self.cardLast4 = cardLast4
        self.periodEnds = periodEnds
    }

    /// Tolerates missing optional fields.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        processor = Processor(rawValue: try values.value(.processor, default: "")) ?? .unknown
        subscription = try values.value(.subscription, default: "")
        status = try values.value(.status, default: "")
        trialExpires = try values.setDate(.trialExpires)
        cardBrand = try values.value(.cardBrand, default: "")
        cardLast4 = try values.value(.cardLast4, default: "")
        periodEnds = try values.setDate(.periodEnds)
    }
}

/// One line of the billing history: the trial, a payment or a refund (negative). Always in US dollars.
struct BillingInvoice: Decodable, Sendable, Equatable {
    var date: Date
    var amount: Decimal
    var transaction: String
    var paymentMethod: String
    /// The PDF, when there is one.
    var invoiceURL: URL?

    enum CodingKeys: String, CodingKey {
        case date, amount, transaction
        case paymentMethod = "payment_method"
        case invoiceURL = "invoice_url"
    }

    /// Tolerates missing fields and an empty link.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        date = try values.value(.date, default: Date())
        amount = try values.cents(.amount)
        transaction = try values.value(.transaction, default: "")
        paymentMethod = try values.value(.paymentMethod, default: "")
        invoiceURL = URL(string: try values.value(.invoiceURL, default: ""))
    }
}
