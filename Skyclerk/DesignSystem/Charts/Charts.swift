//
// Charts.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// One bar per month, up for a gain and down for a loss. The best month is circled in pen, with a note beside it.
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
    /// What the pen says about the circled month, e.g. "best month yet\n+$1,157.37". Nil leaves the loop without words.
    var note: String?
    /// The month the pen circles. Nil circles the best one.
    var selected: Int?
    /// Called with a month's position when it is tapped. Nil leaves the chart a picture.
    var onSelect: ((Int) -> Void)?

    @State private var hasGrown = false
    @Environment(\.surface) private var surface

    /// Creates the chart. Months without an id get their position, since month letters repeat.
    init(_ months: [Month], height: CGFloat = 110, note: String? = nil, selected: Int? = nil, onSelect: ((Int) -> Void)? = nil) {
        self.months = months.enumerated().map { Month($1.label, $1.value, id: $1.id == $1.label ? "\($0)" : $1.id) }
        self.height = height
        self.note = note
        self.selected = selected
        self.onSelect = onSelect
    }

    /// The month with the highest gain, if any month gained.
    private var best: Int? {
        guard let top = months.map(\.value).max(), top > 0 else { return nil }
        return months.firstIndex { $0.value == top }
    }

    /// The month the loop goes around.
    private var circled: Int? { selected ?? best }

    /// Room above the bars for the loop and the note.
    private var headroom: CGFloat { circled == nil ? 6 : 30 }

    var body: some View {
        let up = max(0, months.map(\.value).max() ?? 0)
        let down = max(0, -(months.map(\.value).min() ?? 0))
        let total = max(up + down, 1)
        let above = height * CGFloat(up / total)
        GeometryReader { area in
            let column = area.size.width / CGFloat(max(months.count, 1))
            let bar = min(18, column * 0.62)
            let baseline = headroom + above
            ZStack(alignment: .topLeading) {
                ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                    let length = max(2, height * CGFloat(abs(month.value) / total)) * (hasGrown ? 1 : 0.02)
                    Rectangle()
                        .fill(month.value < 0 ? Theme.barDown : index == best ? Theme.barBest : Theme.barUp)
                        .frame(width: bar, height: length)
                        .opacity(month.value == 0 ? 0 : 1)
                        .offset(x: CGFloat(index) * column + (column - bar) / 2, y: month.value < 0 ? baseline : baseline - length)
                    Text(month.label)
                        .type(Typography.weekday.weighted(index == circled ? 800 : 600))
                        .tracking(0)
                        .foregroundStyle(index == circled ? surface.ink : surface.ink2)
                        .frame(width: column)
                        .offset(x: CGFloat(index) * column, y: headroom + height + 10)
                }
                surface.ink.frame(width: area.size.width, height: 1.5).offset(y: baseline - 0.75)
                if let circled { mark(circled, column: column, bar: bar, width: area.size.width) }
                if let onSelect {
                    HStack(spacing: 0) {
                        ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                            Button { onSelect(index) } label: { Color.clear.contentShape(Rectangle()) }
                                .buttonStyle(.plain)
                                .accessibilityLabel("\(month.label) \(Int(month.value.rounded()))")
                                .accessibilityAddTraits(index == circled ? .isSelected : [])
                                .accessibilityIdentifier("month-\(month.id)")
                        }
                    }
                }
            }
        }
        .frame(height: headroom + height + 30)
        .onAppear { Motion.animate(Motion.grow) { hasGrown = true } }
        .motion(Motion.quick, value: circled)
        .modifier(ChartSummary(isPicture: onSelect == nil, value: months.map { "\($0.label) \(Int($0.value.rounded()))" }.joined(separator: ", ")))
    }

    /// The loop around the circled month, and the note with its arrow on the side that has room for it.
    @ViewBuilder private func mark(_ index: Int, column: CGFloat, bar: CGFloat, width: CGFloat) -> some View {
        let loop = max(bar + 24, 40)
        let centre = CGFloat(index) * column + column / 2
        PenLoop(weight: 1)
            .frame(width: loop, height: headroom + height + 34)
            .offset(x: centre - loop / 2, y: -4)
            .opacity(hasGrown ? 1 : 0)
            .allowsHitTesting(false)
        if let note {
            let isLeft = centre > 190
            let noteWidth: CGFloat = 132
            HStack(alignment: .top, spacing: 2) {
                if !isLeft { arrow(pointsLeft: true) }
                HandNote(note, turn: -4).multilineTextAlignment(isLeft ? .trailing : .leading)
                    .frame(width: noteWidth, alignment: isLeft ? .trailing : .leading)
                if isLeft { arrow(pointsLeft: false) }
            }
            .offset(x: isLeft ? centre - loop / 2 - noteWidth - 34 : centre + loop / 2 + 4, y: -2)
            .opacity(hasGrown ? 1 : 0)
            .allowsHitTesting(false)
            .id(note)
        }
    }

    /// The short pen arrow from the note to the loop.
    private func arrow(pointsLeft: Bool) -> some View {
        PenArrow(from: UnitPoint(x: pointsLeft ? 0.95 : 0.05, y: 0.3), bend: UnitPoint(x: 0.5, y: 0.1),
                 to: UnitPoint(x: pointsLeft ? 0.08 : 0.92, y: 0.75))
            .frame(width: 30, height: 20)
            .padding(.top, 4)
    }
}

