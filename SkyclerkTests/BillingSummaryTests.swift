//
// BillingSummaryTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Covers how each state of a subscription is described and what it offers.
@MainActor
struct BillingSummaryTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// Days are counted down in whole ones and never below zero.
    @Test(arguments: [(15.0, 15), (10.9, 10), (0.5, 0), (-3, 0)])
    func trialDays(days: Double, expected: Int) throws {
        #expect(BillingSummary.daysLeft(until: now.addingTimeInterval(days * 86_400), now: now) == expected)
        #expect(BillingSummary.daysLeft(until: nil, now: now) == 0)
    }

    /// The More screen shows the state in a word or two.
    @Test func shortStatus() throws {
        var trial = try billing("Trial", "None")
        trial.trialExpires = now.addingTimeInterval(86_400 * 1.5)
        #expect(BillingSummary(trial, now: now).shortStatus == "1 day left")
        trial.trialExpires = now
        #expect(BillingSummary(trial, now: now).shortStatus == "Trial ends today")
        #expect(BillingSummary(try billing("Active", "Stripe", plan: "Yearly")).shortStatus == "Yearly")
        #expect(BillingSummary(try billing("Expired", "None")).shortStatus == "Ended")
    }

    /// The headline of the Billing screen says where the subscription stands.
    @Test func sentence() throws {
        var trial = try billing("Trial", "None")
        trial.trialExpires = now.addingTimeInterval(86_400 * 3)
        #expect(BillingSummary(trial, now: now).sentence == "Your free trial is on.")
        trial.trialExpires = now
        #expect(BillingSummary(trial, now: now).sentence == "Your trial ends today.")
        #expect(BillingSummary(try billing("Active", "Stripe", plan: "Yearly")).sentence == "You’re on the Yearly plan.")
        #expect(BillingSummary(try billing("Expired", "None")).sentence == "Your free trial has ended.")
    }

    /// Nobody who pays by card is offered a second subscription through Apple.
    @Test(arguments: [
        ("Trial", "None", BillingSummary.Action.paywall), ("Expired", "None", .paywall), ("Delinquent", "None", .paywall),
        ("Active", "Apple In-App", .manageApple), ("Delinquent", "Apple In-App", .manageApple), ("Expired", "Apple In-App", .paywall),
        ("Active", "Stripe", .web), ("Delinquent", "Stripe", .web), ("Expired", "Stripe", .web), ("Active", "Something Else", .web),
    ])
    func actions(status: String, processor: String, action: BillingSummary.Action) throws {
        #expect(BillingSummary(try billing(status, processor)).action == action)
    }

    /// Only what needs attention is called out.
    @Test func trouble() throws {
        #expect(BillingSummary(try billing("Active", "Stripe")).trouble == nil)
        #expect(BillingSummary(try billing("Trial", "None")).trouble == nil)
        #expect(BillingSummary(try billing("Expired", "None")).trouble?.title == "Your free trial has ended")
        #expect(BillingSummary(try billing("Expired", "Stripe")).trouble?.title == "Your subscription has ended")
        #expect(BillingSummary(try billing("Delinquent", "Apple In-App")).trouble?.title == "Apple could not take the payment")
    }

    /// The card and the price are only known for Stripe.
    @Test func card() throws {
        var stripe = try billing("Active", "Stripe", plan: "Monthly")
        #expect(BillingSummary(stripe).card == nil && BillingSummary(stripe).cardPrice == 6)
        (stripe.cardBrand, stripe.cardLast4) = ("Visa", "4242")
        #expect(BillingSummary(stripe).card == "Visa ending in 4242")
        #expect(BillingSummary(try billing("Active", "Stripe", plan: "Yearly")).cardPrice == 60)
    }

    /// Closing an account warns that Apple goes on billing.
    @Test func closingNote() throws {
        #expect(BillingSummary(try billing("Active", "Apple In-App")).closingNote(hasOtherAccounts: false)?.contains("does not cancel it") == true)
        #expect(BillingSummary(try billing("Active", "Stripe")).closingNote(hasOtherAccounts: false) == "You won't be charged again.")
        #expect(BillingSummary(try billing("Active", "Stripe")).closingNote(hasOtherAccounts: true) != "You won't be charged again.")
        #expect(BillingSummary(try billing("Trial", "None")).closingNote(hasOtherAccounts: false) == nil)
    }

    /// A subscription as the server sends it.
    private func billing(_ status: String, _ processor: String, plan: String = "") throws -> Billing {
        try JSONDecoder().decode(Billing.self, from: Data(#"{"payment_processor":"\#(processor)","subscription":"\#(plan)","status":"\#(status)"}"#.utf8))
    }
}
