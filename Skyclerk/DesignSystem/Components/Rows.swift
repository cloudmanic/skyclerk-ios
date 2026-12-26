//
// Rows.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The basic row: something in front, two lines of text, something at the end. Put rows in a `RowGroup`.
struct ListRow<Leading: View, Trailing: View>: View {
    var title: String
    var subtitle: String?
    @ViewBuilder var leading: Leading
    @ViewBuilder var trailing: Trailing

    /// Creates a row with something in front and something at the end.
    init(_ title: String, subtitle: String? = nil, @ViewBuilder leading: () -> Leading, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.leading = leading()
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 11) {
            leading
            VStack(alignment: .leading, spacing: 4) {
                Text(title).type(Typography.name).foregroundStyle(Theme.ink).lineLimit(1)
                if let subtitle {
                    Text(subtitle).type(Typography.meta).foregroundStyle(Theme.ink2).lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.vertical, 9)
        .frame(minHeight: 58)
        .contentShape(Rectangle())
    }
}

extension ListRow where Trailing == EmptyView {
    /// Creates a row with something in front.
    init(_ title: String, subtitle: String? = nil, @ViewBuilder leading: () -> Leading) {
        self.init(title, subtitle: subtitle, leading: leading, trailing: { EmptyView() })
    }
}

extension ListRow where Leading == EmptyView, Trailing == EmptyView {
    /// Creates a row of text only.
    init(_ title: String, subtitle: String? = nil) {
        self.init(title, subtitle: subtitle, leading: { EmptyView() }, trailing: { EmptyView() })
    }
}

/// A row that leads somewhere: an optional icon, a title, an optional value and an arrow.
struct NavRow: View {
    var title: String
    var subtitle: String?
    var icon: String?
    var value: String?
    var action: () -> Void

    /// Creates a row that opens something.
    init(_ title: String, subtitle: String? = nil, icon: String? = nil, value: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.value = value
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if let icon { RowIcon(icon) }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).type(Typography.bodyStrong).foregroundStyle(Theme.ink).lineLimit(1)
                    if let subtitle {
                        Text(subtitle).type(Typography.meta).foregroundStyle(Theme.ink2).lineLimit(2)
                    }
                }
                Spacer(minLength: 8)
                if let value { Text(value).type(Typography.label).foregroundStyle(Theme.ink2).lineLimit(1) }
                Chevron()
            }
            .padding(.vertical, 8)
            .frame(minHeight: subtitle == nil ? 48 : 58)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityIdentifier(title)
    }
}

/// The small arrow at the end of a row that opens something.
struct Chevron: View {
    var body: some View {
        Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.ink2)
            .accessibilityHidden(true)
    }
}

/// A plain icon at the front of a row.
struct RowIcon: View {
    var systemName: String

    /// Creates the icon.
    init(_ systemName: String) { self.systemName = systemName }

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(Theme.ink)
            .frame(width: 26, height: 26)
            .accessibilityHidden(true)
    }
}

/// Tints a row while it is pressed.
struct RowButtonStyle: ButtonStyle {
    /// Draws the row with a pressed tint that runs a little past its text on both sides.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background { (configuration.isPressed ? Theme.rule : .clear).padding(.horizontal, -8) }
    }
}

/// A quiet italic label and its value, as on a detail screen. Put these in a `RuledStack`.
struct InfoRow<Value: View>: View {
    var label: String
    @ViewBuilder var value: Value

    /// Creates a row with any view as its value, such as chips.
    init(_ label: String, @ViewBuilder value: () -> Value) {
        self.label = label
        self.value = value()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label).type(Typography.label).foregroundStyle(Theme.ink2)
                .frame(minWidth: Metrics.labelWidth - 12, alignment: .leading)
            value
            Spacer(minLength: 0)
        }
        .padding(.vertical, 8)
        .frame(minHeight: 48)
        .accessibilityElement(children: .combine)
    }
}

