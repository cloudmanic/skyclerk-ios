//
// LedgerFilterScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Picks a year, a category and labels for the Ledger. Nothing changes until "Show entries". Shown in a sheet.
struct LedgerFilterScreen: View {
    @Environment(AppModel.self) private var app
    /// The choices so far, or nil until the first change.
    @State private var changed: LedgerFilter?

    private var choice: LedgerFilter { changed ?? app.ledger.filter }

    var body: some View {
        let summary = app.ledger.summary
        Screen("Filter", headline: "Show only these.", trailing: trailing, width: .form) {
            if summary.years.isEmpty, summary.categories.isEmpty, summary.labels.isEmpty {
                EmptyState(icon: "line.3.horizontal.decrease", title: "Nothing to filter by yet",
                           message: "Years, categories and labels show up here once entries use them.")
            }
            if !summary.years.isEmpty {
                words("Year", hint: "Pick one") {
                    ForEach(summary.years) { year in
                        ChoiceWord(String(year.year), count: year.count, isOn: choice.year == year.year) {
                            change { $0.year = $0.year == year.year ? nil : year.year }
                        }
                    }
                }
            }
            if !summary.labels.isEmpty {
                words("Labels", hint: "Any of these") {
                    ForEach(summary.labels) { label in
                        ChoiceWord(label.name, count: label.count, isOn: choice.labels.contains { $0.id == label.id }) {
                            change { $0.toggle(.init(label)) }
                        }
                    }
                }
            }
            if !summary.categories.isEmpty { categories(summary.categories) }
        } bottom: {
            if choice.choiceCount > 0 {
                Button("Clear") { change { $0.clearChoices() } }
                    .buttonStyle(.pill(.plain, size: .big, fills: false))
                    .accessibilityIdentifier("filter-clear")
            }
            Button("Show entries", action: apply)
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("filter-apply")
        }
    }

    /// Reminds of the type the counts follow.
    private var trailing: String? {
        switch app.ledger.filter.kind {
        case .income: "Income only"
        case .expense: "Expenses only"
        case nil: nil
        }
    }

    /// Choices short enough to stand beside each other, under their heading.
    private func words(_ title: String, hint: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel(title)
                Spacer()
                Text(hint).type(Typography.label).foregroundStyle(Theme.ink2)
            }
            Theme.rule2.frame(height: Metrics.Border.rule2).accessibilityHidden(true)
            WrapRow(spacing: 22, lineSpacing: 0) { content() }
        }
    }

    /// The categories, of which one can be chosen. A second tap takes the choice back.
    private func categories(_ options: [LedgerSummary.Option]) -> some View {
        RowGroup("Categories") {
            Text("Pick one").type(Typography.label).foregroundStyle(Theme.ink2)
        } content: {
            ForEach(options) { option in
                let isOn = choice.category?.id == option.id
                Button {
                    Haptics.select()
                    change { $0.category = isOn ? nil : .init(option) }
                } label: {
                    ListRow(option.name) { CheckMark(isOn: isOn, isRound: true) } trailing: {
                        Text(String(option.count)).type(Typography.moneySmall).foregroundStyle(Theme.ink2)
                    }
                }
                .buttonStyle(RowButtonStyle())
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("filter-\(option.name)")
            }
        }
    }

    /// Changes the choices.
    private func change(_ edit: (inout LedgerFilter) -> Void) {
        var next = choice
        edit(&next)
        changed = next
    }

    /// Closes the sheet and filters the list behind it.
    private func apply() {
        let next = choice
        app.router.dismissSheet()
        guard next != app.ledger.filter else { return }
        Task { await app.ledger.apply { $0 = next } }
    }
}

/// A word that gets the highlighter when chosen, with how many entries it stands for.
private struct ChoiceWord: View {
    var text: String
    var count: Int
    var isOn: Bool
    var action: () -> Void

    /// Creates a choice.
    init(_ text: String, count: Int, isOn: Bool, action: @escaping () -> Void) {
        self.text = text
        self.count = count
        self.isOn = isOn
        self.action = action
    }

    var body: some View {
        Button {
            Haptics.select()
            action()
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(text).type(Typography.mini).lineLimit(1)
                Text(String(count)).type(Typography.meta)
            }
            .foregroundStyle(isOn ? Theme.onSun : Theme.ink)
            .marked(isOn: isOn, outset: 7)
            .frame(minWidth: Metrics.minTap, minHeight: Metrics.minTap, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .motion(Motion.quick, value: isOn)
        .accessibilityLabel("\(text), \(EntryWords.count(count))")
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("filter-\(text)")
    }
}
