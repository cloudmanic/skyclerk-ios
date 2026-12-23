//
// SkyclerkAPI.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The calls screens make. Fills in the active account and records analytics where the hybrid does.
@MainActor
final class SkyclerkAPI {
    let client: APIClient
    let session: SessionStore
    let tracker: any Tracker

    /// Ties the client to the session it reads the token and account from.
    init(transport: any HTTPTransport, session: SessionStore, tracker: any Tracker) {
        client = APIClient(baseURL: AppConfig.serverURL, transport: transport) { [weak session] in session?.token }
        self.session = session
        self.tracker = tracker
    }

    /// The active account, or an error when there is none.
    func accountID() throws -> Int {
        guard let id = session.accountID else { throw APIError.noActiveAccount }
        return id
    }

    /// Records an event for the active account.
    func track(_ event: TrackedEvent) {
        tracker.track(event, accountID: session.accountID)
    }
}
