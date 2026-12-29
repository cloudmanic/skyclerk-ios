//
// ContactsFormTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Covers the checks, errors and links of the contact editor.
@MainActor
struct ContactsFormTests {
    /// A company or a full name is needed, also for a contact the server knows.
    @Test func nameIsRequired() {
        var form = ContactForm(Contact(id: 5, name: " "))
        #expect(form.problem == .init(field: .company, text: ContactForm.nameRequired))
        form.contact.firstName = "Sam"
        #expect(form.problem != nil)
        form.contact.lastName = "Rivera"
        #expect(form.problem == nil)
        #expect(ContactForm(Contact(id: 0, name: "Acme")).problem == nil)
    }

    /// The server's complaint lands under the name it is about; anything else is not a field's problem.
    @Test func serverProblems() {
        let taken = APIError.server(status: 400, message: nil, fields: ["name": "Contact name is already in use."])
        #expect(ContactForm(Contact(id: 0, name: "Acme")).problem(from: taken)?.field == .company)
        #expect(ContactForm(Contact(id: 0, name: "", firstName: "Sam", lastName: "Rivera")).problem(from: taken)?.field == .lastName)
        #expect(ContactForm().problem(from: APIError.server(status: 400, message: "Nope.", fields: [:])) == nil)
        #expect(ContactForm().problem(from: URLError(.timedOut)) == nil)
    }

    /// A new contact is created and a known one updated, both without stray spaces.
    @Test func saves() async throws {
        let transport = StubTransport(body: Fixtures.contact)
        let api = Make.app(transport).api
        _ = try await ContactForm(Contact(id: 0, name: " Acme ")).save(api)
        _ = try await ContactForm(Contact(id: 5, name: "Acme")).save(api)
        #expect(transport.requests.map(\.httpMethod) == ["POST", "PUT"])
        #expect(String(decoding: transport.requests[0].httpBody!, as: UTF8.self).contains(#""Acme""#))
    }

    /// Details open by themselves only when there are some.
    @Test func details() {
        var form = ContactForm(Contact(id: 5, name: "Acme"))
        #expect(!form.hasDetails)
        form.contact.city = "Portland"
        #expect(form.hasDetails)
    }

    /// Links are only offered for what can be opened, and never for another kind of address.
    @Test func links() {
        #expect(ContactForm.link(website: "acme.example.com")?.absoluteString == "https://acme.example.com")
        #expect(ContactForm.link(website: "http://acme.example.com") != nil)
        #expect(ContactForm.link(website: "file:///etc/hosts") == nil && ContactForm.link(website: "not a site") == nil && ContactForm.link(website: "") == nil)
        #expect(ContactForm.link(phone: "+1 (503) 555-0100")?.absoluteString == "tel:+15035550100" && ContactForm.link(phone: "none") == nil)
        #expect(ContactForm.link(email: "sam@example.com")?.absoluteString == "mailto:sam@example.com" && ContactForm.link(email: "sam") == nil)
    }
}
