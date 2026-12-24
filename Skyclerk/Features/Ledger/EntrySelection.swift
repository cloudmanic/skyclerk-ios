//
// EntrySelection.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The rows ticked for deleting.
struct EntrySelection: Equatable {
    private(set) var ids: Set<Int> = []

    var count: Int { ids.count }
    var isEmpty: Bool { ids.isEmpty }

    /// Whether a row is ticked.
    func contains(_ id: Int) -> Bool { ids.contains(id) }

    /// Ticks or unticks a row.
    mutating func toggle(_ id: Int) { ids.formSymmetricDifference([id]) }

    /// Whether every row on screen is ticked.
    func hasAll(of entries: [LedgerEntry]) -> Bool { !entries.isEmpty && entries.allSatisfy { ids.contains($0.id) } }

    /// Ticks every row on screen, or none when they all are.
    mutating func toggleAll(of entries: [LedgerEntry]) { ids = hasAll(of: entries) ? [] : Set(entries.map(\.id)) }

    /// Drops rows that are no longer listed, so nothing out of sight is ever deleted.
    mutating func keep(only entries: [LedgerEntry]) { ids.formIntersection(entries.map(\.id)) }

    /// The question before deleting.
    var question: String { "Are you sure you want to delete \(Self.phrase(count))?" }

    /// "1 ledger entry", "3 ledger entries".
    static func phrase(_ count: Int) -> String { count == 1 ? "1 ledger entry" : "\(count) ledger entries" }
}

extension LedgerFilter {
    /// Changes the type. A category belongs to one type, so it goes when switching straight from one to the other.
    mutating func switchKind(to new: EntryKind?) {
        if kind != nil, new != nil, kind != new { category = nil }
        kind = new
    }

    /// How many choices were made in the Filter sheet. The type and the search have their own controls.
    var choiceCount: Int { (category == nil ? 0 : 1) + labels.count + (year == nil ? 0 : 1) }

    /// Drops the Filter sheet's choices.
    mutating func clearChoices() {
        category = nil
        labels = []
        year = nil
    }
}
