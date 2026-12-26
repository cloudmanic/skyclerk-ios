//
// MonthStory.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The last twelve months as bars, with one month circled in pen and read out below. A tap circles another month.
struct MonthStory: View {
    /// Oldest first, ending with the current month.
    var months: [PeriodTotals]
    var openReports: () -> Void

    /// The period of the month the reader tapped. Nil keeps the pen on the best month.
    @State private var selection: String?
    @Environment(\.moneyAccount) private var account

    /// How many months the chart shows.
    static let length = 12

    private var shown: [PeriodTotals] { Array(months.suffix(Self.length)) }

    var body: some View {
        let shown = shown
        let best = Self.best(of: shown)
        let circled = shown.firstIndex { $0.period == selection } ?? best ?? max(0, shown.count - 1)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                SectionLabel("Month by month")
                Spacer(minLength: 8)
                Button { openReports() } label: { Label("Reports", systemImage: "arrow.right") }
                    .buttonStyle(.link)
                    .accessibilityIdentifier("open-reports")
            }
            MonthBars(shown.map { MonthBars.Month($0.monthLetter, NSDecimalNumber(decimal: $0.profit).doubleValue, id: $0.period) },
                      note: circled == best ? "best month" : nil, selected: circled) { index in
                selection = shown[index].period
                Haptics.select()
            }
            if shown.indices.contains(circled) { readout(shown[circled]) }
        }
    }

    /// The circled month in words: its name, then what came in, what went out and what was left.
    private func readout(_ month: PeriodTotals) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(month.monthAndYear).type(Typography.name).foregroundStyle(Theme.ink).accessibilityIdentifier("month-name")
            TotalsStrip([
                .init("came in", month.income, sign: .none, flow: .incoming),
                .init("went out", -month.expense, sign: .none, flow: .outgoing),
                .init(month.profit < 0 ? "lost" : "made", month.profit, sign: .negative, isHighlighted: true),
            ])
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Self.sentence(month, in: account))
            .accessibilityIdentifier("month-readout")
        }
        .padding(.top, 2)
    }

    /// The position of the month with the highest gain, if any month gained.
    static func best(of months: [PeriodTotals]) -> Int? {
        guard let top = months.map(\.profit).max(), top > 0 else { return nil }
        return months.firstIndex { $0.profit == top }
    }

    /// The readout as VoiceOver says it: "In $2,400.00, out $1,910.70, profit $489.30".
    static func sentence(_ month: PeriodTotals, in account: Account?) -> String {
        let result = month.profit < 0 ? "loss" : "profit"
        return "In \(Money.text(month.income, in: account, sign: .none)), out \(Money.text(month.expense, in: account, sign: .none)), "
            + "\(result) \(Money.text(month.profit, in: account, sign: .none))"
    }
}
