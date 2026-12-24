//
// IncomeStatementScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Income and expenses by category for any days, set as a statement: ruled lines, figures in a column,
/// totals under each half and the profit at the foot.
struct IncomeStatementScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var model = IncomeStatementModel()

    /// Everything a change of which means another question for the server.
    private struct Question: Hashable {
        var start: Date
        var end: Date
        var books: Int
    }

    var body: some View {
        @Bindable var model = model
        Screen("Income Statement", width: .wide) {
            Columns {
                VStack(spacing: 14) {
                    ReportRangeCard(range: $model.range)
                    if layout != .compact, let statement = model.statement, !statement.isEmpty {
                        TotalsStrip([.init("Income", statement.totalIncome), .init("Expenses", statement.totalExpenses),
                                     .init("Profit", statement.profit, isHighlighted: true)])
                            .opacity(model.isCurrent ? 1 : 0.5)
                    }
                }
                result
            }
        } bottom: {
            share
        }
        .task(id: Question(start: model.range.start, end: model.range.end, books: app.booksVersion)) {
            await model.load(from: app)
        }
    }

    /// The statement, or what stands in for it.
    @ViewBuilder private var result: some View {
        if let statement = model.statement {
            Group {
                if statement.isEmpty {
                    EmptyState(icon: "calendar", title: "Nothing in this range", message: "No entries fall between these two days. Try other dates.")
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("statement-empty")
                } else {
                    paper(statement)
                }
            }
            // The statement of the days asked before stays in place, dimmed, until the one for the chosen days arrives.
            .opacity(model.isCurrent ? 1 : 0.5)
        } else if let message = model.errorMessage {
            ErrorState(message) { Task { await model.load(from: app) } }
        } else {
            LoadingState("Adding it up…")
        }
    }

    /// The statement as one sheet of paper.
    private func paper(_ statement: IncomeStatement) -> some View {
        PaperCard(padding: 0) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(app.activeAccount?.name ?? "").type(Typography.cardTitle).foregroundStyle(Theme.ink)
                    Text(statement.range.text()).type(Typography.small).fontWeight(.semibold).foregroundStyle(Theme.ink2)
                }
                .padding(.horizontal, Metrics.Space.l)
                .padding(.top, Metrics.Space.l)
                .padding(.bottom, Metrics.Space.m)
                section("Income", statement.income, total: "Total income", statement.totalIncome)
                section("Expenses", statement.expenses, total: "Total expenses", statement.totalExpenses)
                VStack(spacing: 3) {
                    Theme.rule2.frame(height: Metrics.Border.card)
                    Theme.rule2.frame(height: Metrics.Border.card)
                }
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(statement.profit < 0 ? "Loss" : "Profit").type(Typography.label).foregroundStyle(Theme.ink)
                    Spacer(minLength: 8)
                    MoneyText(statement.profit, sign: .negative, tone: .ledger, style: Typography.moneyBig.sized(26))
                        .minimumScaleFactor(0.6)
                }
                .padding(.horizontal, Metrics.Space.l)
                .frame(minHeight: 64)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("statement-profit")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("statement")
    }

    /// One half of the statement: a heading strip, a ruled line per category, and the total under a full rule.
    private func section(_ title: String, _ rows: [NamedAmount], total: String, _ sum: Decimal) -> some View {
        VStack(spacing: 0) {
            HStack {
                SectionLabel(title)
                Spacer()
            }
            .padding(.horizontal, Metrics.Space.l)
            .frame(minHeight: 34)
            .background(Theme.panel)
            .overlay(alignment: .top) { Theme.rule2.frame(height: Metrics.Border.card) }
            .overlay(alignment: .bottom) { Theme.rule2.frame(height: Metrics.Border.card) }
            if rows.isEmpty {
                line("None", 0, isQuiet: true)
            }
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 { RowRule().padding(.leading, Metrics.Space.l) }
                line(row.name.isEmpty ? "No name" : row.name, row.amount)
            }
            Theme.rule2.frame(height: Metrics.Border.hairline).padding(.leading, Metrics.Space.l)
            HStack(spacing: 12) {
                Text(total).type(Typography.bodyStrong).foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                MoneyText(sum, sign: .negative, tone: .inherit, style: Typography.money.sized(15.5)).foregroundStyle(Theme.ink)
            }
            .padding(.horizontal, Metrics.Space.l)
            .frame(minHeight: 46)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("statement-\(total)")
        }
    }

    /// One category with its figure in the right-hand column.
    private func line(_ name: String, _ amount: Decimal, isQuiet: Bool = false) -> some View {
        HStack(spacing: 12) {
            Text(name).type(Typography.body).foregroundStyle(isQuiet ? Theme.ink2 : Theme.ink2).lineLimit(2)
            Spacer(minLength: 8)
            MoneyText(amount, sign: .negative, tone: .inherit).foregroundStyle(isQuiet ? Theme.ink2 : Theme.ink)
        }
        .padding(.horizontal, Metrics.Space.l)
        .frame(minHeight: 40)
        .accessibilityElement(children: .combine)
    }

    /// The two ways out of the app: the statement as text to paste anywhere, and as a file for a spreadsheet.
    @ViewBuilder private var share: some View {
        let statement = model.isCurrent ? model.statement : nil
        let isOff = statement?.isEmpty != false
        ShareLink(item: statement?.text(business: app.activeAccount?.name ?? "", account: app.activeAccount) ?? "") {
            Label("Text", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(.pill(.plain, size: .big))
        .disabled(isOff)
        .accessibilityLabel("Share as text")
        .accessibilityIdentifier("statement-share-text")
        ShareLink(item: statement?.file ?? ReportFile(name: "skyclerk-income-statement.csv", text: ""),
                  preview: SharePreview("skyclerk-income-statement.csv")) {
            Label("CSV", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(.pill(.main, size: .big))
        .disabled(isOff)
        .accessibilityLabel("Share as CSV")
        .accessibilityIdentifier("statement-share-csv")
    }
}
