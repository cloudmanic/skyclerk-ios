//
// LedgerFilter.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// What the ledger list shows. Everything set has to match, except that one of the labels is enough.
struct LedgerFilter: Sendable, Equatable {
    /// A chosen category or label, with its name so the screen can show it without a lookup.
    struct Item: Sendable, Equatable, Hashable, Identifiable {
        var id: Int
        var name: String

        /// Creates an item directly.
        init(id: Int, name: String) {
            self.id = id
            self.name = name
        }

        /// Takes a category, for example one tapped in a row.
        init(_ category: Category) { self.init(id: category.id, name: category.name) }

        /// Takes a label, for example one tapped in a row.
        init(_ label: LedgerLabel) { self.init(id: label.id, name: label.name) }

        /// Takes a line of the filter lists.
        init(_ option: LedgerSummary.Option) { self.init(id: option.id, name: option.name) }
    }

    var kind: EntryKind?
    /// Looks only at the contact's company, first and last name; the server searches nothing else.
    var search = ""
    var category: Item?
    var labels: [Item] = []
    var year: Int?

    /// Whether nothing is filtered at all.
    var isEmpty: Bool { self == LedgerFilter() }

    /// The search without the space a keyboard adds after a word.
    var searchText: String { search.trimmingCharacters(in: .whitespaces) }

    /// Adds the label, or removes it when it is already chosen.
    mutating func toggle(_ label: Item) {
        if labels.contains(where: { $0.id == label.id }) {
            labels.removeAll { $0.id == label.id }
        } else {
            labels.append(label)
        }
    }

    /// The query the server understands. A year is sent as a range up to January 1, because the server's own year
    /// filter ends when December 31 begins.
    var query: [URLQueryItem] {
        var items = [URLQueryItem(name: "type", value: kind?.rawValue ?? ""), URLQueryItem(name: "search", value: searchText)]
        if let category { items.append(URLQueryItem(name: "category_id", value: String(category.id))) }
        if !labels.isEmpty {
            items.append(URLQueryItem(name: "label_ids", value: labels.map { String($0.id) }.joined(separator: ",")))
        }
        if let year {
            items.append(URLQueryItem(name: "start_date", value: "\(year)-01-01"))
            items.append(URLQueryItem(name: "end_date", value: "\(year + 1)-01-01"))
        }
        return items
    }

    /// Whether the server skipped the search or the labels. It does that when nothing matches them, and then lists
    /// everything, which one row is enough to tell.
    func wasIgnored(in entries: [LedgerEntry]) -> Bool {
        guard let entry = entries.first else { return false }
        let names = [entry.contact.name, entry.contact.firstName, entry.contact.lastName]
        // The server reads these two as wildcards, so a row need not contain them.
        let isPlain = !searchText.contains(where: { "%_".contains($0) })
        if !searchText.isEmpty, isPlain, !names.contains(where: { $0.range(of: searchText, options: .caseInsensitive) != nil }) {
            return true
        }
        let chosen = Set(labels.map(\.id))
        return !chosen.isEmpty && chosen.isDisjoint(with: entry.labels.map(\.id))
    }
}

/// The three totals for a filter.
struct LedgerTotals: Decodable, Sendable, Equatable {
    var income: Decimal
    /// Zero or negative.
    var expense: Decimal
    var profit: Decimal

    static let zero = LedgerTotals(income: 0, expense: 0, profit: 0)

    enum CodingKeys: String, CodingKey { case income, expense, profit }

    /// Creates totals directly.
    init(income: Decimal, expense: Decimal, profit: Decimal) {
        self.income = income
        self.expense = expense
        self.profit = profit
    }

    /// The server rounds negative numbers a cent short. A profit is positive and right, so the expenses follow from it.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        income = try values.cents(.income)
        profit = try values.cents(.profit)
        expense = try profit >= 0 ? profit - income : values.cents(.expense)
    }
}

/// The filter lists: what the ledger contains and how often. It depends on the type of entry only, not on the other filters.
struct LedgerSummary: Decodable, Sendable, Equatable {
    /// A category or label in use.
    struct Option: Decodable, Sendable, Equatable, Identifiable {
        var id: Int
        var name: String
        var count: Int
    }

    /// A year with entries.
    struct Year: Decodable, Sendable, Equatable, Identifiable {
        var year: Int
        var count: Int

        var id: Int { year }
    }

    /// Latest first.
    var years: [Year] = []
    var labels: [Option] = []
    var categories: [Option] = []

    static let empty = LedgerSummary()

    enum CodingKeys: String, CodingKey { case years, labels, categories }

    /// Creates empty lists.
    init() {}

    /// Reads a missing or null list as empty.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        years = try values.value(.years, default: [])
        labels = try values.value(.labels, default: [])
        categories = try values.value(.categories, default: [])
    }
}
