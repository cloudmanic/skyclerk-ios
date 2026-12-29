//
// PurchaseService.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation
import OSLog
import StoreKit

/// Sells the two subscriptions and tells the server about them.
@MainActor
@Observable
final class PurchaseService {
    /// How a purchase attempt ended.
    enum Outcome: Sendable, Equatable {
        case subscribed
        /// Waiting for someone else, such as a parent, to approve.
        case pending
        case cancelled
    }

    /// Purchase failures worth showing.
    enum Failure: Error {
        case productUnavailable
        case unverified
    }

    private static let log = Logger(subsystem: AppConfig.logSubsystem, category: "Purchases")
    private static let pendingAccountKey = "purchase_pending_account_id"

    /// App Store prices, or the list prices until the store answers.
    private(set) var prices: [SubscriptionPlan: String] = [.monthly: "$6.00", .yearly: "$60.00"]
    /// The same prices as numbers, for comparing the plans.
    private(set) var amounts: [SubscriptionPlan: Decimal] = [.monthly: 6, .yearly: 60]

    /// Called once the server knows about a new subscription.
    @ObservationIgnored var onSubscribed: () -> Void = {}

    @ObservationIgnored private var products: [String: Product] = [:]
    @ObservationIgnored private var updates: Task<Void, Never>?
    @ObservationIgnored private let api: SkyclerkAPI
    @ObservationIgnored private let defaults: UserDefaults

    /// Creates the service; nothing talks to the App Store before `start()`.
    init(api: SkyclerkAPI, defaults: UserDefaults) {
        self.api = api
        self.defaults = defaults
    }

    /// Loads prices and begins listening for purchases that finish outside `buy(_:)`.
    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            await self?.loadProducts()
            for await result in Transaction.unfinished { await self?.handle(result) }
            for await result in Transaction.updates { await self?.handle(result) }
        }
    }

    /// Loads the products and their prices.
    func loadProducts() async {
        guard let loaded = try? await Product.products(for: SubscriptionPlan.allCases.map(\.productID)) else { return }
        for product in loaded {
            products[product.id] = product
            if let plan = SubscriptionPlan.allCases.first(where: { $0.productID == product.id }) {
                prices[plan] = product.displayPrice
                amounts[plan] = product.price
            }
        }
    }

    /// Shows the App Store sheet and reports the purchase to the server.
    func buy(_ plan: SubscriptionPlan) async throws -> Outcome {
        if products[plan.productID] == nil { await loadProducts() }
        guard let product = products[plan.productID] else { throw Failure.productUnavailable }
        // Remembering the account first means a purchase that completes later still reaches the right one.
        defaults.set(try api.accountID(), forKey: Self.pendingAccountKey)
        switch try await product.purchase() {
        case let .success(result):
            guard case let .verified(transaction) = result else { throw Failure.unverified }
            try await report(transaction)
            return .subscribed
        case .pending:
            return .pending
        case .userCancelled:
            defaults.removeObject(forKey: Self.pendingAccountKey)
            return .cancelled
        @unknown default:
            return .cancelled
        }
    }

    /// Looks for a subscription already paid for with this Apple account and reports it. Returns false when there is none.
    func restore() async throws -> Bool {
        try await AppStore.sync()
        for await result in Transaction.currentEntitlements {
            guard case let .verified(transaction) = result, plan(for: transaction) != nil else { continue }
            defaults.set(try api.accountID(), forKey: Self.pendingAccountKey)
            try await report(transaction)
            return true
        }
        return false
    }

    /// Handles purchases that arrive on their own: approvals, interrupted reports and renewals.
    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case let .verified(transaction) = result else { return }
        guard defaults.object(forKey: Self.pendingAccountKey) != nil else {
            // A renewal. The server is only told about new purchases.
            await transaction.finish()
            return
        }
        do {
            try await report(transaction)
        } catch {
            // Left unfinished on purpose, so the App Store delivers it again on the next launch.
            Self.log.error("Could not report a purchase to the server")
        }
    }

    /// Tells the server, and only then finishes the transaction, so a failed report is retried.
    private func report(_ transaction: Transaction) async throws {
        guard let plan = plan(for: transaction),
              let accountID = defaults.object(forKey: Self.pendingAccountKey) as? Int else {
            await transaction.finish()
            return
        }
        try await api.reportSubscription(plan, accountID: accountID)
        defaults.removeObject(forKey: Self.pendingAccountKey)
        await transaction.finish()
        onSubscribed()
    }

    /// The plan a transaction paid for.
    private func plan(for transaction: Transaction) -> SubscriptionPlan? {
        SubscriptionPlan.allCases.first { $0.productID == transaction.productID }
    }
}
