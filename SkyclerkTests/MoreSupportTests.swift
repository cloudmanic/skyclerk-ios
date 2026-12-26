//
// MoreSupportTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Covers the message to support.
@MainActor
struct MoreSupportTests {
    /// The user is filled in without overwriting what was typed.
    @Test func prefill() async {
        let app = Make.app(StubTransport(body: Fixtures.user))
        await app.refresh()
        var form = SupportForm()
        form.email = "other@example.com"
        form.prefill(app.user)
        #expect(form.name == "Jane Doe" && form.email == "other@example.com")
    }

    /// A name, an address to answer to and a message are needed.
    @Test func problems() {
        var form = SupportForm()
        #expect(form.problem(.name) != nil && form.problem(.email) != nil && form.problem(.message) != nil)
        (form.name, form.email, form.message) = ("Jane", "jane@example.com", "Hello")
        #expect(form.isValid)
    }

    /// The email carries the typed message, whatever is in it.
    @Test func mailLink() {
        var form = SupportForm()
        #expect(form.mailLink.absoluteString == "mailto:help@skyclerk.com?subject=Help%20with%20Skyclerk")
        form.message = "Totals & taxes?\nA+B"
        let items = URLComponents(url: form.mailLink, resolvingAgainstBaseURL: false)?.queryItems
        #expect(items?.last?.value == "Totals & taxes?\nA+B")
        #expect(form.mailLink.absoluteString.contains("%26"))
    }
}
