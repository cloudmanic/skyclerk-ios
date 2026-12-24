//
// CategoriesModel.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// The three lists entries are sorted by.
enum SortingGroup: Hashable, CaseIterable, Sendable {
    case income
    case expense
    case labels

    /// The strip above the group.
    var title: String { self == .income ? "Income categories" : self == .expense ? "Expense categories" : "Labels" }
    /// What one of them is called.
    var noun: String { self == .income ? "income category" : self == .expense ? "expense category" : "label" }

    /// The kind of a category group, or nil for labels.
    var kind: EntryKind? { self == .income ? .income : self == .expense ? .expense : nil }
}

/// A category or a label in its list.
struct SortingItem: Equatable, Identifiable, Sendable {
    var id: Int
    var name: String
    /// How many entries use it.
    var count: Int
    var group: SortingGroup

    /// A category stays while entries use it, since every entry needs one. A label can always go.
    var canDelete: Bool { group == .labels || count == 0 }

    /// "Not used yet", "1 entry" or "12 entries".
    var usage: String { count == 0 ? "Not used yet" : "\(count) \(count == 1 ? "entry" : "entries")" }

    /// The quiet line under the name. It says why a category cannot be deleted.
    var detail: String { canDelete ? usage : "In use by \(usage)" }

    /// What to ask before deleting it.
    var deleteWarning: String {
        guard count > 0 else { return "No entry uses it." }
        return "\(count == 1 ? "One entry carries" : "\(count) entries carry") this label. It comes off \(count == 1 ? "that entry" : "all of them"), and the \(count == 1 ? "entry stays" : "entries stay")."
    }
}

/// Everything entries can be sorted by.
struct SortingLists: Equatable, Sendable {
    var items: [SortingItem]

    /// Loads the categories and the labels of the active account.
    @MainActor static func load(_ api: SkyclerkAPI) async throws -> SortingLists {
        async let categories = api.categories()
        async let labels = api.labels()
        return try await SortingLists(categories: categories, labels: labels)
    }

    /// Puts both lists together.
    init(categories: [Category], labels: [LedgerLabel]) {
        items = categories.map { SortingItem(id: $0.id, name: $0.name, count: $0.count, group: $0.kind == .income ? .income : .expense) }
            + labels.map { SortingItem(id: $0.id, name: $0.name, count: $0.count, group: .labels) }
    }

    /// The items of one group, in the server's order.
    func items(in group: SortingGroup) -> [SortingItem] { items.filter { $0.group == group } }
}

/// The changes, whichever kind of item they are for.
extension SkyclerkAPI {
    /// Creates a category or a label.
    func createItem(name: String, in group: SortingGroup) async throws {
        if let kind = group.kind { _ = try await createCategory(name: name, kind: kind) } else { _ = try await createLabel(name: name) }
    }

    /// Renames a category or a label. A category keeps its kind.
    func renameItem(_ item: SortingItem, to name: String) async throws {
        if let kind = item.group.kind {
            _ = try await renameCategory(Category(id: item.id, name: item.name, kind: kind), to: name)
        } else {
            _ = try await renameLabel(LedgerLabel(id: item.id, name: item.name), to: name)
        }
    }

    /// Deletes a category or a label.
    func deleteItem(_ item: SortingItem) async throws {
        if item.group == .labels { try await deleteLabel(id: item.id) } else { try await deleteCategory(id: item.id) }
    }
}
