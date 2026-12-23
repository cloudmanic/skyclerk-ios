//
// PingMonitor.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Asks the server every ten seconds whether the session and subscription are still good.
@MainActor
final class PingMonitor {
    /// What a ping means for the app.
    enum Verdict: Sendable, Equatable {
        case ok
        case paymentRequired
        case signedOut
    }

    private let api: SkyclerkAPI
    private let interval: Duration
    private var loop: Task<Void, Never>?

    /// The interval is only changed by tests.
    init(api: SkyclerkAPI, interval: Duration = .seconds(10)) {
        self.api = api
        self.interval = interval
    }

    /// Pings now and then on every interval, until stopped. Calling it again changes nothing.
    func start(onVerdict: @escaping @MainActor (Verdict) -> Void) {
        guard loop == nil else { return }
        loop = Task { [weak self, interval] in
            while !Task.isCancelled {
                if let verdict = await self?.ping(), !Task.isCancelled { onVerdict(verdict) }
                try? await Task.sleep(for: interval)
            }
        }
    }

    /// Stops pinging, for when the app is in the background.
    func stop() {
        loop?.cancel()
        loop = nil
    }

    /// Sends one ping. Returns nil when there is no session, or when the answer is an error that says nothing about it.
    func ping() async -> Verdict? {
        guard let accountID = api.session.accountID, let token = api.session.token else { return nil }
        let verdict: Verdict?
        do {
            verdict = switch try await api.client.send(.ping(accountID: accountID)).status {
            case "delinquent", "expired": .paymentRequired
            case "logout": .signedOut
            default: .ok
            }
        } catch {
            verdict = (error as? APIError)?.isUnauthorized == true ? .signedOut : nil
        }
        // The user may have signed out, or in as someone else, while the answer was on its way.
        return api.session.token == token ? verdict : nil
    }
}
