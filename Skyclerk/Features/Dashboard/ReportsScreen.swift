//
// ReportsScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Where the money came from and went, by category, label or contact, for any days: a chart, the table under it,
/// and the same rows as a file.
struct ReportsScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var model = ReportsModel()

    /// Everything a change of which means another question for the server.
    private struct Question: Hashable {
        var kind: ReportKind
        var start: Date
        var end: Date
        var books: Int
    }

    var body: some View {
        @Bindable var model = model
        Screen("Reports", headline: model.kind.headline, trailing: layout == .compact ? nil : model.range.text(), width: .wide,
               placement: .side) {
            ReportPresetRow(range: $model.range).padding(.top, 14)
        } content: {
            RuledStack {
                PickerRow("Report", value: model.kind.title) { Task { await pickKind() } }
                ReportDayRows(range: $model.range)
            }
            result
            statementLink
        } bottom: {
            export
        }
        .task(id: Question(kind: model.kind, start: model.range.start, end: model.range.end, books: app.booksVersion)) {
            await model.load(from: app)
        }
    }

    /// The chart and the table, or what stands in for them.
    @ViewBuilder private var result: some View {
        if let table = model.table {
            Group {
                if table.isEmpty {
                    EmptyState(icon: "calendar", title: "Nothing in this range", message: "No entries fall between these two days. Try other dates.")
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("report-empty")
                } else {
                    ReportChart(table: table)
                    rows(table)
                }
            }
            // Rows of the days asked before stay in place, dimmed, until the answer for the chosen days arrives.
            .opacity(model.isCurrent ? 1 : 0.5)
        } else if let message = model.errorMessage {
            ErrorState(message) { Task { await model.load(from: app) } }
        } else {
            LoadingState("Adding it up…")
        }
    }

    /// The table: a name and its amount per row, and under a firm rule the sum where the rows add up to something.
    private func rows(_ table: ReportTable) -> some View {
        RowGroup(table.kind.nameTitle, detail: String(table.rows.count)) {
            Text("Amount").type(Typography.label).foregroundStyle(Theme.ink2)
        } content: {
            ForEach(table.rows) { row in
                HStack(spacing: 12) {
                    Text(row.name.isEmpty ? "No name" : row.name).type(Typography.bodyStrong).foregroundStyle(Theme.ink).lineLimit(2)
                    Spacer(minLength: 8)
                    MoneyText(row.amount)
                }
                .padding(.vertical, 8)
                .frame(minHeight: 46)
                .accessibilityElement(children: .combine)
            }
            if let total = table.total, let title = table.kind.totalTitle {
                HStack(spacing: 12) {
                    Text(title).type(Typography.name).foregroundStyle(Theme.ink)
                    Spacer(minLength: 8)
                    MoneyText(total, sign: .negative, style: Typography.moneyBig).minimumScaleFactor(0.6)
                }
                .frame(minHeight: 54)
                .firmRuleAbove()
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("report-total")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("report-table")
    }

    /// The way to the statement, which is the same books as one page.
    private var statementLink: some View {
        RowGroup {
            NavRow("Income Statement", subtitle: "Income, expenses and profit on one page", icon: "list.bullet.rectangle.fill") {
                app.router.push(.incomeStatement)
            }
        }
    }

    /// The main action: the table as a file, handed to the share sheet. Off while there are no rows to hand over.
    @ViewBuilder private var export: some View {
        let table = model.isCurrent ? model.table : nil
        ShareLink(item: table?.file ?? ReportFile(name: model.kind.fileName, text: ""), preview: SharePreview(model.kind.fileName)) {
            Label("Export", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(.pill(.main, size: .big))
        .disabled(table?.isEmpty != false)
        .accessibilityIdentifier("report-export")
    }

    /// Offers the four reports.
    private func pickKind() async {
        let options = ReportKind.allCases.map { PickerOption(value: $0, label: $0.title) }
        guard let kind = await app.overlays.pickOne("Report", options: options, selected: model.kind) else { return }
        model.kind = kind
    }
}

private extension ReportKind {
    /// The sentence the hero shows, which says what question the report answers.
    var headline: String {
        switch self {
        case .category, .label: "Where the money went."
        case .incomeByContact: "Who paid you."
        case .expenseByContact: "Who you paid."
        }
    }
}
