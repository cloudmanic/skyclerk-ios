//
// Rows.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The basic row: something in front, two lines of text, something at the end. Put rows in a `GroupCard`.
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
            VStack(alignment: .leading, spacing: 3) {
                Text(title).type(Typography.bodyStrong).foregroundStyle(Theme.ink).lineLimit(1)
                if let subtitle {
                    Text(subtitle).type(Typography.meta).foregroundStyle(Theme.mute).lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minHeight: 54)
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

/// A row that leads somewhere: an icon tile, a title, an optional value and an arrow.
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
            ListRow(title, subtitle: subtitle) {
                if let icon { IconTile(icon) }
            } trailing: {
                if let value { Text(value).type(Typography.small).foregroundStyle(Theme.mute).lineLimit(1) }
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.ink)
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(RowButtonStyle())
        .accessibilityIdentifier(title)
    }
}

/// An icon in a small bordered square, as the front of a row.
struct IconTile: View {
    var systemName: String

    /// Creates a tile.
    init(_ systemName: String) { self.systemName = systemName }

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(Theme.ink)
            .frame(width: 38, height: 38)
            .inkBox(Theme.paper, radius: Metrics.Radius.avatar)
            .accessibilityHidden(true)
    }
}

/// Tints a row while it is pressed.
struct RowButtonStyle: ButtonStyle {
    /// Draws the row with a pressed tint.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background(configuration.isPressed ? Theme.hairline.opacity(0.6) : .clear)
    }
}

/// A label on the left and its value on the right, as on a detail card.
struct InfoRow<Value: View>: View {
    var label: String
    @ViewBuilder var value: Value

    /// Creates a row with any view as its value, such as chips.
    init(_ label: String, @ViewBuilder value: () -> Value) {
        self.label = label
        self.value = value()
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(label).type(Typography.body.sized(14.5)).foregroundStyle(Theme.mute)
            Spacer(minLength: 8)
            value
        }
        .frame(minHeight: 48)
        .overlay(alignment: .top) { RowRule() }
        .accessibilityElement(children: .combine)
    }
}

extension InfoRow where Value == InfoValue {
    /// Creates a row with a text value. Nil or empty shows the placeholder in a quieter weight.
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
            .type(Typography.bodyStrong.sized(14.5))
            .fontWeight(hasText ? .bold : .semibold)
            .foregroundStyle(hasText ? Theme.ink : Theme.mute)
            .multilineTextAlignment(.trailing)
    }
}

/// One ledger entry in a list: avatar, who, amount, then date and category, labels and the attachment count.
struct LedgerRow: View {
    var name: String
    var avatarURL: URL?
    var amount: Decimal
    var meta: String
    var labels: [String]
    var attachments: Int

    /// Creates a ledger row. `meta` is the quiet second line, e.g. "Wed 23 · Consulting".
    init(name: String, avatarURL: URL? = nil, amount: Decimal, meta: String, labels: [String] = [], attachments: Int = 0) {
        self.name = name
        self.avatarURL = avatarURL
        self.amount = amount
        self.meta = meta
        self.labels = labels
        self.attachments = attachments
    }

    var body: some View {
        HStack(spacing: 11) {
            Avatar(name: name, url: avatarURL)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(name).type(Typography.bodyStrong).foregroundStyle(Theme.ink).lineLimit(1)
                    Spacer(minLength: 0)
                    MoneyText(amount).layoutPriority(1)
                }
                HStack(spacing: 5) {
                    Text(meta).type(Typography.meta).foregroundStyle(Theme.mute).lineLimit(1).layoutPriority(1)
                    FittingRow(spacing: 5) {
                        ForEach(labels, id: \.self) { LabelChip($0) }
                    }
                    if attachments > 0 {
                        HStack(spacing: 2) {
                            Image(systemName: "paperclip").font(.system(size: 11, weight: .bold))
                            Text("\(attachments)").type(Typography.meta).fontWeight(.bold)
                        }
                        .foregroundStyle(Theme.mute)
                        .accessibilityLabel("\(attachments) attached")
                    }
                }
                .frame(minHeight: 18)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minHeight: 54)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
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

/// The little drawn receipt at the front of a Snap!Clerk row.
struct ReceiptThumb: View {
    /// How the receipt is doing.
    enum Mode: Sendable {
        case plain
        /// Being read: a blue line crosses the paper.
        case reading
        /// Could not be read: the paper is dark.
        case unreadable
    }

    var mode: Mode

    /// Creates the picture.
    init(_ mode: Mode = .plain) { self.mode = mode }

    var body: some View {
        Canvas { context, size in
            let paper = Self.paper(in: CGRect(x: 3, y: 2, width: size.width - 6, height: size.height - 4))
            context.fill(paper, with: .color(mode == .unreadable ? Color(hex: 0x333E41) : .white))
            context.stroke(paper, with: .color(Color(hex: 0x272F32)), style: StrokeStyle(lineWidth: 1.8, lineJoin: .round))
            let ink = mode == .unreadable ? Color(hex: 0x56646A) : Color(hex: 0x898989)
            for (index, width) in [0.55, 0.7, 0.7, 0.4].enumerated() {
                let line = CGRect(x: 9, y: 9 + CGFloat(index) * 6, width: (size.width - 18) * width, height: 2.4)
                context.fill(Path(roundedRect: line, cornerRadius: 1.2), with: .color(ink))
            }
            if mode == .reading {
                let scan = CGRect(x: 0, y: size.height * 0.42, width: size.width, height: 2.6)
                context.fill(Path(roundedRect: scan, cornerRadius: 1.3), with: .color(Color(hex: 0x2E6EA5)))
            }
        }
        .frame(width: 38, height: 44)
        .accessibilityHidden(true)
    }

    /// A sheet of paper with a torn bottom edge.
    private static func paper(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY - 3))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - 3))
        let teeth = 5
        let step = rect.width / CGFloat(teeth)
        for tooth in 0..<teeth {
            let right = rect.maxX - CGFloat(tooth) * step
            path.addLine(to: CGPoint(x: right - step / 2, y: rect.maxY))
            path.addLine(to: CGPoint(x: right - step, y: rect.maxY - 3))
        }
        path.closeSubpath()
        return path
    }
}

/// The strip of totals above a list, e.g. income, expense and profit. One cell can be sun yellow.
struct TotalsStrip: View {
    /// One total.
    struct Item: Identifiable {
        var label: String
        var amount: Decimal
        var sign = MoneyText.Sign.negative
        var isHighlighted = false
        var id: String { label }

        /// Creates a total.
        init(_ label: String, _ amount: Decimal, sign: MoneyText.Sign = .negative, isHighlighted: Bool = false) {
            self.label = label
            self.amount = amount
            self.sign = sign
            self.isHighlighted = isHighlighted
        }
    }

    var items: [Item]

    /// Creates the strip.
    init(_ items: [Item]) { self.items = items }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                if index > 0 { Theme.line.frame(width: Metrics.Border.card) }
                VStack(alignment: .leading, spacing: 1) {
                    Text(item.label).type(Typography.labelSmall).foregroundStyle(item.isHighlighted ? Theme.onSun : Theme.mute)
                    MoneyText(item.amount, sign: item.sign, tone: .inherit, style: Typography.money.sized(15))
                        .foregroundStyle(item.isHighlighted ? Theme.onSun : Theme.ink)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.leading, 12)
                .padding(.trailing, 6)
                .padding(.vertical, 9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(item.isHighlighted ? Theme.sun : Theme.card)
                .accessibilityElement(children: .combine)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .inkBox(radius: Metrics.Radius.group)
    }
}
