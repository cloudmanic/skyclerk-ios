//
// DashboardScreen.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The first place: what was made, said in one sentence, then the months, where the money went and what happened lately.
/// A new account gets a welcome in place of the figures.
struct DashboardScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout

    @State private var model = DashboardModel()
    @State private var span = DashboardBooks.Span.year

    /// The books to show, or nil while another account's are on their way out.
    private var books: DashboardBooks? { app.isSwitchingAccount ? nil : model.books }

    var body: some View {
        Screen("Dashboard", trailing: Self.today(), width: .wide, hidesHeadline: true, placement: .side) {
            if let books {
                if books.isFirstRun { hello } else { story(books) }
            } else {
                opening
            }
        } content: {
            if let books {
                if books.isFirstRun { firstSteps } else { loaded(books) }
            } else if let message = model.errorMessage {
                ErrorState(message) { Task { await model.load(from: app) } }
            } else {
                LoadingState("Adding up your year…")
            }
        }
        // Unstructured, so a redraw during the pull cannot cancel the load half way.
        .refreshable { await Task { await model.load(from: app) }.value }
        .task(id: app.booksVersion) { await model.load(from: app) }
    }

    /// "Thu, Dec 24", the quiet word beside the business name.
    private static func today() -> String { Date().formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) }

    // MARK: The hero

    /// The sentence the screen opens with: what was made, the chosen stretch of time, and what came in and went out.
    private func story(_ books: DashboardBooks) -> some View {
        let totals = books.totals(for: span)
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: -2) {
                Text(DashboardBooks.lead(profit: totals.profit)).type(Typography.display).foregroundStyle(Theme.heroInk)
                if totals.profit != 0 {
                    Figure(Money.text(totals.profit, in: app.activeAccount, sign: .none), flow: MoneyFlow(signOf: totals.profit))
                        .padding(.vertical, 2)
                }
                Text(span.words).type(Typography.display).foregroundStyle(Theme.heroInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(books.headline(for: span, in: app.activeAccount))
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("dashboard-headline")
            WordTabs(selection: $span, segments: DashboardBooks.Span.allCases.map { Segment($0, $0.title) }, style: .loop)
                .padding(.top, 16)
            TotalsStrip([.init("came in", totals.income, sign: .none, flow: .incoming),
                         .init("went out", totals.expense, sign: .none, flow: .outgoing)])
                .padding(.top, 14)
            HandNote(books.insight(in: app.activeAccount), turn: -1.5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 16)
                .accessibilityIdentifier("dashboard-insight")
        }
        .padding(.top, 8)
        .motion(Motion.quick, value: span)
    }

    /// The hero before the books have arrived: the greeting alone, so the page does not jump when they do.
    private var opening: some View {
        Text(DashboardBooks.greeting(name: app.user?.firstName ?? "", at: Date()))
            .type(Typography.display)
            .foregroundStyle(Theme.heroInk)
            .padding(.top, 8)
    }

    /// The hero of a new account.
    private var hello: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Hello.").type(Typography.display).foregroundStyle(Theme.onSun).marked(outset: 8)
                .accessibilityIdentifier("dashboard-headline")
            Text("Welcome to your new Skyclerk account!")
                .type(Typography.headline)
                .foregroundStyle(Theme.heroInk)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("dashboard-welcome")
            HandNote("your books are ready when you are", turn: -1.5)
        }
        .padding(.top, 8)
    }

    // MARK: A year with entries

    /// The sections under the hero. Beside a hero column they stay in one column; under it they pair up when there is room.
    @ViewBuilder private func loaded(_ books: DashboardBooks) -> some View {
        MonthStory(months: books.trend) { app.router.push(.reports) }
        spending(books)
        recent(books)
        reports
    }

    /// This year's largest expense categories.
    private func spending(_ books: DashboardBooks) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("Where it went")
                Spacer()
                Text(String(books.year)).type(Typography.label).foregroundStyle(Theme.ink2)
            }
            if books.topExpenses.isEmpty {
                Text("No expenses in \(String(books.year)) yet.").type(Typography.body).foregroundStyle(Theme.ink2)
            } else {
                CategoryBars(books.topExpenses.map { CategoryBars.Item($0.name, $0.amount) })
                Button { app.router.push(.reports) } label: { Label("All categories", systemImage: "arrow.right") }
                    .buttonStyle(.link)
                    .accessibilityIdentifier("all-categories")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("dashboard-spending")
    }

    /// The latest lines of the log, with the way to all of them.
    private func recent(_ books: DashboardBooks) -> some View {
        RowGroup("Recent activity") {
            if books.activities.isEmpty {
                ListRow("Nothing has happened yet", subtitle: "New entries and receipts show up here.")
            }
            ForEach(books.activities) { ActivityRow(activity: $0, showsDay: true) }
            NavRow("All activity") { app.router.push(.activity) }
        }
    }

    /// The ways to the reports, for whoever scrolls past the chart looking for more.
    private var reports: some View {
        RowGroup("Reports") {
            NavRow("Reports", subtitle: "By category, label and contact", icon: "chart.bar.fill") { app.router.push(.reports) }
            NavRow("Income Statement", subtitle: "Income, expenses and profit", icon: "list.bullet.rectangle.fill") {
                app.router.push(.incomeStatement)
            }
        }
    }

    // MARK: A new account

    /// What a new account sees in place of the charts: the three ways to start.
    private var firstSteps: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionLabel("Start here")
            Text("Let’s get started by adding some income or an expense.").type(Typography.body).foregroundStyle(Theme.ink2)
            Button { app.addEntry(.income) } label: { Label("Add income", systemImage: "plus") }
                .buttonStyle(.pill(.plain, size: .big))
                .accessibilityIdentifier("welcome-add-income")
            Button { app.addEntry(.expense) } label: { Label("Add expense", systemImage: "minus") }
                .buttonStyle(.pill(.plain, size: .big))
                .accessibilityIdentifier("welcome-add-expense")
            Text("Or snap a receipt, and Snap!Clerk fills in the entry for you.")
                .type(Typography.body)
                .foregroundStyle(Theme.ink2)
                .padding(.top, 6)
            Button { app.snapReceipt() } label: { Label("Snap a receipt", systemImage: "camera.fill") }
                .buttonStyle(.pill(.main, size: .big))
                .accessibilityIdentifier("welcome-snap-receipt")
        }
    }
}
