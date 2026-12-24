//
// PaywallTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import StoreKit
import Testing
@testable import Skyclerk

/// The words and numbers on the paywall.
struct PaywallTests {
    /// The saving comes from the prices, is never rounded up, and is left out when there is none.
    @Test func saving() {
        #expect(SubscriptionPlan.yearlySaving([.monthly: 6, .yearly: 60]) == 16)
        #expect(SubscriptionPlan.yearlySaving([.monthly: 10, .yearly: 60]) == 50)
        #expect(SubscriptionPlan.yearlySaving([.monthly: 5, .yearly: 60]) == nil)
        #expect(SubscriptionPlan.yearlySaving([.monthly: 5, .yearly: 70]) == nil)
        #expect(SubscriptionPlan.yearlySaving([.monthly: 0, .yearly: 60]) == nil)
        #expect(SubscriptionPlan.yearlySaving([.yearly: 60]) == nil)
    }

    /// A trial says how long it still runs; the others say why the paywall is there.
    @Test func pitch() {
        let now = Date(timeIntervalSince1970: 0)
        func trial(_ days: Double) -> PaywallPitch {
            PaywallPitch(Billing(processor: .none, subscription: "", status: "Trial", trialExpires: now.addingTimeInterval(days * 86_400)), now: now)
        }
        #expect(trial(11.5).detail.contains("12 days left"))
        #expect(trial(0.5).detail.contains("1 day left"))
        #expect(!trial(-1).detail.contains("left"))
        #expect(PaywallPitch(Billing(processor: .none, subscription: "", status: "Expired")).detail.contains("trial is over"))
        #expect(PaywallPitch(Billing(processor: .none, subscription: "", status: "Delinquent")).detail.contains("payment did not go through"))
        #expect(PaywallPitch(nil).headline == "One price, everything included.")
    }

    /// Closing the App Store's dialog is not an error; everything else has a message.
    @Test func purchaseErrors() {
        #expect(StoreKitError.userCancelled.isPurchaseCancelled)
        #expect(!StoreKitError.unknown.isPurchaseCancelled)
        #expect(!APIError.network.isPurchaseCancelled)
        #expect(PurchaseService.Failure.productUnavailable.purchaseMessage.hasPrefix("This subscription is not available"))
        #expect(APIError.network.purchaseMessage == APIError.network.userMessage)
    }
}
