//
// LocalUser.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import XCTest

/// A throwaway user on the local server, so tests can write without touching the shared sample users.
struct LocalUser: Sendable {
    let server: URL
    let email: String
    let password: String
    let token: String
    let accountID: Int

    /// Registers a new user. Only loopback servers are accepted: tests must never create users on production.
    static func register(on server: URL, clientID: String, turnstileToken: String, company: String = "First Books") async throws -> LocalUser {
        guard server.host() == "127.0.0.1" || server.host() == "localhost" else {
            throw XCTSkip("Users are only created on a local server.")
        }
        let email = "home-\(UUID().uuidString.lowercased())@example.com"
        let password = UUID().uuidString
        let answer = try await send("POST", server.appending(path: "/register"), token: nil, json: [
            "email": email, "password": password, "first": "Home", "last": "Tester", "company": company,
            "client_id": clientID, "token": "", "turnstile_token": turnstileToken,
        ])
        return LocalUser(server: server, email: email, password: password,
                         token: try XCTUnwrap(answer["access_token"] as? String), accountID: try XCTUnwrap(answer["account_id"] as? Int))
    }

    /// Adds an entry; negative amounts are expenses. A higher `age` in days sorts it further down.
    func addEntry(_ vendor: String, amount: Double, age: Int, account: Int? = nil) async throws {
        let date = Date().addingTimeInterval(-86_400 * Double(age)).formatted(.iso8601)
        _ = try await Self.send("POST", url("ledger", account), token: token, json: [
            "date": date, "amount": amount, "note": "", "lat": 0, "lon": 0,
            "contact": ["name": vendor], "category": ["name": amount < 0 ? "Supplies" : "Sales", "type": amount < 0 ? "1" : "2"],
            "labels": [], "files": [],
        ])
    }

    /// Adds a second account and returns its id.
    func addAccount(_ name: String) async throws -> Int {
        let answer = try await Self.send("POST", url("account/new", nil), token: token, json: ["name": name])
        return try XCTUnwrap(answer["id"] as? Int)
    }

    /// The address of something in one of the user's accounts.
    private func url(_ path: String, _ account: Int?) -> URL { server.appending(path: "/api/v3/\(account ?? accountID)/\(path)") }

    /// Sends JSON and returns the answer's fields.
    private static func send(_ method: String, _ url: URL, token: String?, json: [String: Any]) async throws -> [String: Any] {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = try JSONSerialization.data(withJSONObject: json)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw URLError(.badServerResponse, userInfo: ["path": url.path(), "status": status]) }
        return (try JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }
}
