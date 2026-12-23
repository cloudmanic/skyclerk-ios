//
// HTTPTransport.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The one place bytes leave the app, so tests and sample data can stand in for the server.
protocol HTTPTransport: Sendable {
    /// Performs the request and returns the raw body and response.
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

/// The real network.
struct URLSessionTransport: HTTPTransport {
    private let session: URLSession

    /// Uses no cookies and no cache: the token is the only credential, and signed file URLs in responses go stale.
    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 60
        session = URLSession(configuration: configuration)
    }

    /// Performs the request with URLSession.
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        return (data, http)
    }
}
