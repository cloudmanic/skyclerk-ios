//
// ThrowawayUser.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// A user made for one test, so tests that change data never touch a shared one.
struct ThrowawayUser {
    static let password = "local-test-pass-1"

    let email: String
    let token: String
    let accountID: Int

    /// Registers through the test server's API. The server needs the fixed security-check token.
    static func create(first: String = "Jane", last: String = "Doe") async throws -> ThrowawayUser {
        let server = try LocalServer()
        let email = newEmail()
        let answer = try await call("POST", "/register", body: [
            "first": first, "last": last, "email": email, "password": password, "token": "",
            "client_id": server.clientID, "turnstile_token": server.turnstileToken,
        ])
        return ThrowawayUser(email: email, token: try XCTUnwrap(answer["access_token"] as? String),
                             accountID: try XCTUnwrap(answer["account_id"] as? Int))
    }

    /// An address nobody has used yet.
    static func newEmail() -> String { "ui-\(UUID().uuidString.prefix(12).lowercased())@example.com" }

    /// Launch options that sign this user in.
    var credentials: [String: String] { ["SKYCLERK_EMAIL": email, "SKYCLERK_PASSWORD": Self.password] }

    /// Reads one of the account's resources, to check what the app really saved.
    func get(_ resource: String) async throws -> [String: Any] {
        try await Self.call("GET", "/api/v3/\(accountID)/\(resource)", token: token)
    }

    /// Closes the user's only account, after which the server refuses the user's tokens.
    func deleteAccount() async throws { _ = try await Self.send("POST", "/api/v3/\(accountID)/account/delete", body: [:], token: token) }

    /// Reads the user.
    func me() async throws -> [String: Any] { try await Self.call("GET", "/oauth/me", token: token) }

    /// Sends one request and reads the JSON object it answers with.
    private static func call(_ method: String, _ path: String, body: [String: String]? = nil, token: String? = nil) async throws -> [String: Any] {
        let data = try await send(method, path, body: body, token: token)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
    }

    /// Sends one request and returns the raw answer.
    private static func send(_ method: String, _ path: String, body: [String: String]? = nil, token: String? = nil) async throws -> Data {
        var request = URLRequest(url: try LocalServer().url.appending(path: path))
        request.httpMethod = method
        request.httpBody = try body.map { try JSONSerialization.data(withJSONObject: $0) }
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        return try await URLSession.shared.data(for: request).0
    }
}