extension InfoRow where Value == InfoValue {
    /// Creates a row with a text value. Nil or empty shows the placeholder in a quieter voice.
    init(_ label: String, _ text: String?, placeholder: String = "None") {
        self.init(label) { InfoValue(text: text, placeholder: placeholder) }
    }
}

/// The text value of an `InfoRow`.
struct InfoValue: View {
    var text: String?
    var placeholder: String

    var body: some View {
        let hasText = text?.isEmpty == false
        Text(hasText ? text ?? "" : placeholder)
            .type(hasText ? Typography.field : Typography.label)
            .foregroundStyle(hasText ? Theme.ink : Theme.ink2)
            .multilineTextAlignment(.leading)
    }
}

/// One ledger entry in a list: the day, the avatar, who, the amount, then category, labels and the attachment count.
struct LedgerRow: View {
    var name: String
    var avatarURL: URL?
    var amount: Decimal
    /// The entry's day. Leave it out where the rows are not a calendar, and the day column goes away.
    var date: Date?
    var meta: String
    var labels: [String]
    var attachments: Int
    /// Marks the name with the highlighter, for the row whose entry is open beside the list.
    var isOpen: Bool

    /// Creates a ledger row. `meta` is the quiet second line, usually the category.
    init(name: String, avatarURL: URL? = nil, amount: Decimal, date: Date? = nil, meta: String, labels: [String] = [],
         attachments: Int = 0, isOpen: Bool = false) {
        self.name = name
        self.avatarURL = avatarURL
        self.amount = amount
        self.date = date
        self.meta = meta
        self.labels = labels
        self.attachments = attachments
        self.isOpen = isOpen
    }

    var body: some View {
        HStack(spacing: 10) {
            if let date { DayMark(date: date) }
            Avatar(name: name, url: avatarURL)
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(name).type(Typography.name).foregroundStyle(isOpen ? Theme.onSun : Theme.ink).lineLimit(1)
                        .marked(isOn: isOpen, outset: 5)
                    Spacer(minLength: 0)
                    MoneyText(amount).layoutPriority(1)
                }
                HStack(spacing: 9) {
                    Text(meta).type(Typography.meta).foregroundStyle(Theme.ink2).lineLimit(1).layoutPriority(1)
                    FittingRow(spacing: 8) {
                        ForEach(labels, id: \.self) { LabelChip($0) }
                    }
                    if attachments > 0 {
                        HStack(spacing: 2) {
                            Image(systemName: "paperclip").font(.system(size: 12, weight: .semibold))
                            Text("\(attachments)").type(Typography.chip)
                        }
                        .foregroundStyle(Theme.ink2)
                        // The count is short and must not lose its digit to a long category.
                        .fixedSize()
                        .accessibilityLabel("\(attachments) attached")
                    }
                }
                .frame(minHeight: 18)
            }
        }
        .padding(.vertical, 9)
        .frame(minHeight: 66)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// The day at the front of a ledger row: a big number over the weekday. Today is circled in pen.
struct DayMark: View {
    var date: Date

    var body: some View {
        let isToday = Calendar.current.isDateInToday(date)
        VStack(spacing: 3) {
            Text(date.formatted(.dateTime.day()))
                .type(Typography.day)
                .foregroundStyle(Theme.ink)
                .looped(isToday, outset: 4)
            if isToday {
                HandNote("today", style: Typography.handSmall, turn: -5).padding(.top, -3)
            } else {
                Text(date.formatted(.dateTime.weekday(.abbreviated))).type(Typography.weekday).foregroundStyle(Theme.ink2)
            }
        }
        .lineLimit(1)
        .frame(width: 42)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
    }
}

/// Lays children out in one line and leaves out those that do not fit, so chips never wrap or squeeze.
struct FittingRow: Layout {
    var spacing: CGFloat = 5

