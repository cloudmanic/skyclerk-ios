//
// DemoTransport.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

#if DEBUG
import Foundation

/// Connects the app to a pretend server with sample data, so screens can be built and tested without a network.
struct DemoTransport: HTTPTransport {
    private let server = Locked(DemoServer())

    /// Answers a request after a short pause, so loading states are visible.
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let url = request.url!
        let isHeld = LaunchOptions.demoHold.map { "\(request.httpMethod ?? "GET") \(url.path())".hasSuffix($0) } ?? false
        try await Task.sleep(for: isHeld ? .seconds(10) : .milliseconds(150))
        let answer = server.update { $0.answer(request) }
        let headers = answer.headers.merging(["Content-Type": "application/json"]) { own, _ in own }
        return (answer.body, HTTPURLResponse(url: url, statusCode: answer.status, httpVersion: nil, headerFields: headers)!)
    }
}
#endif
