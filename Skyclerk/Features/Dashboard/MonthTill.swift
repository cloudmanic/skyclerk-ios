//
// MonthTill.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Which chart the till shows.
enum TillMode: String, Sendable, CaseIterable, Identifiable {
    /// Income against expenses for the last five months.
    case flow
    /// Profit over the last thirteen months.
    case trend

    var id: String { rawValue }

    /// The word on the switch.
    var title: String { self == .flow ? "In and out" : "Profit trend" }
}

/// The dark card of the Dashboard: one month read out in big figures above a chart of the months around it.
/// Tapping a month in the chart reads that month out; it starts on the latest.
struct MonthTill: View {
    /// Thirteen months, oldest first.
    var months: [PeriodTotals]
    var openReports: () -> Void

    @State private var mode = TillMode.flow
    /// The chosen month's period, or nil for the latest.
    @State private var selection: String?

    /// The months the current chart draws.
    private var shown: [PeriodTotals] { mode == .flow ? Array(months.suffix(DashboardBooks.recentLength)) : months }

    /// The month being read out. A choice the current chart does not show falls back to the latest month.
    private var selected: PeriodTotals { shown.first { $0.period == selection } ?? shown.last ?? PeriodTotals(period: "") }

    var body: some View {
        TillCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    SectionLabel(selected.monthAndYear).accessibilityIdentifier("till-month")
                    Spacer()
                    Button(action: openReports) { Label("Reports", systemImage: "arrow.right") }
                        .buttonStyle(.link)
                        .frame(height: 22)
                        .accessibilityIdentifier("till-reports")
                }
                readout
                Group {
                    if mode == .flow {
                        FlowBars(months: shown, selected: selected.period) { select($0) }
                    } else {
                        ProfitTrend(months: shown, selected: selected.period) { select($0) }
                    }
                }
                .padding(.top, 6)
                TillSwitch(mode: $mode).padding(.top, 4)
            }
        }
    }

    /// The chosen month in figures: profit big, then income and expenses in a line that sits right above the bars
    /// it explains. Amounts too long for one line go under each other.
    private var readout: some View {
        VStack(alignment: .leading, spacing: 4) {
            result
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { flows }
                VStack(alignment: .leading, spacing: 2) { flows }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("till-readout")
    }

    /// The month's profit, sun yellow, or its loss in red.
    private var result: some View {
        HStack(alignment: .lastTextBaseline, spacing: 8) {
            MoneyText(selected.profit, sign: .negative, tone: .inherit, style: Typography.moneyBig)
                .foregroundStyle(selected.profit < 0 ? Theme.barDown : Theme.sun)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
            Text(selected.profit < 0 ? "loss" : "profit").type(Typography.smallStrong.sized(14)).fixedSize()
        }
        .motion(Motion.quick, value: selected.period)
    }

    /// Income and expenses of the month. Their labels carry the bars' colours, so they double as the chart's key.
    @ViewBuilder private var flows: some View {
        flow("In", selected.income, Theme.barUp)
        flow("Out", -selected.expense, Theme.barDown)
    }

    /// One of the two small figures.
    private func flow(_ label: String, _ amount: Decimal, _ color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label).type(Typography.labelSmall).foregroundStyle(color)
            MoneyText(amount, sign: .none, tone: .inherit, style: Typography.moneySmall.sized(12.5))
        }
        .fixedSize()
    }

    /// Reads a month out.
    private func select(_ month: PeriodTotals) {
        guard month.period != selected.period else { return }
        selection = month.period
        Haptics.select()
    }
}

/// The switch at the foot of the till: two words in a sunken box, the chosen one raised.
struct TillSwitch: View {
    @Binding var mode: TillMode

    var body: some View {
        HStack(spacing: 4) {
            ForEach(TillMode.allCases) { option in
                let isOn = option == mode
                Button {
                    guard !isOn else { return }
                    mode = option
                    Haptics.select()
                } label: {
                    Text(option.title)
                        .type(Typography.keySmall)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(isOn ? Color.white : Theme.sky)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(isOn ? Theme.track : .clear, in: RoundedRectangle(cornerRadius: Metrics.Radius.avatar))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("till-mode-\(option.rawValue)")
            }
        }
        .padding(3)
        .background(Theme.well, in: RoundedRectangle(cornerRadius: Metrics.Radius.small))
        .motion(Motion.quick, value: mode)
    }
}

/// The foot of one month in a chart: its name, on a sun pill when it is the chosen one.
private struct MonthFoot: View {
    var text: String
    var isSelected: Bool

    var body: some View {
        Text(text)
            .type(Typography.labelSmall)
            .tracking(0)
            .lineLimit(1)
            .foregroundStyle(isSelected ? Theme.onSun : Theme.sky)
            .padding(.horizontal, 6)
            .frame(minWidth: 20, minHeight: 20)
            .background(isSelected ? Theme.sun : .clear, in: RoundedRectangle(cornerRadius: Metrics.Radius.chip))
    }
}

/// Income beside expenses for a few months. Each month is a button that reads it out.
struct FlowBars: View {
    var months: [PeriodTotals]
    /// The period of the month being read out.
    var selected: String
    var select: (PeriodTotals) -> Void
    var height: CGFloat = 96

    @State private var hasGrown = false
    @Environment(\.moneyAccount) private var account

