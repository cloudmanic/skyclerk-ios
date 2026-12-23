//
// MixpanelTracker.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Sends events to Mixpanel's HTTP API. Failures are dropped: analytics must never get in the user's way.
final class MixpanelTracker: Tracker {
    private let token: String
    private let transport: any HTTPTransport
    private let distinctID = Locked<String>(UUID().uuidString)

    /// Until a user is identified, events carry a random id.
    init(token: String, transport: any HTTPTransport) {
        self.token = token
        self.transport = transport
    }

    /// Uses the Skyclerk user id as Mixpanel's identity, and saves the name and email on the profile.
    func identify(userID: Int, firstName: String, lastName: String, email: String) {
        distinctID.value = String(userID)
        post(path: "/engage", body: [[
            "$token": token,
            "$distinct_id": String(userID),
            "$set": ["$first_name": firstName, "$last_name": lastName, "$email": email],
        ] as [String: any Sendable]])
    }

    /// Sends one event with the properties every event carries.
    func track(_ event: TrackedEvent, accountID: Int?) {
        var properties: [String: any Sendable] = event.properties
        properties["token"] = token
        properties["distinct_id"] = distinctID.value
        properties["time"] = Int(Date().timeIntervalSince1970)
        properties["$insert_id"] = UUID().uuidString
        properties["$os"] = "iOS"
        // A string, because that is how the hybrid's events stored it and reports filter on it.
        properties["accountId"] = accountID.map(String.init) ?? ""
        properties["mobileAppVersion"] = AppConfig.version
        post(path: "/track", body: [["event": event.name, "properties": properties] as [String: any Sendable]])
    }

    /// Posts JSON without waiting for the answer.
    private func post(path: String, body: [[String: any Sendable]]) {
        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return }
        var request = URLRequest(url: URL(string: "https://api.mixpanel.com\(path)")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/plain", forHTTPHeaderField: "Accept")
        request.httpBody = data
        Task { [transport, request] in _ = try? await transport.send(request) }
    }
}
