//
// DashboardScreen.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The first place: the year on the sign, the months on the till, where the money went and what happened lately.
/// A new account gets a welcome in place of the charts.
struct DashboardScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    @State private var model = DashboardModel()

    var body: some View {
        Screen(app.activeAccount?.name ?? "Dashboard", trailing: Self.today(), width: .wide, smallTitle: true) {
            if let books = model.books, !app.isSwitchingAccount {
                if books.isFirstRun { welcome } else { loaded(books) }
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

    /// How wide the sign hangs. It grows a little where a column gives it room.
    private var signWidth: CGFloat { layout == .compact ? 304 : layout == .medium ? 320 : 340 }

    // MARK: A year with entries

    /// One column on a phone. On wider windows a grid: the sign beside the till, then the lists side by side.
    @ViewBuilder private func loaded(_ books: DashboardBooks) -> some View {
        if layout == .compact {
            sign(books)
            greeting(books.insight(in: app.activeAccount))
            till(books)
            spending(books)
            recent(books)
            reports
        } else {
            Columns {
                VStack(spacing: 14) {
                    sign(books)
                    greeting(books.insight(in: app.activeAccount))
                    spending(books)
                    reports
                }
                VStack(spacing: 14) {
                    till(books)
                    recent(books)
                }
            }
        }
    }

    /// The hanging sign with the year's profit, red for a loss.
    private func sign(_ books: DashboardBooks) -> some View {
        HangingSign(top: books.signTop, big: books.signBig(in: app.activeAccount), bottom: books.signBottom(in: app.activeAccount),
                    tone: books.isLoss ? .loss : .normal, width: signWidth)
            .padding(.top, -10)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("dashboard-sign")
    }

    /// A greeting and one sentence worth reading under the sign.
    private func greeting(_ line: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(DashboardBooks.greeting(name: app.user?.firstName ?? "", at: Date()))
                .type(Typography.headline)
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Text(line).type(Typography.body).foregroundStyle(Theme.ink2).accessibilityIdentifier("dashboard-insight")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textInset()
        .padding(.top, 8)
        .padding(.bottom, 2)
    }

    /// The dark card with the two charts.
    private func till(_ books: DashboardBooks) -> some View {
        MonthTill(months: books.trend) { app.router.push(.reports) }
    }

    /// This year's largest expense categories.
    private func spending(_ books: DashboardBooks) -> some View {
        PaperCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    SectionLabel("Where it went")
                    Spacer()
                    Text(String(books.year)).type(Typography.meta).fontWeight(.semibold).foregroundStyle(Theme.mute)
                }
                if books.topExpenses.isEmpty {
                    Text("No expenses in \(String(books.year)) yet.").type(Typography.small).foregroundStyle(Theme.mute)
                        .padding(.vertical, 6)
                } else {
                    CategoryBars(books.topExpenses.map { CategoryBars.Item($0.name, $0.amount) })
                    Button { app.router.push(.reports) } label: { Label("All categories", systemImage: "arrow.right") }
                        .buttonStyle(.link)
                        .padding(.bottom, -10)
                        .accessibilityIdentifier("all-categories")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("dashboard-spending")
    }

    /// The latest lines of the log, with the way to all of them.
    private func recent(_ books: DashboardBooks) -> some View {
        GroupCard("Recent activity") {
            if books.activities.isEmpty {
                ListRow("Nothing has happened yet", subtitle: "New entries and receipts show up here.")
            }
            ForEach(books.activities) { ActivityRow(activity: $0, showsDay: true) }
            NavRow("All activity") { app.router.push(.activity) }
        }
    }

    /// The ways to the reports, for whoever scrolls past the charts looking for more.
    private var reports: some View {
        GroupCard("Reports") {
            NavRow("Reports", subtitle: "By category, label and contact", icon: "chart.bar") { app.router.push(.reports) }
            NavRow("Income Statement", subtitle: "Income, expenses and profit", icon: "list.bullet.rectangle") {
                app.router.push(.incomeStatement)
            }
        }
    }

    // MARK: A new account

    /// What a new account sees in place of the charts: a hello on the sign and the three ways to start.
    @ViewBuilder private var welcome: some View {
        Columns {
            VStack(spacing: 14) {
                HangingSign(top: "Your new books", big: "Hello", bottom: "Ready when you are", width: signWidth)
                    .padding(.top, -10)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("dashboard-sign")
                VStack(alignment: .leading, spacing: 6) {
                    Text("Welcome to your new Skyclerk account!")
                        .type(Typography.headline)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("dashboard-welcome")
                    Text("Let’s get started by adding some income or an expense.").type(Typography.body).foregroundStyle(Theme.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .textInset()
                .padding(.top, 8)
            }
            PaperCard {
                VStack(alignment: .leading, spacing: 12) {
                    SectionLabel("Start here")
                    Button { app.addEntry(.income) } label: { Label("Add income", systemImage: "plus") }
                        .buttonStyle(.key(.plain, size: .big))
                        .accessibilityIdentifier("welcome-add-income")
                    Button { app.addEntry(.expense) } label: { Label("Add expense", systemImage: "minus") }
                        .buttonStyle(.key(.plain, size: .big))
                        .accessibilityIdentifier("welcome-add-expense")
                    Text("Or snap a receipt, and Snap!Clerk fills in the entry for you.")
                        .type(Typography.small)
                        .foregroundStyle(Theme.mute)
                        .padding(.top, 4)
                    Button { app.snapReceipt() } label: { Label("Snap a receipt", systemImage: "camera") }
                        .buttonStyle(.key(.sun, size: .big))
                        .accessibilityIdentifier("welcome-snap-receipt")
                }
            }
        }
    }
}
