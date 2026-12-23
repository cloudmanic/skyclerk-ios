//
// LedgerRows.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The ledger entries with "Load More..." at the end, or the first-run text. The Ledger and Search tabs share it.
struct LedgerRows: View {
    @Environment(AppModel.self) private var app
    /// The first-run panel fills the Ledger tab but only hugs its text on Search.
    var firstRunHeight: CGFloat = 140

    var body: some View {
        if app.ledger.entries.isEmpty {
            FirstRunText(isVisible: !app.home.isSwitchingAccount)
                .frame(height: firstRunHeight, alignment: .top)
                .listRow(isAlternate: false)
        } else {
            ForEach(Array(app.ledger.entries.enumerated()), id: \.element.id) { index, entry in
                Button { app.router.push(.ledgerDetail(id: entry.id)) } label: {
                    LedgerRow(entry: entry).listRow(isAlternate: index % 2 == 1)
                }
                .buttonStyle(QuietButtonStyle())
                .accessibilityIdentifier("ledger-\(entry.id)")
            }
            if app.ledger.canLoadMore {
                LoadMoreRow(isAlternate: app.ledger.entries.count % 2 == 1) { Task { await app.ledger.loadMore() } }
            }
        }
    }
}

/// One entry: date, vendor over category, and the amount.
private struct LedgerRow: View {
    var entry: LedgerEntry

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            RowDate(date: entry.date).frame(width: 67, alignment: .leading)
            RowNames(name: entry.contact.displayName, category: entry.category.name)
                .padding(.trailing, 24)
                .frame(maxWidth: .infinity, alignment: .leading)
            AmountBox(amount: entry.amount)
        }
        .padding(12)
    }
}

/// "Dec 21" over "2026".
struct RowDate: View {
    var date: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(DateText.monthDay(date)).ionicFont(11.25, .medium).frame(height: 13).padding(.top, 4 + 2 / 3)
            Text(DateText.year(date)).ionicFont(15, .medium).frame(height: 18).padding(.top, 1)
        }
        .foregroundStyle(.black)
        .lineLimit(1)
        .fixedSize()
        // Lower than its lines, so that it never makes a row taller than 60 points.
        .frame(height: 36, alignment: .top)
    }
}

/// The vendor over the blue category. Long names wrap and make the row taller.
struct RowNames: View {
    var name: String
    var category: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(name)
                .ionicFont(14)
                .foregroundStyle(Palette.secondaryText)
                .frame(minHeight: 17)
                .offset(y: 2 / 3)
            Text(category)
                .ionicFont(12)
                .foregroundStyle(Palette.categoryLink)
                .frame(minHeight: 15)
                .offset(y: 1 / 3)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The pressed-in amount with a green or red half dot at its edge.
private struct AmountBox: View {
    var amount: Decimal

    var body: some View {
        let isExpense = amount < 0
        Text(Money.cents(amount))
            .ionicFont(16, .semibold)
            .foregroundStyle(isExpense ? Palette.expenseRed : Palette.secondaryText)
            .lightTextShadow()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.leading, 5)
            .padding(.trailing, 15)
            .padding(.top, 2 / 3)
            .frame(width: 100, height: 32, alignment: .trailing)
            .background(Palette.field)
            .overlay(alignment: .trailing) {
                Circle().fill(isExpense ? Palette.expenseRed : Palette.incomeDot).frame(width: 16, height: 16).offset(x: 8)
            }
            .clipShape(.rect(cornerRadius: 4, style: .circular))
            .insetShadow(radius: 4, blur: 3, y: 2)
    }
}

/// The text shown instead of rows. Hidden while an account switch loads, when it would be wrong.
private struct FirstRunText: View {
    var isVisible: Bool

    var body: some View {
        Text("Let's get started by adding\nyour first ledger entry")
            .ionicFont(18, .medium)
            .lineSpacing(0.4)
            .foregroundStyle(Palette.firstRun)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 60)
            .opacity(isVisible ? 1 : 0)
            .accessibilityHidden(!isVisible)
            .accessibilityIdentifier("first-run")
    }
}

/// "Load More..." as the last row of a list.
struct LoadMoreRow: View {
    var isAlternate: Bool
    var action: () -> Void

    var body: some View {
        LoadMoreButton(action: action)
            .padding(EdgeInsets(top: 16 + 1 / 3, leading: 14, bottom: 16, trailing: 14))
            .listRow(isAlternate: isAlternate)
            .accessibilityIdentifier("load-more")
    }
}

/// Buttons that look the same while pressed, because the hybrid's rows give no feedback.
struct QuietButtonStyle: ButtonStyle {
    /// Shows the label as it is.
    func makeBody(configuration: Configuration) -> some View { configuration.label.contentShape(Rectangle()) }
}

extension View {
    /// The background and bottom line every list row has.
    func listRow(isAlternate: Bool) -> some View {
        VStack(spacing: 0) {
            frame(maxWidth: .infinity)
            Palette.rowBorder.frame(height: 1)
        }
        .background(isAlternate ? Palette.alternateRow : Palette.row)
    }
}
