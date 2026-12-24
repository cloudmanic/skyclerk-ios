//
// ReportChart.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The dark card of a report: the total in big figures above one bar per row, green for money in and red for
/// money out. Tapping a bar reads its name and amount out; tapping it again returns to the total.
struct ReportChart: View {
    var table: ReportTable

    /// How many bars the chart draws. With more rows it keeps the largest.
    static let barLimit = 16

    /// The chosen bar's name, or nil for the total.
    @State private var selection: String?
    @State private var hasGrown = false
    @Environment(\.moneyAccount) private var account

    private let height: CGFloat = 128

    var body: some View {
        let bars = table.bars(limit: Self.barLimit)
        // A report without a total reads its largest row out until a bar is chosen.
        let chosen = bars.first { $0.name == selection } ?? (table.total == nil ? bars.first : nil)
        TillCard {
            VStack(alignment: .leading, spacing: 6) {
                SectionLabel(chosen?.name ?? table.kind.totalTitle ?? "").lineLimit(1).accessibilityIdentifier("report-chart-name")
                MoneyText(chosen?.amount ?? table.total ?? 0, sign: .negative, tone: .inherit, style: Typography.moneyBig)
                    .foregroundStyle((chosen?.amount ?? table.total ?? 0) < 0 ? Theme.red : chosen == nil ? Theme.sun : Theme.green)
                    .minimumScaleFactor(0.5)
                    .contentTransition(.numericText())
                    .accessibilityIdentifier("report-chart-amount")
                chart(bars, chosen: chosen?.name)
                    .padding(.top, 8)
                Text(Self.foot(shown: bars.count, of: table.rows.count))
                    .type(Typography.meta)
                    .foregroundStyle(Theme.sky)
                    .padding(.top, 2)
            }
        }
        .motion(Motion.quick, value: selection)
        .onChange(of: table) { selection = nil }
        .onAppear { Motion.animate(Motion.grow) { hasGrown = true } }
    }

    /// The line under the chart, which says how to read it and when it leaves rows out.
    static func foot(shown: Int, of count: Int) -> String {
        shown < count ? "The \(shown) largest of \(count). Tap a bar to read it." : "Tap a bar to read it."
    }

    /// The bars on their line. Gains stand on it and losses hang from it.
    private func chart(_ bars: [ReportTable.Bar], chosen: String?) -> some View {
        let up = max(0, bars.map(\.reach).max() ?? 0)
        let down = max(0, -(bars.map(\.reach).min() ?? 0))
        let scale = height / CGFloat(max(up + down, 0.001))
        let line = CGFloat(up) * scale
        return HStack(alignment: .top, spacing: 0) {
            ForEach(bars) { bar in
                let length = max(3, CGFloat(abs(bar.reach)) * scale * (hasGrown ? 1 : 0.02))
                Button {
                    selection = selection == bar.name ? nil : bar.name
                    Haptics.select()
                } label: {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(bar.isLoss ? Theme.red : Theme.green)
                        .frame(height: length)
                        .frame(maxWidth: 26)
                        .padding(.horizontal, 1.5)
                        .offset(y: bar.reach < 0 ? line + 1 : line - 1 - length)
                        .opacity(chosen == nil || chosen == bar.name ? 1 : 0.4)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(bar.name)
                .accessibilityValue(MoneyText.text(bar.amount, sign: .negative, in: account))
                .accessibilityAddTraits(chosen == bar.name ? .isSelected : [])
                .accessibilityIdentifier("report-bar-\(bar.name)")
            }
        }
        .frame(height: height, alignment: .top)
        .background(alignment: .top) { Theme.barBase.frame(height: 2).offset(y: line - 1) }
    }
}
