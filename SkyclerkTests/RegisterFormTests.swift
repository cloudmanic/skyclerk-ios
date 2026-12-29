//
// RegisterFormTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Testing
@testable import Skyclerk

/// The checks made before anything is sent.
struct RegisterFormTests {
    /// A form with everything filled in.
    private var filled: RegisterForm {
        RegisterForm(firstName: "Jane", lastName: "Doe", email: "jane@example.com", password: "secret-1", confirmation: "secret-1")
    }

    /// Problems come from top to bottom, each with its field.
    @Test func problems() {
        var form = RegisterForm(confirmation: "x")
        #expect(form.problem?.field == .firstName)
        form.firstName = "Jane"
        form.lastName = "  "
        #expect(form.problem?.field == .lastName)
        form.lastName = "Doe"
        #expect(form.problem?.message == "Please provide an email.")
        form.email = "jane@example.com"
        form.password = "short"
        #expect(form.problem?.message == "Your password needs at least 6 characters.")
        form.password = "secret-1"
        #expect(form.problem?.field == .confirmation && form.problem?.message == "Your passwords did not match each other.")
        #expect(filled.problem == nil)
    }

    /// The company is optional, and the form shows what the server will call the account without one.
    @Test func defaultCompany() {
        #expect(RegisterForm().defaultCompany.isEmpty)
        #expect(filled.defaultCompany == "Jane's Skyclerk")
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
