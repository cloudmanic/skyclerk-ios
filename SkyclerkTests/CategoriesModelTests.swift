//
// CategoriesModelTests.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation
import Testing
@testable import Skyclerk

/// Covers the three groups, their delete rules and the kind that is sent.
@MainActor
struct CategoriesModelTests {
    /// Items land in their groups in the server's order.
    @Test func groups() {
        let lists = SortingLists(
            categories: [Category(id: 1, name: "Meals", kind: .expense), Category(id: 2, name: "Sales", kind: .income), Category(id: 3, name: "Rent", kind: .expense)],
            labels: [LedgerLabel(id: 1, name: "Travel")])
        #expect(lists.items(in: .income).map(\.name) == ["Sales"])
        #expect(lists.items(in: .expense).map(\.name) == ["Meals", "Rent"])
        #expect(lists.items(in: .labels).map(\.name) == ["Travel"])
    }

    /// A used category stays and says so. A used label can go, after a warning that names the number.
    @Test func deleteRules() {
        let used = SortingItem(id: 1, name: "Meals", count: 2, group: .expense)
        #expect(!used.canDelete && used.detail == "In use by 2 entries")
        #expect(SortingItem(id: 1, name: "Meals", count: 0, group: .income).canDelete)
        let label = SortingItem(id: 1, name: "Travel", count: 1, group: .labels)
        #expect(label.canDelete && label.detail == "1 entry")
        #expect(label.deleteWarning == "One entry carries this label. It comes off that entry, and the entry stays.")
        #expect(SortingItem(id: 1, name: "T", count: 3, group: .labels).deleteWarning.hasPrefix("3 entries carry this label."))
        #expect(SortingItem(id: 1, name: "T", count: 0, group: .labels).detail == "Not used yet")
    }

    /// Categories go out with the stored type, and a rename keeps it.
    @Test(arguments: [(SortingGroup.income, "2"), (.expense, "1")])
    func sendsTheStoredType(group: SortingGroup, type: String) async throws {
        let transport = StubTransport(body: #"{"id":1,"name":"A","type":"\#(type)"}"#)
        let api = Make.app(transport).api
        try await api.createItem(name: "A", in: group)
        try await api.renameItem(SortingItem(id: 1, name: "A", count: 0, group: group), to: "B")
        try await api.deleteItem(SortingItem(id: 1, name: "A", count: 0, group: group))
        #expect(transport.requests.allSatisfy { $0.url!.path().contains("/categories") })
        for request in transport.requests.prefix(2) {
            let body = try #require(try JSONSerialization.jsonObject(with: request.httpBody!) as? [String: Any])
            #expect(body["type"] as? String == type)
        }
    }

    /// Labels have their own endpoints.
    @Test func labels() async throws {
        let transport = StubTransport(body: #"{"id":1,"name":"A"}"#)
        let api = Make.app(transport).api
        try await api.createItem(name: "A", in: .labels)
        try await api.renameItem(SortingItem(id: 1, name: "A", count: 0, group: .labels), to: "B")
        try await api.deleteItem(SortingItem(id: 1, name: "A", count: 0, group: .labels))
        #expect(transport.requests.allSatisfy { $0.url!.path().contains("/labels") })
        #expect(transport.requests.map(\.httpMethod) == ["POST", "PUT", "DELETE"])
    }
}
