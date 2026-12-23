//
// TurnstileChallenge.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Observation

/// The state of the "are you human" check the server demands before it creates a user.
@MainActor
@Observable
final class TurnstileChallenge {
    /// Where the check stands.
    enum Phase: Equatable {
        case loading
        /// The widget is on screen and waiting for Cloudflare or the user.
        case challenging(siteKey: String)
        /// Passed. The token works once and expires after a few minutes.
        case solved(token: String)
        case failed(message: String)
    }

    /// Starts solved with a fixed token, so the form does not jump when it opens.
    private(set) var phase = LaunchOptions.turnstileToken.map(Phase.solved) ?? .loading
    /// Changes whenever the widget has to start over.
    private(set) var attempt = 0
    /// Kept while solved, so the widget stays on screen showing its check mark.
    private(set) var siteKey: String?

    /// The token to send, once there is one.
    var token: String? {
        if case let .solved(token) = phase { return token }
        return nil
    }

    /// Why the form can not be sent yet, in the server's own words where it has some.
    var problem: String? {
        switch phase {
        case .solved: nil
        case let .failed(message): message
        case .loading, .challenging: "Please complete the security check and try again."
        }
    }

    /// Fetches the public key and starts. Debug builds can supply a fixed token instead, for a local server.
    func load(using api: SkyclerkAPI) async {
        if let fixed = LaunchOptions.turnstileToken {
            phase = .solved(token: fixed)
            return
        }
        phase = .loading
        do {
            let key = try await api.client.send(.registrationConfig()).siteKey
            siteKey = key
            phase = .challenging(siteKey: key)
        } catch is CancellationError {
        } catch {
            phase = .failed(message: error.userMessage)
        }
    }

    /// Starts over. Call it after every failed registration, since the token has been used up.
    func reset() {
        if let fixed = LaunchOptions.turnstileToken {
            phase = .solved(token: fixed)
            return
        }
        guard let siteKey else { return }
        attempt += 1
        phase = .challenging(siteKey: siteKey)
    }

    /// Takes a result from the widget.
    func receive(_ event: TurnstileEvent) {
        switch event {
        case let .token(token): phase = .solved(token: token)
        case .expired: reset()
        case .failed: phase = .failed(message: "The security check could not load. Please check your connection and try again.")
        }
    }
}

/// What the widget reports.
enum TurnstileEvent: Equatable, Sendable {
    case token(String)
    case expired
    case failed

    /// Reads a message from the page's script.
    init?(message: Any) {
        guard let body = message as? [String: Any], let kind = body["event"] as? String else { return nil }
        switch kind {
        case "token":
            guard let token = body["token"] as? String, !token.isEmpty else { return nil }
            self = .token(token)
        case "expired": self = .expired
        case "error": self = .failed
        default: return nil
        }
    }
}
