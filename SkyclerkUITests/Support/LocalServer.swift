//
// LocalServer.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import XCTest

/// The server the test run was given, for the helpers that create users on it.
struct LocalServer {
    let url: URL
    let clientID: String
    let turnstileToken: String

    /// Reads what `make uitest` passes on. Only this Mac is accepted, since tests must never write to production.
    init() throws {
        let values = ProcessInfo.processInfo.environment
        guard let url = values["SKYCLERK_SERVER_URL"].flatMap(URL.init(string:)), ["127.0.0.1", "localhost"].contains(url.host()) else {
            throw XCTSkip("Users are only created on a server on this Mac.")
        }
        self.url = url
        clientID = values["SKYCLERK_CLIENT_ID"] ?? ""
        turnstileToken = values["SKYCLERK_TURNSTILE_TOKEN"] ?? ""
    }
}
