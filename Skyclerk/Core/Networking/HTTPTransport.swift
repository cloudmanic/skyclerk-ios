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

/// Follows how much of a request has been sent. Set it around a call:
/// `UploadProgress.$report.withValue({ share in … }) { try await app.api.uploadFile(file) }`.
enum UploadProgress {
    /// Gets the share sent, from 0 to 1, on any thread.
    @TaskLocal static var report: (@Sendable (Double) -> Void)?

    /// Passes URLSession's counts on.
    final class Observer: NSObject, URLSessionTaskDelegate {
        private let report: @Sendable (Double) -> Void

        /// Starts with a callback.
        init(report: @escaping @Sendable (Double) -> Void) { self.report = report }

        /// Runs whenever a part of the body has gone out.
        func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64,
                        totalBytesExpectedToSend: Int64) {
            if totalBytesExpectedToSend > 0 { report(Double(totalBytesSent) / Double(totalBytesExpectedToSend)) }
        }
    }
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
        let (data, response) = try await session.data(for: request, delegate: UploadProgress.report.map(UploadProgress.Observer.init))
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        return (data, http)
    }
}
