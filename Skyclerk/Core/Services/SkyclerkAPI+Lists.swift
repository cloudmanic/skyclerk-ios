//
// SkyclerkAPI+Lists.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Contacts, categories and labels.
extension SkyclerkAPI {
    /// Loads all contacts for the picker.
    func contacts() async throws -> [Contact] {
        try await client.send(.contacts(accountID: accountID()))
    }

    /// Loads one page of contacts whose company, first or last name contains the text. People without a company come first,
    /// because the server orders by company name.
    func contacts(search: String, page: Int = 1, limit: Int = 100) async throws -> Page<Contact> {
        let text = search.trimmingCharacters(in: .whitespaces)
        return try await client.sendPage(.contacts(search: text, page: page, limit: limit, accountID: accountID()))
    }

    /// Loads one contact.
    func contact(id: Int) async throws -> Contact {
        try await client.send(.contact(id: id, accountID: accountID()))
    }

    /// Creates a contact. It needs a company name, or a first and last name.
    func createContact(_ contact: Contact) async throws -> Contact {
        let saved = try await client.send(.createContact(contact, accountID: accountID()))
        track(.contact(.create))
        return saved
    }

    /// Saves a contact. Start from a loaded one, because every field is replaced. The fax and account number can only be
    /// set when a contact is created; the server ignores changes to them.
    func updateContact(_ contact: Contact) async throws -> Contact {
        let saved = try await client.send(.updateContact(contact, accountID: accountID()))
        track(.contact(.update))
        return saved
    }

    /// Deletes a contact. The server refuses while an entry uses it.
    func deleteContact(id: Int) async throws {
        _ = try await client.send(.deleteContact(id: id, accountID: accountID()))
        track(.contact(.delete))
    }

    /// Loads all categories by name, with their usage.
    func categories() async throws -> [Category] {
        try await client.send(.categories(accountID: accountID()))
    }

    /// Loads the categories of one kind for the picker.
    func categories(_ kind: EntryKind) async throws -> [Category] {
        try await categories().filter { $0.kind == kind }
    }

    /// Creates a category.
    func createCategory(name: String, kind: EntryKind) async throws -> Category {
        let category = try await client.send(.createCategory(name: name, kind: kind, accountID: accountID()))
        track(.category(.create))
        return category
    }

    /// Renames a category. The answer has no usage count.
    func renameCategory(_ category: Category, to name: String) async throws -> Category {
        let request = Category(id: category.id, name: name, kind: category.kind)
        let saved = try await client.send(.updateCategory(request, accountID: accountID()))
        track(.category(.update))
        return saved
    }

    /// Deletes a category. The server refuses while an entry uses it.
    func deleteCategory(id: Int) async throws {
        _ = try await client.send(.deleteCategory(id: id, accountID: accountID()))
        track(.category(.delete))
    }

    /// Loads all labels by name, with their usage.
    func labels() async throws -> [LedgerLabel] {
        try await client.send(.labels(accountID: accountID()))
    }

    /// Creates a label.
    func createLabel(name: String) async throws -> LedgerLabel {
        let label = try await client.send(.createLabel(name: name, accountID: accountID()))
        track(.label(.create))
        return label
    }

    /// Renames a label. The answer has no usage count.
    func renameLabel(_ label: LedgerLabel, to name: String) async throws -> LedgerLabel {
        let account = try accountID()
        let request = LedgerLabel(id: label.id, accountID: account, name: name)
        let saved = try await client.send(.updateLabel(request, accountID: account))
        track(.label(.update))
        return saved
    }

    /// Deletes a label, even one in use, and takes it off its entries.
    func deleteLabel(id: Int) async throws {
        _ = try await client.send(.deleteLabel(id: id, accountID: accountID()))
        track(.label(.delete))
    }
}
