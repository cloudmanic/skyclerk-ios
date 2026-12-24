//
// EntryProblems.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// What the server did not like about an entry, sorted by where the editor shows it.
struct EntryProblems: Equatable {
    /// The fields that can show a message, in the order they stand in the form. Raw values are the server's.
    enum Field: String, CaseIterable {
        case amount
        case contact
        case category
        case date
    }

    private var texts: [Field: String] = [:]

    /// The message for a field, or nil.
    subscript(_ field: Field) -> String? {
        get { texts[field] }
        set { texts[field] = newValue }
    }

    /// The highest field with a message, to scroll to.
    var first: Field? { Field.allCases.first { texts[$0] != nil } }

    /// Starts without problems.
    init() {}

    /// Reads an error. The second part is what belongs to no field and needs a dialog.
    static func read(_ error: any Error) -> (fields: EntryProblems, rest: String?) {
        var problems = EntryProblems()
        guard case let .server(_, message, fields)? = error as? APIError else { return (problems, error.userMessage) }
        var others: [String] = []
        for (key, text) in fields.sorted(by: { $0.key < $1.key }) {
            if let field = Field(rawValue: key) { problems[field] = text } else { others.append(text) }
        }
        if let message { others.insert(message, at: 0) }
        if others.isEmpty, problems.first == nil { others = [error.userMessage] }
        return (problems, others.isEmpty ? nil : others.joined(separator: "\n"))
    }
}
