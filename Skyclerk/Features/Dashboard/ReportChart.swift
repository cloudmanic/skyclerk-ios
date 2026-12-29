//
// ReportChart.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// A report as swipes of marker: one per row, as long as its share, with the name written on it. Blue is money in
/// and red is money out. The heading reads out the total, or the swipe that was tapped; a second tap returns to the total.
struct ReportChart: View {
    var table: ReportTable

    /// How many bars the chart draws. With more rows it keeps the largest.
    static let barLimit = 16

    /// The chosen bar's name, or nil for the total.
    @State private var selection: String?
    @State private var hasGrown = false
    @Environment(\.moneyAccount) private var account

    /// How far each swipe is turned, so no two neighbours lie alike.
    private static let turns: [Double] = [-0.4, 0.3, -0.25, 0.4, -0.3, 0.25]

    var body: some View {
        let bars = table.bars(limit: Self.barLimit)
        // A report without a total reads its largest row out until a bar is chosen.
        let chosen = bars.first { $0.name == selection } ?? (table.total == nil ? bars.first : nil)
        let gains = bars.filter { !$0.isLoss }
        let losses = bars.filter(\.isLoss)
        VStack(alignment: .leading, spacing: 12) {
            readout(chosen)
            // The words only help where both colours appear; a report by contact has one kind of money.
            swipes(gains, title: losses.isEmpty ? nil : "came in", chosen: chosen?.name)
            swipes(losses, title: gains.isEmpty ? nil : "went out", chosen: chosen?.name)
            Text(Self.foot(shown: bars.count, of: table.rows.count))
                .type(Typography.meta)
                .foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .motion(Motion.quick, value: selection)
        .onChange(of: table) { selection = nil }
        .onAppear { Motion.animate(Motion.grow) { hasGrown = true } }
    }

    /// The line under the chart, which says how to read it and when it leaves rows out.
    static func foot(shown: Int, of count: Int) -> String {
        shown < count ? "The \(shown) largest of \(count). Tap a bar to read it." : "Tap a bar to read it."
    }

    /// The heading: what is read out, and its amount under the highlighter.
    private func readout(_ chosen: ReportTable.Bar?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 20) {
            SectionLabel(chosen.map { Self.name($0) } ?? table.kind.totalTitle ?? "")
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .accessibilityIdentifier("report-chart-name")
            Spacer(minLength: 0)
            MoneyText(chosen?.amount ?? table.total ?? 0, sign: .negative, style: Typography.moneyBig)
                // The amount stands on the highlighter, whatever the page around it.
                .environment(\.surface, .sun)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
                .accessibilityIdentifier("report-chart-amount")
                .marked()
                .padding(.trailing, 8)
                .layoutPriority(1)
        }
    }

    /// The swipes of one kind of money under a quiet word that names it.
    @ViewBuilder private func swipes(_ bars: [ReportTable.Bar], title: String?, chosen: String?) -> some View {
        if !bars.isEmpty {
            VStack(alignment: .leading, spacing: 2) {
                if let title { Text(title).type(Typography.label).foregroundStyle(Theme.ink2) }
                ForEach(Array(bars.enumerated()), id: \.element.id) { index, bar in
                    swipe(bar, turn: Self.turns[index % Self.turns.count], isChosen: chosen == bar.name)
                }
            }
        }
    }

    /// One swipe with its name. The whole line takes the tap, since a small share leaves a short swipe.
    private func swipe(_ bar: ReportTable.Bar, turn: Double, isChosen: Bool) -> some View {
        Button {
            selection = selection == bar.name ? nil : bar.name
            Haptics.select()
        } label: {
            Text(Self.name(bar))
                .type(Typography.bodyStrong)
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .frame(minHeight: 30)
                .looped(isChosen)
                .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
                .background(alignment: .leading) {
                    GeometryReader { row in
                        Swipe().fill(bar.isLoss ? Theme.blush : Theme.leaf)
                            .frame(width: max(26, row.size.width * CGFloat(abs(bar.reach)) * (hasGrown ? 1 : 0.05)), height: 27)
                            .rotationEffect(.degrees(turn))
                            .frame(maxHeight: .infinity)
                    }
                    .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityLabel(Self.name(bar))
        .accessibilityValue(MoneyText.text(bar.amount, sign: .negative, in: account))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .accessibilityIdentifier("report-bar-\(bar.name)")
    }

    /// The bar's name as shown, since the server leaves it empty for entries without one.
    private static func name(_ bar: ReportTable.Bar) -> String { bar.name.isEmpty ? "No name" : bar.name }
}
