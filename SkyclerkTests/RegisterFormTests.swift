//
// RegisterFormTests.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Testing
@testable import Skyclerk

/// The checks made before anything is sent.
struct RegisterFormTests {
    /// Problems come in the hybrid's order, and two empty passwords are the server's business.
    @Test func problems() {
        var form = RegisterForm()
        form.confirmation = "x"
        #expect(form.problem == "Please provide a name.")
        form.name = "Jane Doe"
        #expect(form.problem == "Please provide an email.")
        form.email = "jane@example.com"
        #expect(form.problem == "Your passwords do not match.")
        form.confirmation = ""
        #expect(form.problem == nil)
    }

    /// Without a token the form can not be sent; with one it can, and a used token starts a new check.
    @MainActor @Test func securityCheck() async {
        let challenge = TurnstileChallenge()
        #expect(challenge.problem == "Please complete the security check and try again.")
        await challenge.load(using: Make.app(StubTransport(body: #"{"site_key":"key"}"#)).api)
        #expect(challenge.phase == .challenging(siteKey: "key"))
        challenge.receive(.token("abc"))
        #expect(challenge.problem == nil && challenge.token == "abc")
        challenge.reset()
        #expect(challenge.token == nil && challenge.problem != nil && challenge.attempt == 1)
        challenge.receive(.failed)
        #expect(challenge.problem?.hasPrefix("The security check could not load.") == true)
    }
}
