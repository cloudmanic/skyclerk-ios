//
// APIClientTests.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Sending, decoding, paging and errors, on a pretend server.
struct APIClientTests {
    /// A client that gets one fixed answer.
    private func client(status: Int = 200, body: String = "{}", headers: [String: String] = [:]) -> APIClient {
        APIClient(baseURL: AppConfig.productionURL, transport: StubTransport(status: status, body: body, headers: headers)) { nil }
    }

    /// Runs a call that has to fail and returns the error.
    private func failure(status: Int, body: String) async throws -> APIError {
        do {
            _ = try await client(status: status, body: body).send(.me())
        } catch let error as APIError {
            return error
        }
        Issue.record("The call should have failed")
        return .network
    }

    /// A 204 has no body to decode.
    @Test func noContent() async throws {
        #expect(try await client(status: 204, body: "").send(.deleteLedgerEntry(id: 1, accountID: 1)) == EmptyResponse())
    }

    /// The header decides whether there is more, except that an empty page is always the last.
    @Test(arguments: [("true", "[{\"id\":1}]", true), ("false", "[{\"id\":1}]", false), ("false", "[]", true)])
    func paging(header: String, body: String, isLast: Bool) async throws {
        let page = try await client(body: body, headers: ["X-Last-Page": header]).sendPage(.receipts(page: 1, accountID: 1))
        #expect(page.isLastPage == isLast)
    }

    /// The numbers behind "Viewing 26-50 of 60". A search without results still reports the count of everything.
    @Test func pagingNumbers() async throws {
        let headers = ["X-Last-Page": "false", "X-Offset": "25", "X-Limit": "25", "X-No-Limit-Count": "60"]
        let page = try await client(body: "[{\"id\":1}]", headers: headers).sendPage(.receipts(page: 2, accountID: 1))
        #expect(page.offset == 25 && page.total == 60)
        let none = try await client(body: "[]", headers: ["X-Offset": "0", "X-No-Limit-Count": "60"]).sendPage(.receipts(page: 1, accountID: 1))
        #expect(none.total == 0)
        #expect(try await client(body: "[]").sendPage(.receipts(page: 1, accountID: 1)).total == nil)
    }

    /// `{"error": …}`.
    @Test func plainError() async throws {
        #expect(try await failure(status: 400, body: #"{"error":"Nope."}"#).userMessage == "Nope.")
    }

    /// `{"errors": {…}}`, in the order the server writes them.
    @Test func fieldErrors() async throws {
        let error = try await failure(status: 400, body: #"{"errors":{"contact":"C.","amount":"A."}}"#)
        #expect(error.userMessage == "A.\nC.")
        #expect(error.bulletedMessage == "* A.\n\n* C.")
    }

    /// `{"errors": {"system": …}}` with a 401.
    @Test func authError() async throws {
        let error = try await failure(status: 401, body: #"{"errors":{"system":"Authorization Failed (#003)"}}"#)
        #expect(error.isUnauthorized && error.userMessage == "Authorization Failed (#003)")
    }

    /// Unreadable and empty bodies still give the user something to read.
    @Test func neverBlank() async throws {
        #expect(try await !failure(status: 502, body: "<html>").userMessage.isEmpty)
        #expect(try await !failure(status: 400, body: #"{"error":""}"#).userMessage.isEmpty)
        #expect(try await failure(status: 200, body: "not json") == .invalidResponse)
    }

    /// Connection problems and cancellations are told apart.
    @Test func transportErrors() async {
        let offline = APIClient(baseURL: AppConfig.productionURL, transport: StubTransport { _ in throw URLError(.notConnectedToInternet) }) { nil }
        await #expect(throws: APIError.network) { try await offline.send(.me()) }
        let cancelled = APIClient(baseURL: AppConfig.productionURL, transport: StubTransport { _ in throw URLError(.cancelled) }) { nil }
        await #expect(throws: CancellationError.self) { try await cancelled.send(.me()) }
    }
}
