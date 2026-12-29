//
// CategoriesLabelsScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The categories and labels entries are filed under.
struct CategoriesLabelsScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var lists = AccountLoader<SortingLists>()

    var body: some View {
        Screen("Categories & labels", width: .wide) {
            LooseText("Every entry has one category, and as many labels as you like. Tap a name to change it.")
            LoadedContent(lists, loading: "Loading your lists…", retry: load) { lists in
                Columns {
                    VStack(spacing: Metrics.sectionGap) {
                        group(.income, lists)
                        // In two columns the labels fill the room under the short income list.
                        if layout != .compact { group(.labels, lists) }
                    }
                    VStack(spacing: Metrics.sectionGap) {
                        group(.expense, lists)
                        if layout == .compact { group(.labels, lists) }
                    }
                }
            }
        }
        .task(id: app.booksVersion) { await load() }
    }

    /// One of the three groups with its Add row.
    private func group(_ group: SortingGroup, _ lists: SortingLists) -> some View {
        let items = lists.items(in: group)
        return RowGroup(group.title, detail: "\(items.count)") {
            ForEach(items) { row($0) }
            AddRow("Add \(group == .labels ? "a" : "an") \(group.noun)") { await add(to: group) }
        }
    }

    /// One category or label: a tap renames it, the icon deletes it or says why not.
    private func row(_ item: SortingItem) -> some View {
        HStack(spacing: 0) {
            Button { Task { await rename(item) } } label: {
                ListRow(item.name, subtitle: item.detail) { EmptyView() } trailing: {
                    Glyph("pencil").foregroundStyle(Theme.ink2)
                }
            }
            .buttonStyle(RowButtonStyle())
            .accessibilityHint("Changes the name")
            .accessibilityIdentifier(item.name)
            if item.canDelete {
                RowAction("trash", label: "Delete \(item.name)", color: Theme.red) { await delete(item) }
            } else {
                RowAction("lock", label: "\(item.name) is in use", color: Theme.ink2) { await explain(item) }
            }
        }
    }

    /// Loads the lists.
    private func load() async { await lists.load(app) { try await SortingLists.load(app.api) } }

    /// Asks for a name and adds it to a group.
    private func add(to group: SortingGroup) async {
        guard let name = await ask("New \(group.noun)", text: "", confirm: "Add") else { return }
        guard await app.succeeds({ try await app.api.createItem(name: name, in: group) }) else { return }
        changed("\(name) has been added.")
    }

    /// Asks for another name and saves it.
    private func rename(_ item: SortingItem) async {
        guard let name = await ask("Rename \(item.group.noun)", text: item.name, confirm: "Save"), name != item.name else { return }
        guard await app.succeeds({ try await app.api.renameItem(item, to: name) }) else { return }
        changed("\(item.name) is called \(name) from here on.")
    }

    /// Asks for a name. Nil when cancelled or left empty.
    private func ask(_ title: String, text: String, confirm: String) async -> String? {
        guard let name = await app.overlays.prompt(title, fields: [AlertField(placeholder: "Name", text: text)], confirm: confirm)?.first else { return nil }
        guard !name.trimmed.isEmpty else {
            await app.overlays.message("Oops!", "The name field is required.")
            return nil
        }
        return name.trimmed
    }

    /// Deletes after asking.
    private func delete(_ item: SortingItem) async {
        guard await app.overlays.confirm("Delete \(item.name)?", item.deleteWarning, confirm: "Delete", isDestructive: true) else { return }
        guard await app.succeeds({ try await app.api.deleteItem(item) }) else { return }
        changed("\(item.name) has been deleted.")
    }

    /// Says why a category stays.
    private func explain(_ item: SortingItem) async {
        await app.overlays.message("\(item.name) is in use", "It is on \(item.usage). Move \(item.count == 1 ? "it" : "them") to another category first, then you can delete it here.")
    }

    /// Says what happened and loads the lists again, here and wherever they are shown.
    private func changed(_ message: String) {
        Haptics.success()
        app.overlays.toast(message)
        app.booksChanged()
    }
}
