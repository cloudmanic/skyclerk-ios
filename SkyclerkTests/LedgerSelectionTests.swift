//
// LedgerSelectionTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Ticking rows, and what the filter controls send.
struct LedgerSelectionTests {
    /// Rows with these ids.
    private func rows(_ ids: Int...) -> [LedgerEntry] {
        ids.map { LedgerEntry(id: $0, date: Date(), amount: 1, contact: Contact(id: 1, name: "Acme"), category: Category(id: 1, name: "Sales", kind: .income)) }
    }

    /// One by one, all, none, and never a row that is not listed.
    @Test func ticking() {
        var selection = EntrySelection()
        selection.toggle(1)
        selection.toggle(2)
        selection.toggle(1)
        #expect(selection.ids == [2] && selection.question == "Are you sure you want to delete 1 ledger entry?")
        selection.toggleAll(of: rows(1, 2, 3))
        #expect(selection.hasAll(of: rows(1, 2, 3)) && selection.question == "Are you sure you want to delete 3 ledger entries?")
        selection.keep(only: rows(3, 4))
        #expect(selection.ids == [3] && !selection.hasAll(of: rows(3, 4)))
        selection.toggleAll(of: rows(3))
        #expect(selection.isEmpty && !selection.hasAll(of: []))
    }

    /// A category goes with its type, but looking closer at one type keeps it.
    @Test func switchingKind() {
        var filter = LedgerFilter(category: .init(id: 4, name: "Rent"), year: 2026)
        filter.switchKind(to: .expense)
        #expect(filter.category?.id == 4)
        filter.switchKind(to: .income)
        #expect(filter.category == nil && filter.year == 2026 && filter.kind == .income)
    }

    /// The choices of the Filter sheet reach the query together, and clearing them keeps the type and search.
    @Test func choicesToQuery() {
        var filter = LedgerFilter(kind: .expense, search: "acme ")
        filter.category = .init(id: 4, name: "Rent")
        filter.toggle(.init(id: 1, name: "A"))
        filter.toggle(.init(id: 2, name: "B"))
        filter.year = 2026
        #expect(filter.choiceCount == 4)
        #expect(filter.query.map { "\($0.name)=\($0.value ?? "")" } == [
            "type=expense", "search=acme", "category_id=4", "label_ids=1,2", "start_date=2026-01-01", "end_date=2027-01-01"])
        filter.clearChoices()
        #expect(filter == LedgerFilter(kind: .expense, search: "acme "))
    }
}