    var body: some View {
        let top = Self.top(of: months)
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(months) { month in
                let isSelected = month.period == selected
                Button { select(month) } label: {
                    VStack(spacing: 7) {
                        HStack(alignment: .bottom, spacing: 4) {
                            bar(Self.share(month.income, of: top), Theme.barUp)
                            bar(Self.share(-month.expense, of: top), Theme.barDown)
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: height, alignment: .bottom)
                        MonthFoot(text: month.shortMonthName, isSelected: isSelected)
                    }
                    .padding(.top, 6)
                    .padding(.bottom, 4)
                    .background(isSelected ? Theme.well : .clear, in: RoundedRectangle(cornerRadius: Metrics.Radius.avatar))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(month.monthAndYear)
                .accessibilityValue("Income \(MoneyText.text(month.income, sign: .none, in: account)), expenses \(MoneyText.text(-month.expense, sign: .none, in: account))")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("month-\(month.period)")
            }
        }
        .overlay(alignment: .top) {
            // The line the bars stand on, drawn across all months.
            Theme.barBase.frame(height: 2).offset(y: 6 + height - 1).allowsHitTesting(false)
        }
        .motion(Motion.quick, value: selected)
        .onAppear { Motion.animate(Motion.grow) { hasGrown = true } }
    }

    /// One bar. A month without money on that side leaves a gap instead of a stub.
    private func bar(_ share: CGFloat, _ color: Color) -> some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(color)
            .frame(height: max(3, height * share * (hasGrown ? 1 : 0.02)))
            .frame(maxWidth: 20)
            .opacity(share == 0 ? 0 : 1)
    }

    /// The largest income or expense of the months, which gets the full height.
    static func top(of months: [PeriodTotals]) -> Decimal {
        months.map { max($0.income, -$0.expense) }.max() ?? 0
    }

    /// How much of the chart's height an amount takes, from 0 to 1.
    static func share(_ amount: Decimal, of top: Decimal) -> CGFloat {
        guard top > 0, amount > 0 else { return 0 }
        return CGFloat(min(1, NSDecimalNumber(decimal: amount / top).doubleValue))
    }
}

/// Profit month by month as a line. Each month is a button that reads it out.
struct ProfitTrend: View {
    var months: [PeriodTotals]
    /// The period of the month being read out.
    var selected: String
    var select: (PeriodTotals) -> Void
    var height: CGFloat = 96

    @State private var drawn: CGFloat = 0
    @Environment(\.moneyAccount) private var account

    var body: some View {
        let values = months.map { NSDecimalNumber(decimal: $0.profit).doubleValue }
        let chosen = months.firstIndex { $0.period == selected }
        VStack(spacing: 7) {
            GeometryReader { area in
                let points = Self.points(values, in: area.size)
                ZStack {
                    Theme.barBase.frame(height: 2).position(x: area.size.width / 2, y: Self.zero(values, in: area.size))
                    if let chosen, points.indices.contains(chosen) {
                        Theme.barBase.frame(width: 2).position(x: points[chosen].x, y: area.size.height / 2)
                    }
                    Path { path in
                        guard let first = points.first else { return }
                        path.move(to: first)
                        points.dropFirst().forEach { path.addLine(to: $0) }
                    }
                    .trim(from: 0, to: drawn)
                    .stroke(Theme.sun, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    ForEach(Array(points.enumerated()), id: \.offset) { index, point in
                        let isChosen = index == chosen
                        Circle()
                            .fill(values[index] < 0 ? Theme.barDown : Theme.sun)
                            .overlay { Circle().strokeBorder(Theme.till, lineWidth: 2) }
                            .frame(width: isChosen ? 16 : 9, height: isChosen ? 16 : 9)
                            .position(point)
                            .opacity(drawn == 1 ? 1 : 0)
                    }
                }
            }
            .frame(height: height)
            HStack(spacing: 0) {
                ForEach(months) { month in
                    MonthFoot(text: month.monthLetter, isSelected: month.period == selected).frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.top, 6)
        .padding(.bottom, 4)
        .overlay {
            // A column over each month takes the tap, since a point alone is too small to hit.
            HStack(spacing: 0) {
                ForEach(months) { month in
                    Button { select(month) } label: { Color.clear.contentShape(Rectangle()) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(month.monthAndYear)
                        .accessibilityValue("\(month.profit < 0 ? "Loss" : "Profit") \(MoneyText.text(month.profit, sign: .none, in: account))")
                        .accessibilityAddTraits(month.period == selected ? .isSelected : [])
                        .accessibilityIdentifier("month-\(month.period)")
                }
            }
        }
        .motion(Motion.quick, value: selected)
        .onAppear { Motion.animate(.easeOut(duration: 0.6)) { drawn = 1 } }
    }

    /// Room kept above the highest and below the lowest point, so the dots are not cut off.
    private static let inset: CGFloat = 9

    /// The lowest and highest value drawn. Zero is always among them, so the line shows which months lost money.
    private static func bounds(_ values: [Double]) -> (low: Double, high: Double) {
        let low = min(values.min() ?? 0, 0)
        let high = max(values.max() ?? 0, 0)
        return high - low < 1 ? (low, low + 1) : (low, high)
    }

    /// The height of a value in the chart.
    private static func y(_ value: Double, _ values: [Double], in size: CGSize) -> CGFloat {
        let (low, high) = bounds(values)
        return inset + (size.height - inset * 2) * CGFloat(1 - (value - low) / (high - low))
    }

    /// One point per month, each in the middle of its month's column, highest value at the top.
    static func points(_ values: [Double], in size: CGSize) -> [CGPoint] {
        guard !values.isEmpty else { return [] }
        return values.enumerated().map { index, value in
            CGPoint(x: size.width * (CGFloat(index) + 0.5) / CGFloat(values.count), y: y(value, values, in: size))
        }
    }

    /// Where zero sits.
    static func zero(_ values: [Double], in size: CGSize) -> CGFloat { y(0, values, in: size) }
}
