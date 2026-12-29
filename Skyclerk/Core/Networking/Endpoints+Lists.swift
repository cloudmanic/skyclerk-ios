//
// Endpoints+Lists.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension Endpoint where Response == [Contact] {
    /// All contacts by name. 1000 is the most the picker shows.
    static func contacts(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/contacts", query: [URLQueryItem(name: "limit", value: "1000")])
    }

    /// One page of contacts whose company, first or last name contains the text.
    static func contacts(search: String, page: Int, limit: Int, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/contacts", query: [
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "search", value: search),
        ])
    }
}

extension Endpoint where Response == Contact {
    /// Loads one contact with a fresh link to the picture.
    static func contact(id: Int, accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/contacts/\(id)")
    }

    /// Creates a contact.
    static func createContact(_ contact: Contact, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/contacts",
                 body: .json(ContactRequest(contact: contact, accountID: accountID)))
    }

    /// Replaces a contact. The server keeps the old fax and account number whatever is sent.
    static func updateContact(_ contact: Contact, accountID: Int) -> Endpoint {
        Endpoint(method: .put, path: "/api/v3/\(accountID)/contacts/\(contact.id)",
                 body: .json(ContactRequest(contact: contact, accountID: accountID)))
    }
}

extension Endpoint where Response == [Category] {
    /// All categories by name, income and expense together.
    static func categories(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/categories")
    }
}

extension Endpoint where Response == Category {
    /// Creates a category.
    static func createCategory(name: String, kind: EntryKind, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/categories",
                 body: .json(["name": name, "type": kind.serverType]))
    }

    /// Renames a category. The type has to go along, or the server refuses.
    static func updateCategory(_ category: Category, accountID: Int) -> Endpoint {
        Endpoint(method: .put, path: "/api/v3/\(accountID)/categories/\(category.id)",
                 body: .json(["name": category.name, "type": category.kind.serverType]))
    }
}

extension Endpoint where Response == [LedgerLabel] {
    /// All labels by name.
    static func labels(accountID: Int) -> Endpoint {
        Endpoint(path: "/api/v3/\(accountID)/labels")
    }
}

extension Endpoint where Response == LedgerLabel {
    /// Creates a label.
    static func createLabel(name: String, accountID: Int) -> Endpoint {
        Endpoint(method: .post, path: "/api/v3/\(accountID)/labels",
                 body: .json(LedgerLabel(id: 0, accountID: accountID, name: name)))
    }

    /// Renames a label.
    static func updateLabel(_ label: LedgerLabel, accountID: Int) -> Endpoint {
        Endpoint(method: .put, path: "/api/v3/\(accountID)/labels/\(label.id)", body: .json(label))
    }
}

extension Endpoint where Response == EmptyResponse {
    /// Deletes a contact. The server refuses while an entry uses it.
    static func deleteContact(id: Int, accountID: Int) -> Endpoint {
        Endpoint(method: .delete, path: "/api/v3/\(accountID)/contacts/\(id)")
    }

    /// Deletes a category. The server refuses while an entry uses it.
    static func deleteCategory(id: Int, accountID: Int) -> Endpoint {
        Endpoint(method: .delete, path: "/api/v3/\(accountID)/categories/\(id)")
    }

    /// Deletes a label and takes it off every entry that has it.
    static func deleteLabel(id: Int, accountID: Int) -> Endpoint {
        Endpoint(method: .delete, path: "/api/v3/\(accountID)/labels/\(id)")
    }
}
