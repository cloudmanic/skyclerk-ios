//
// BillingScript.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import XCTest

/// Sets a local user's subscription with the script the test run was given, since no API can.
enum BillingScript {
    /// Runs the script on this Mac, which a simulator process can do. Skips the test when there is none.
    static func set(_ email: String, _ status: String, _ processor: String) throws {
        _ = try LocalServer()
        guard let script = ProcessInfo.processInfo.environment["SKYCLERK_BILLING_SCRIPT"], !script.isEmpty else {
            throw XCTSkip("Needs BILLING_SCRIPT.")
        }
        var arguments = ["/bin/bash", script, email, status, processor].map { strdup($0) } + [nil]
        // The simulator's own variables would make a Mac program load the wrong libraries.
        var environment = [strdup("PATH=/usr/bin:/bin"), nil]
        defer { for text in arguments + environment { free(text) } }
        var process: pid_t = 0
        XCTAssertEqual(posix_spawn(&process, "/bin/bash", nil, nil, &arguments, &environment), 0)
        var result: Int32 = 0
        waitpid(process, &result, 0)
        XCTAssertEqual(result, 0, "The billing script failed")
    }
}
