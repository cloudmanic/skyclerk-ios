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
        Screen("Income Statement", width: .wide, placement: .side) {
            // The words come first, so they stay under the finger when the figure below them comes and goes.
            ReportPresetRow(range: $model.range).padding(.top, 14)
            if let statement = model.statement, !statement.isEmpty {
                summary(statement).opacity(model.isCurrent ? 1 : 0.5)
            }
        } content: {
            RuledStack { ReportDayRows(range: $model.range) }
            result
        } bottom: {
            share
        }
        .task(id: Question(start: model.range.start, end: model.range.end, books: app.booksVersion)) {
            await model.load(from: app)
        }
        // Tied to the screen, so leaving it or choosing other days stops the download.
        .task(id: model.pdfRange) { await model.fetchPDF(from: app) }
    }

    /// The result in one figure, with both totals where the hero has a column to itself.
    private func summary(_ statement: IncomeStatement) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Figure(Money.text(statement.profit, in: app.activeAccount, sign: .minus), style: Typography.moneyHuge.sized(60),
                   flow: MoneyFlow(signOf: statement.profit))
            Text(statement.profit < 0 ? "loss" : "profit").type(Typography.verb).foregroundStyle(Theme.heroInk)
            if layout != .compact {
                TotalsStrip([.init("came in", statement.totalIncome, flow: .incoming),
                             .init("went out", statement.totalExpenses, flow: .outgoing)])
                    .padding(.top, 14)
            }
        }
        .padding(.top, 14)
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

    /// The statement as it would be printed: whose it is and for which days, the two halves, and the result between
    /// a firm rule and a double one.
    private func paper(_ statement: IncomeStatement) -> some View {
        VStack(alignment: .leading, spacing: Metrics.sectionGap) {
            VStack(alignment: .leading, spacing: 4) {
                Text(app.activeAccount?.name ?? "").type(Typography.headline).foregroundStyle(Theme.ink)
                Text(statement.range.text()).type(Typography.label).foregroundStyle(Theme.ink2)
            }
            section("Income", statement.income, total: "Total income", statement.totalIncome, flow: .incoming)
            section("Expenses", statement.expenses, total: "Total expenses", statement.totalExpenses, flow: .outgoing)
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(statement.profit < 0 ? "Loss" : "Profit").type(Typography.headline).foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                MoneyText(statement.profit, sign: .negative, style: Typography.moneyBig.sized(26)).minimumScaleFactor(0.6)
            }
            .frame(minHeight: 60)
            .firmRuleAbove()
            .overlay(alignment: .bottom) {
                VStack(spacing: 3) {
                    Theme.rule2.frame(height: Metrics.Border.rule2)
                    Theme.rule2.frame(height: Metrics.Border.rule2)
                }
                .accessibilityHidden(true)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("statement-profit")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("statement")
    }

    /// One half of the statement: a heading, a ruled line per category, and the total under a firm rule.
    private func section(_ title: String, _ rows: [NamedAmount], total: String, _ sum: Decimal, flow: MoneyFlow) -> some View {
        RowGroup(title) {
            if rows.isEmpty { line("None", 0, flow: nil) }
            ForEach(rows) { row in line(row.name.isEmpty ? "No name" : row.name, row.amount, flow: flow) }
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(total).type(Typography.name).foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                MoneyText(sum, sign: .negative, tone: .flow(flow), style: Typography.moneyBig.sized(18)).minimumScaleFactor(0.6)
            }
            .frame(minHeight: 48)
            .firmRuleAbove()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("statement-\(total)")
        }
    }

    /// One category with its figure in the right-hand column, in the colour of its half. Without one the line is quiet.
    private func line(_ name: String, _ amount: Decimal, flow: MoneyFlow?) -> some View {
        HStack(spacing: 12) {
            Text(name).type(Typography.body).foregroundStyle(flow == nil ? Theme.ink2 : Theme.ink).lineLimit(2)
            Spacer(minLength: 8)
            if let flow {
                MoneyText(amount, sign: .negative, tone: .flow(flow), style: Typography.bodyStrong)
            } else {
                MoneyText(amount, sign: .negative, tone: .inherit, style: Typography.bodyStrong).foregroundStyle(Theme.ink2)
            }
        }
        .padding(.vertical, 6)
        .frame(minHeight: 42)
        .accessibilityElement(children: .combine)
    }

    /// The two ways out of the app: the statement as a PDF to read or print, and as a file for a spreadsheet.
    /// Both rest while the PDF is on its way, since only one share sheet can be open.
    @ViewBuilder private var share: some View {
        @Bindable var model = model
        let statement = model.isCurrent ? model.statement : nil
        let isOff = statement?.isEmpty != false || model.isFetchingPDF
        Button { model.requestPDF() } label: {
            if model.isFetchingPDF { ButtonSpinner(size: 8) } else { Label("PDF", systemImage: "square.and.arrow.up") }
        }
        .buttonStyle(.pill(.plain, size: .big))
        .disabled(isOff)
        .accessibilityLabel(model.isFetchingPDF ? "Loading the PDF" : "Share as PDF")
        .accessibilityIdentifier("statement-share-pdf")
        .shareSheet(file: $model.pdf)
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
