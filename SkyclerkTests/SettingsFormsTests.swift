//
// SettingsFormsTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Covers the profile and password forms.
@MainActor
struct SettingsFormsTests {
    /// Every field of the profile is required.
    @Test func profileProblems() {
        var form = ProfileForm(nil)
        #expect(form.problem(.firstName) == "First name field is required.")
        #expect(form.problem(.lastName) == "Last name field is required.")
        #expect(form.problem(.email) == "Email field is required.")
        (form.firstName, form.lastName, form.email) = (" ", "Doe", "not-an-email")
        #expect(!form.isValid && form.problem(.firstName) != nil && form.problem(.email) == "Email address is not a valid format.")
        (form.firstName, form.email) = ("Jane", "jane@example.com")
        #expect(form.isValid)
    }

    /// Saving sends trimmed text and shows it at once.
    @Test func profileSaves() async throws {
        let transport = StubTransport { $0.httpMethod == "GET" ? .init(body: Fixtures.user) : .init(status: 204, body: "") }
        let app = Make.app(transport)
        await app.refresh()
        var form = ProfileForm(app.user)
        #expect(form.firstName == "Jane")
        form.firstName = " Janet "
        try await form.save(app)
        #expect(app.user?.firstName == "Janet" && app.user?.accounts.count == 2)
        let body = try #require(transport.requests.last?.httpBody)
        #expect(String(decoding: body, as: UTF8.self).contains(#""Janet""#))
    }

    /// The password has to be filled in, long enough and typed the same twice.
    @Test func passwordProblems() {
        var form = PasswordForm()
        #expect([.current, .new, .confirm].allSatisfy { form.problem($0) == "Please fill out all fields." })
        (form.current, form.new, form.confirm) = ("old-one", "short", "other")
        #expect(form.problem(.new) == "Please use at least 6 characters." && form.problem(.confirm) == "Passwords did not match.")
        (form.new, form.confirm) = ("long enough", "long enough")
        #expect(form.isValid)
    }
}
