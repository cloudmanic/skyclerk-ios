//
// ContactsForm.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// A contact while it is being edited, with the checks the server makes and the one it forgets.
struct ContactForm: Equatable {
    /// The fields a message can belong to.
    enum Field { case company, lastName }

    /// A message and the field it is shown under.
    struct Problem: Equatable {
        var field: Field
        var text: String
    }

    static let nameRequired = "A company name or contact first and last name is required."

    var contact: Contact

    /// Starts with a loaded contact, or an empty one.
    init(_ contact: Contact = Contact(id: 0, name: "")) { self.contact = contact }

    var isNew: Bool { contact.id == 0 }

    /// Whether any field beyond the names is filled in, so the details open by themselves.
    var hasDetails: Bool { Self.details.contains { !contact[keyPath: $0].isEmpty } }

    /// Every text field beyond the names.
    private static var details: [WritableKeyPath<Contact, String>] {
        [\.email, \.phone, \.fax, \.website, \.address, \.city, \.state, \.zip, \.country, \.accountNumber,
         \.twitter, \.facebook, \.linkedin]
    }

    /// The contact without stray spaces. The server compares and stores names as they come.
    var cleaned: Contact {
        var clean = contact
        for field in Self.details + [\.name, \.firstName, \.lastName] { clean[keyPath: field] = clean[keyPath: field].trimmed }
        return clean
    }

    /// What is missing. The server only checks this for a contact it does not know, and would store an existing one without a name.
    var problem: Problem? {
        let clean = cleaned
        guard clean.name.isEmpty, clean.firstName.isEmpty || clean.lastName.isEmpty else { return nil }
        return Problem(field: .company, text: Self.nameRequired)
    }

    /// The server's complaint about the name, or nil when the error is about something else.
    func problem(from error: any Error) -> Problem? {
        guard case let .server(_, nil, fields)? = error as? APIError, fields.count == 1, let text = fields["name"] else { return nil }
        return Problem(field: cleaned.name.isEmpty && text != Self.nameRequired ? .lastName : .company, text: text)
    }

    /// Creates or updates the contact and returns it as saved.
    @MainActor func save(_ api: SkyclerkAPI) async throws -> Contact {
        isNew ? try await api.createContact(cleaned) : try await api.updateContact(cleaned)
    }

    /// The address to open for a website typed with or without "https://".
    static func link(website: String) -> URL? {
        let text = website.trimmed
        guard !text.isEmpty, !text.contains(" ") else { return nil }
        guard let url = URL(string: text.contains("://") ? text : "https://\(text)"), ["http", "https"].contains(url.scheme?.lowercased()) else { return nil }
        return url
    }

    /// The link that calls a phone number.
    static func link(phone: String) -> URL? {
        let digits = phone.filter { $0.isASCII && ($0.isNumber || $0 == "+") }
        return digits.isEmpty ? nil : URL(string: "tel:\(digits)")
    }

    /// The link that writes an email.
    static func link(email: String) -> URL? {
        guard FormCheck.isEmail(email.trimmed) else { return nil }
        var link = URLComponents()
        link.scheme = "mailto"
        link.path = email.trimmed
        return link.url
    }
}