    /// Takes all the width offered and the height of the tallest child.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let natural = sizes.map(\.width).reduce(0, +) + spacing * CGFloat(max(0, sizes.count - 1))
        return CGSize(width: proposal.width ?? natural, height: sizes.map(\.height).max() ?? 0)
    }

    /// Places children from the left while they fit and parks the rest out of sight.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var isFull = false
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if !isFull, x + size.width <= bounds.maxX + 0.5 {
                subview.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: .unspecified)
                x += size.width + spacing
            } else {
                isFull = true
                subview.place(at: CGPoint(x: -10_000, y: -10_000), proposal: .zero)
            }
        }
    }
}

/// The square at the front of a Snap!Clerk row that has no contact yet.
struct ReceiptThumb: View {
    /// How the receipt is doing.
    enum Mode: Sendable {
        case plain
        /// Being read: an empty dashed square.
        case reading
        /// Could not be read: the square is dark.
        case unreadable
    }

    var mode: Mode

    /// Creates the square.
    init(_ mode: Mode = .plain) { self.mode = mode }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.Radius.avatar)
        Group {
            switch mode {
            case .plain:
                shape.fill(Theme.sheet).overlay { shape.strokeBorder(Theme.rule2.opacity(0.5), lineWidth: 1) }
                    .overlay { Image(systemName: "text.alignleft").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.ink2) }
            case .reading:
                shape.strokeBorder(Theme.dashed, style: StrokeStyle(lineWidth: Metrics.Border.button, dash: [4, 3]))
            case .unreadable:
                shape.fill(Theme.panel).overlay { shape.fill(Theme.ink.opacity(0.75)) }
            }
        }
        .frame(width: 34, height: 34)
        .padding(2)
        .accessibilityHidden(true)
    }
}

/// Totals side by side, each a figure over a quiet italic word, e.g. what came in, what went out and how many entries.
struct TotalsStrip: View {
    /// One total.
    struct Item: Identifiable {
        var label: String
        var text: String?
        var amount: Decimal
        var sign = MoneyText.Sign.negative
        /// Colours the figure green or red by its sign.
        var isHighlighted = false
        /// The way the money went, for a total whose sign does not say it.
        var flow: MoneyFlow?

        var id: String { label }

        /// Creates a total of money.
        init(_ label: String, _ amount: Decimal, sign: MoneyText.Sign = .negative, isHighlighted: Bool = false, flow: MoneyFlow? = nil) {
            self.label = label
            self.amount = amount
            self.sign = sign
            self.isHighlighted = isHighlighted
            self.flow = flow
        }

        /// Creates a total that is not money, such as a count.
        init(_ label: String, text: String) {
            self.label = label
            self.text = text
            self.amount = 0
        }
    }

    var items: [Item]
    @Environment(\.surface) private var surface

    /// Creates the strip.
    init(_ items: [Item]) { self.items = items }

    var body: some View {
        // The figures shrink a little to stay side by side. Past that each gets a line, since a shortened total
        // reads as another amount.
        ViewThatFits(in: .horizontal) {
            ForEach(Self.scales, id: \.self) { scale in
                HStack(alignment: .top, spacing: 24) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            figure(item, scale: scale)
                            Text(item.label).type(Typography.label).foregroundStyle(surface.ink)
                        }
                        .fixedSize()
                        .accessibilityElement(children: .combine)
                    }
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                ForEach(items) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        figure(item, scale: 1)
                        Text(item.label).type(Typography.label).foregroundStyle(surface.ink)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The sizes tried for figures side by side, as shares of the full size.
    private static let scales: [CGFloat] = [1, 0.86, 0.72]

    /// The figure of one total, in the colour its kind asks for.
    @ViewBuilder private func figure(_ item: Item, scale: CGFloat) -> some View {
        let style = Typography.moneyBig.sized(Typography.moneyBig.size * scale)
        if let text = item.text {
            Text(text).type(style).foregroundStyle(surface.ink)
        } else if let flow = item.flow {
            MoneyText(item.amount, sign: item.sign, tone: .flow(flow), style: style)
        } else if item.isHighlighted {
            MoneyText(item.amount, sign: item.sign, tone: .ledger, style: style)
        } else {
            MoneyText(item.amount, sign: item.sign, tone: .inherit, style: style).foregroundStyle(surface.ink)
        }
    }
}
