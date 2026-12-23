//
// TestServer.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import UIKit
import XCTest

/// Talks to the test server directly, to prepare data and to check what the app saved.
/// Every test makes its own user, so tests never touch each other's data.
@MainActor
struct TestServer {
    let baseURL: String
    let email: String
    let password = "ui-test-pass-1"
    private(set) var accountID = 0
    private var token = ""

    /// Registers a fresh user on the server the test run was given.
    init() async throws {
        let environment = ProcessInfo.processInfo.environment
        baseURL = environment["SKYCLERK_SERVER_URL"] ?? ""
        try XCTSkipIf(baseURL.contains("skyclerk.com"), "These tests write data and must not run against production.")
        email = "ui-\(UUID().uuidString.prefix(12).lowercased())@example.com"
        let answer = try await send("POST", "/register", [
            "email": email, "password": password, "first": "Una", "last": "Tester", "token": "",
            "client_id": environment["SKYCLERK_CLIENT_ID"] ?? "", "turnstile_token": environment["SKYCLERK_TURNSTILE_TOKEN"] ?? "",
        ])
        let values = try XCTUnwrap(answer as? [String: Any])
        token = try XCTUnwrap(values["access_token"] as? String)
        accountID = try XCTUnwrap(values["account_id"] as? Int)
    }

    /// Creates a contact.
    func addContact(name: String, first: String = "", last: String = "", email: String = "") async throws -> [String: Any] {
        try await object("POST", "contacts", ["name": name, "first_name": first, "last_name": last, "email": email])
    }

    /// Creates a label.
    func addLabel(_ name: String) async throws { _ = try await object("POST", "labels", ["name": name]) }

    /// Creates an entry and returns its id.
    func addEntry(contact: [String: Any], amount: Double, note: String = "", labels: [String] = [], files: Int = 0,
                  latitude: Double = 0, longitude: Double = 0) async throws -> Int {
        var uploaded: [[String: Any]] = []
        for _ in 0..<files { uploaded.append(["id": try await uploadPicture()]) }
        let person = contact.filter { ["id", "name", "first_name", "last_name", "email"].contains($0.key) }
        let entry = try await object("POST", "ledger", [
            "date": "2026-03-05T20:00:00Z", "amount": amount, "note": note, "lat": latitude, "lon": longitude, "contact": person,
            "category": ["name": amount > 0 ? "Sales" : "Meals", "type": amount > 0 ? "2" : "1"],
            "labels": labels.map { ["name": $0] }, "files": uploaded,
        ])
        return try XCTUnwrap(entry["id"] as? Int)
    }

    /// The account's rows of a kind, newest first where the server sorts them.
    func rows(_ resource: String) async throws -> [[String: Any]] {
        let answer = try await send("GET", "/api/v3/\(accountID)/\(resource)", nil)
        return try XCTUnwrap(answer as? [[String: Any]])
    }

    /// Uploads a small picture and returns its id.
    private func uploadPicture() async throws -> Int {
        let picture = UIGraphicsImageRenderer(size: CGSize(width: 60, height: 80)).jpegData(withCompressionQuality: 0.8) { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 60, height: 80))
        }
        let boundary = "test-boundary"
        var body = Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"t.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".utf8)
        body += picture + Data("\r\n--\(boundary)--\r\n".utf8)
        let answer = try await send("POST", "/api/v3/\(accountID)/files", nil, raw: body, type: "multipart/form-data; boundary=\(boundary)")
        return try XCTUnwrap((answer as? [String: Any])?["id"] as? Int)
    }

    /// An account-scoped call that answers with one object.
    private func object(_ method: String, _ resource: String, _ body: [String: Any]) async throws -> [String: Any] {
        let answer = try await send(method, "/api/v3/\(accountID)/\(resource)", body)
        return try XCTUnwrap(answer as? [String: Any])
    }

    /// Sends a request and fails the test on an error status.
    private func send(_ method: String, _ path: String, _ body: [String: Any]?, raw: Data? = nil,
                      type: String = "application/json") async throws -> Any {
        var request = URLRequest(url: try XCTUnwrap(URL(string: baseURL + path)))
        request.httpMethod = method
        request.setValue(type, forHTTPHeaderField: "Content-Type")
        if !token.isEmpty { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        request.httpBody = try raw ?? body.map { try JSONSerialization.data(withJSONObject: $0) }
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        XCTAssertTrue((200..<300).contains(status), "\(method) \(path) answered \(status)")
        return try JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)
    }
}