/// Reads a chart to VoiceOver as one picture, unless its months are buttons of their own.
private struct ChartSummary: ViewModifier {
    var isPicture: Bool
    var value: String

    /// Folds the chart into one element when it is only a picture.
    func body(content: Content) -> some View {
        if isPicture {
            content.accessibilityElement(children: .ignore).accessibilityLabel("Profit by month").accessibilityValue(value)
        } else {
            content.accessibilityElement(children: .contain)
        }
    }
}

/// A short ranked list, e.g. the top expense categories: each name on a swipe of marker as long as its share.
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
    var color: Color

    @State private var hasGrown = false
    @Environment(\.surface) private var surface

    /// How far each swipe is turned, so no two neighbours lie alike.
    private static let turns: [Double] = [-0.5, 0.4, -0.3, 0.5, -0.4, 0.3]

    /// Creates the list. The longest swipe belongs to the largest amount. Spending is red by default; pass
    /// `Theme.leaf` for income.
    init(_ items: [Item], color: Color = Theme.blush) {
        self.items = items
        self.color = color
    }

    var body: some View {
        let top = items.map { abs(NSDecimalNumber(decimal: $0.amount).doubleValue) }.max() ?? 0
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                let share = top > 0 ? CGFloat(abs(NSDecimalNumber(decimal: item.amount).doubleValue) / top) : 0
                HStack(spacing: 10) {
                    Text(item.name).type(Typography.bodyStrong).foregroundStyle(surface.ink).lineLimit(1).padding(.leading, 9)
                    Spacer(minLength: 8)
                    MoneyText(item.amount, sign: .none, tone: .inherit, style: Typography.bodyStrong).foregroundStyle(surface.ink)
                }
                .frame(minHeight: 32)
                .background(alignment: .leading) {
                    GeometryReader { row in
                        Swipe().fill(color)
                            .frame(width: max(40, row.size.width * 0.6 * share * (hasGrown ? 1 : 0.05)), height: 26)
                            .rotationEffect(.degrees(Self.turns[index % Self.turns.count]))
                            .frame(maxHeight: .infinity)
                    }
                    .accessibilityHidden(true)
                }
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
    init(_ values: [Double], color: Color = Theme.pen, height: CGFloat = 64) {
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
                    .stroke(Theme.rule2.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [3, 4]))
                }
                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: first)
                    points.dropFirst().forEach { path.addLine(to: $0) }
                }
                .trim(from: 0, to: drawn)
                .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                if let last = points.last {
                    Circle().fill(color)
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
