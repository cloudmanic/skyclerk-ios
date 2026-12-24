//
// ContactsModel.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The contacts in the order and groups of an address book.
enum ContactBook {
    /// The contacts filed under one letter.
    struct Section: Equatable, Identifiable {
        var letter: String
        var contacts: [Contact]
        var id: String { letter }
    }

    /// Below this many contacts the letters would be mostly headers.
    static let lettersFrom = 25

    /// Loads every contact, page by page.
    @MainActor static func loadAll(_ api: SkyclerkAPI) async throws -> [Contact] {
        var contacts: [Contact] = []
        var known: Set<Int> = []
        var page = 1
        while true {
            let next = try await api.contacts(search: "", page: page, limit: 500)
            // The server's order leaves people without a company tied, so two pages can hold the same one.
            contacts += next.items.filter { known.insert($0.id).inserted }
            guard !next.isLastPage, !next.items.isEmpty else { return sorted(contacts) }
            page += 1
        }
    }

    /// Sorts by the name on screen. The server sorts by company and puts people first.
    static func sorted(_ contacts: [Contact]) -> [Contact] {
        contacts.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
    }

    /// The contacts whose company, name or email contains the text.
    static func matching(_ text: String, in contacts: [Contact]) -> [Contact] {
        let needle = text.trimmed
        guard !needle.isEmpty else { return contacts }
        return contacts.filter { contact in
            [contact.name, contact.personName, contact.email].contains { $0.localizedCaseInsensitiveContains(needle) }
        }
    }

    /// Groups sorted contacts by first letter. What does not start with a letter goes last under "#".
    static func sections(_ contacts: [Contact]) -> [Section] {
        let groups = Dictionary(grouping: contacts) { contact in
            let first = contact.displayName.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil).first
            return first.flatMap { $0.isLetter ? String($0).uppercased() : nil } ?? "#"
        }
        return groups.keys.sorted { ($0 == "#" ? 1 : 0, $0) < ($1 == "#" ? 1 : 0, $1) }.map { Section(letter: $0, contacts: groups[$0]!) }
    }

    /// Deals items into columns of about the same weight without changing their order, so each column reads downwards.
    static func columns<Item>(_ items: [Item], count: Int, weight: (Item) -> Int = { _ in 1 }) -> [[Item]] {
        guard count > 1 else { return [items] }
        let total = items.map(weight).reduce(0, +)
        var columns = Array(repeating: [Item](), count: count)
        var sum = 0
        for item in items {
            columns[min(count - 1, sum * count / max(1, total))].append(item)
            sum += weight(item)
        }
        return columns.filter { !$0.isEmpty }
    }

    /// The quiet lines under a contact's name: the person at a company, then the first way to reach them.
    static func detail(of contact: Contact) -> String? {
        let person = contact.name.isEmpty ? "" : contact.personName
        let parts = [person, contact.email.isEmpty ? contact.phone : contact.email].filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: "\n")
    }
}
