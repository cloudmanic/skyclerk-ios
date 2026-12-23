//
// PurchaseTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import StoreKit
import StoreKitTest
import Testing
@testable import Skyclerk

/// Buying, on a local pretend App Store.
@MainActor
@Suite(.serialized)
struct PurchaseTests {
    /// Starts an empty store that approves without asking. On the run that first installs the app, the system keeps
    /// answering from the real App Store, where a purchase would wait forever, so the test is skipped then.
    private func store() async throws -> SKTestSession {
        for _ in 0..<4 {
            let store = try SKTestSession(configurationFileNamed: "Skyclerk")
            store.resetToDefaultState()
            store.disableDialogs = true
            store.storefront = "USA"
            store.locale = Locale(identifier: "en_US")
            store.clearTransactions()
            let products = try? await Product.products(for: SubscriptionPlan.allCases.map(\.productID))
            if Set(products?.map(\.displayPrice) ?? []) == ["$6.00", "$60.00"] { return store }
            try await Task.sleep(for: .milliseconds(500))
        }
        try Test.cancel("The pretend App Store is not active yet. Run the tests again.")
    }

    /// A purchase is reported to the active account and then thanks the user.
    @Test(.timeLimit(.minutes(1))) func buy() async throws {
        let store = try await store()
        defer { store.clearTransactions() }
        let transport = StubTransport(body: "{}")
        let tracker = RecordingTracker()
        let app = Make.app(transport, tracker: tracker)
        await app.purchases.loadProducts()
        #expect(app.purchases.prices == [.monthly: "$6.00", .yearly: "$60.00"])
        #expect(try await app.purchases.buy(.yearly) == .subscribed)
        let report = try #require(transport.requests.first { $0.url!.path() == "/api/v3/7/account/apple-in-app" })
        #expect(String(decoding: report.httpBody ?? Data(), as: UTF8.self) == #"{"active":"yes","plan":"Yearly"}"#)
        #expect(tracker.events == ["account-apple-in-app-token 7"])
        #expect(app.overlays.toast?.text == "Your Subscription has been updated. Thanks!")
    }
}
