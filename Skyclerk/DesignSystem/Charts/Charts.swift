//
// Charts.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One bar per month, up for a gain and down for a loss, with the best month in sun yellow. Made for the till.
struct MonthBars: View {
    /// One month.
    struct Month: Identifiable {
        var label: String
        var value: Double
        var id: String

        /// Creates a month. The label is one or three letters; the id only has to differ per month.
        init(_ label: String, _ value: Double, id: String? = nil) {
            self.label = label
            self.value = value
            self.id = id ?? label
        }
    }

    var months: [Month]
    var height: CGFloat

    @State private var hasGrown = false

    /// Creates the chart. Ids are made unique by position, since month letters repeat.
    init(_ months: [Month], height: CGFloat = 96) {
        self.months = months.enumerated().map { Month($1.label, $1.value, id: "\($0)") }
        self.height = height
    }

    /// The month with the highest gain, if any month gained.
    private var best: Int? {
        guard let top = months.map(\.value).max(), top > 0 else { return nil }
        return months.firstIndex { $0.value == top }
    }

    var body: some View {
        let up = max(0, months.map(\.value).max() ?? 0)
        let down = max(0, -(months.map(\.value).min() ?? 0))
        let total = max(up + down, 1)
        // A year of only gains still keeps a little room under the line, so the letters do not crowd it.
        let above = height * CGFloat(up / total)
        VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                    let length = max(3, height * CGFloat(abs(month.value) / total)) * (hasGrown ? 1 : 0.02)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(month.value < 0 ? Theme.barDown : index == best ? Theme.sun : Theme.barUp)
                        .frame(height: length)
                        .frame(maxWidth: 20)
                        .offset(y: month.value < 0 ? above + 1 : above - 1 - length)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .opacity(month.value == 0 ? 0 : 1)
                }
            }
            .frame(height: height, alignment: .top)
            .background(alignment: .top) { Theme.barBase.frame(height: 2).offset(y: above - 1) }
            HStack(spacing: 0) {
                ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                    Text(month.label)
                        .type(Typography.labelSmall.sized(10.5))
                        .tracking(0)
                        .foregroundStyle(index == best ? Theme.sun : Color(hex: 0xDCDCDB))
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .onAppear { Motion.animate(Motion.grow) { hasGrown = true } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Profit by month")
        .accessibilityValue(months.map { "\($0.label) \(Int($0.value.rounded()))" }.joined(separator: ", "))
    }
}

/// Horizontal bars for a short ranked list, e.g. the top expense categories.
struct CategoryBars: View {
    /// One category.
    struct Item: Identifiable {
        var name: String
        var amount: Decimal
        var id: String { name }

        /// Creates a category.
        init(_ name: String, _ amount: Decimal) {
            self.name = name
            self.amount = amount
        }
    }

    var items: [Item]

    @State private var hasGrown = false
    @ScaledMetric(relativeTo: .footnote) private var nameWidth: CGFloat = 106

    /// Creates the chart. The longest bar belongs to the largest amount.
    init(_ items: [Item]) { self.items = items }

    var body: some View {
        let top = items.map { abs(NSDecimalNumber(decimal: $0.amount).doubleValue) }.max() ?? 0
        VStack(spacing: 0) {
            ForEach(items) { item in
                let share = top > 0 ? CGFloat(abs(NSDecimalNumber(decimal: item.amount).doubleValue) / top) : 0
                HStack(spacing: 10) {
                    Text(item.name)
                        .type(Typography.small.sized(13.5))
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .frame(width: nameWidth, alignment: .leading)
                    GeometryReader { bar in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Theme.slate)
                            .frame(width: max(6, bar.size.width * share * (hasGrown ? 1 : 0.02)))
                    }
                    .frame(height: 12)
                    MoneyText(item.amount, sign: .none, tone: .inherit, style: Typography.moneySmall).foregroundStyle(Theme.ink)
                }
                .frame(minHeight: 28)
                .accessibilityElement(children: .combine)
            }
        }
        .onAppear { Motion.animate(Motion.grow) { hasGrown = true } }
    }
}

/// A simple line through a series of values, with a dot on the last one. For a trend at a glance.
struct TrendLine: View {
    var values: [Double]
    var color: Color
    var height: CGFloat

    @State private var drawn: CGFloat = 0

    /// Creates the line. It needs at least two values to draw anything.
    init(_ values: [Double], color: Color = Theme.sun, height: CGFloat = 64) {
        self.values = values
        self.color = color
        self.height = height
    }

    var body: some View {
        GeometryReader { area in
            let points = Self.points(values, in: area.size)
            ZStack {
                if let zero = Self.zeroLine(values, in: area.size) {
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: zero))
                        path.addLine(to: CGPoint(x: area.size.width, y: zero))
                    }
                    .stroke(Theme.barBase, style: StrokeStyle(lineWidth: 1.5, dash: [3, 4]))
                }
                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: first)
                    points.dropFirst().forEach { path.addLine(to: $0) }
                }
                .trim(from: 0, to: drawn)
                .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                if let last = points.last {
                    Circle().fill(color).overlay { Circle().strokeBorder(Theme.keyLine, lineWidth: 2) }
                        .frame(width: 12, height: 12)
                        .position(last)
                        .opacity(drawn == 1 ? 1 : 0)
                }
            }
        }
        .frame(height: height)
        .onAppear { Motion.animate(.easeOut(duration: 0.6)) { drawn = 1 } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Trend")
        .accessibilityValue(values.map { String(Int($0.rounded())) }.joined(separator: ", "))
    }

    /// The values spread over the area, highest at the top, with room for the line's own thickness.
    static func points(_ values: [Double], in size: CGSize) -> [CGPoint] {
        guard values.count > 1, let low = values.min(), let high = values.max() else { return [] }
        let range = max(high - low, 1)
        let inset: CGFloat = 7
        return values.enumerated().map { index, value in
            CGPoint(x: inset + (size.width - inset * 2) * CGFloat(index) / CGFloat(values.count - 1),
                    y: inset + (size.height - inset * 2) * CGFloat(1 - (value - low) / range))
        }
    }

    /// Where zero sits, when the values cross it.
    static func zeroLine(_ values: [Double], in size: CGSize) -> CGFloat? {
        guard let low = values.min(), let high = values.max(), low < 0, high > 0 else { return nil }
        return 7 + (size.height - 14) * CGFloat(high / (high - low))
    }
}
