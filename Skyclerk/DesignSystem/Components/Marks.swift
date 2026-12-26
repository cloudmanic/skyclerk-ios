//
// Marks.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The heading above a section, e.g. "Where it went".
struct SectionLabel: View {
    var text: String
    @Environment(\.surface) private var surface

    /// Creates a heading.
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(Typography.cardTitle)
            .foregroundStyle(surface.ink)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A status written in pen, turned a little: "Pending", "Processed", "Rejected".
struct PenWord: View {
    /// The ink of the word.
    enum Tone: Sendable {
        case red
        case green
        case blue
    }

    var text: String
    var tone: Tone
    /// Makes the word land when it appears, for a status that just changed.
    var lands: Bool

    @State private var hasLanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.surface) private var surface

    /// Creates a word.
    init(_ text: String, _ tone: Tone, lands: Bool = false) {
        self.text = text
        self.tone = tone
        self.lands = lands
    }

    var body: some View {
        let isDown = hasLanded || !lands || reduceMotion
        // The last letter leans past its own width, and the space keeps it from being cut off.
        Text(text + "\u{00A0}")
            .type(Typography.handSmall)
            .lineLimit(1)
            .accessibilityLabel(text)
            .foregroundStyle(tone == .red ? surface.moneyOut : tone == .green ? surface.moneyIn : surface.pen)
            .textRenderer(OverhangRenderer())
            .rotationEffect(.degrees(-3))
            .scaleEffect(isDown ? 1 : 1.9)
            .opacity(isDown ? 1 : 0)
            .onAppear {
                guard lands, !reduceMotion else { return }
                withAnimation(Motion.mark.delay(0.15)) { hasLanded = true }
            }
    }
}

/// Draws text with room around it. The handwriting's last strokes reach past the width the font reports,
/// and would be cut off at the edge.
private struct OverhangRenderer: TextRenderer {
    var displayPadding: EdgeInsets { EdgeInsets(top: 4, leading: 6, bottom: 4, trailing: 6) }

    /// Draws the lines as they are.
    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout { context.draw(line) }
    }
}

/// A leaning box, like one short pass of a wide marker.
struct Slant: Shape {
    /// Draws the box in the frame it is given, its sides leaning to the left.
    func path(in rect: CGRect) -> Path {
        let lean = rect.height * 0.16
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + lean, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX + lean / 2, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - lean, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX - lean / 2, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// A label on an entry: a word on a short pass of pale blue marker.
struct LabelChip: View {
    var text: String

    /// Creates a chip.
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(Typography.chip)
            .lineLimit(1)
            .foregroundStyle(Theme.onTag)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background { Slant().fill(Theme.tag).rotationEffect(.degrees(-0.8)) }
    }
}

/// One short status beside a heading, marked with the highlighter, e.g. "3 new".
struct Tag: View {
    var text: String

    /// Creates a tag.
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(Typography.chip)
            .lineLimit(1)
            .foregroundStyle(Theme.onSun)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background { Slant().fill(Theme.sun).rotationEffect(.degrees(-0.8)) }
    }
}

/// A contact's picture as a sticker: a rounded square with a white edge. Shows the initials on a colour picked
/// from the name while the picture loads or when there is none.
struct Avatar: View {
    /// The sizes an avatar comes in.
    enum Size: Sendable {
        case small
        case row
        /// The one beside the name on a detail screen. It is stuck on at a slight angle.
        case large

        var side: CGFloat { self == .small ? 28 : self == .row ? 34 : 72 }
        var radius: CGFloat { self == .small ? 8 : self == .row ? Metrics.Radius.avatar : 19 }
        var font: CGFloat { self == .small ? 10.5 : self == .row ? 12.5 : 27 }
        var ring: CGFloat { self == .large ? 4 : 2 }
    }

    var name: String
    var url: URL?
    var size: Size

    /// Creates an avatar. Pass the server's picture address when there is one.
    init(name: String, url: URL? = nil, size: Size = .row) {
        self.name = name
        self.url = url
        self.size = size
    }

    var body: some View {
        Group {
            if let url {
                AsyncImage(url: url) { phase in
                    if let image = phase.image { image.resizable().scaledToFill() } else { initials }
                }
            } else {
                initials
            }
        }
        .frame(width: size.side, height: size.side)
        .clipShape(RoundedRectangle(cornerRadius: size.radius))
        .padding(size.ring)
        .background(Theme.avatarRing, in: RoundedRectangle(cornerRadius: size.radius + size.ring))
        .overlay { RoundedRectangle(cornerRadius: size.radius + size.ring).strokeBorder(Theme.avatarEdge, lineWidth: 1).padding(-1) }
        .rotationEffect(.degrees(size == .large ? -5 : 0))
        .accessibilityHidden(true)
    }

    /// The fallback: initials on the name's colour.
    private var initials: some View {
        let colors = Theme.avatarColors[Self.colorIndex(for: name)]
        return colors.face.overlay {
            Text(Self.initials(of: name))
                .font(.system(size: size.font, weight: .bold))
                .tracking(size.font * 0.03)
                .foregroundStyle(colors.text)
        }
    }

    /// Up to two initials: the first letters of the first two words.
    static func initials(of name: String) -> String {
        let words = name.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        return words.prefix(2).compactMap(\.first).map { String($0).uppercased() }.joined()
    }

    /// The same colour for the same name on every launch, which `hashValue` would not give.
    static func colorIndex(for name: String) -> Int {
        let sum = name.lowercased().unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) % 1_000_003 }
        return sum % Theme.avatarColors.count
    }
}

/// Which way money went. It decides the colour of an amount on every surface: green in, red out.
enum MoneyFlow: Sendable {
    case incoming
    case outgoing

    /// The way an amount's sign stands for, or nil for zero.
    init?(signOf amount: Decimal) {
        if amount > 0 { self = .incoming } else if amount < 0 { self = .outgoing } else { return nil }
    }
}

/// An amount of money, with a plus on income and a true minus sign on expenses.
struct MoneyText: View {
    /// Which sign an amount shows.
    enum Sign: Sendable {
        /// "+" on gains and "−" on losses, as in a ledger row.
        case both
        /// Only "−", as in a total.
        case negative
        /// Never, when a label already says which way the money went.
        case none
    }

    /// Which colour an amount gets.
    enum Tone: Sendable {
        /// Green for gains, red for losses.
        case ledger
        /// Green or red by the way the money went, for an amount whose sign does not say it.
        case flow(MoneyFlow)
        /// The colour of the text around it.
        case inherit
    }

    var amount: Decimal
    var sign: Sign
    var tone: Tone
    var style: TypeStyle

    /// Creates an amount.
    init(_ amount: Decimal, sign: Sign = .both, tone: Tone = .ledger, style: TypeStyle = Typography.money) {
        self.amount = amount
        self.sign = sign
        self.tone = tone
        self.style = style
    }

    @Environment(\.moneyAccount) private var account
    @Environment(\.surface) private var surface

    var body: some View {
        let text = Text(Self.text(amount, sign: sign, in: account)).type(style).lineLimit(1)
        // An inherited colour must not be set at all, or it would stop the surrounding one from reaching the text.
        if let color { text.foregroundStyle(color) } else { text }
    }

    /// The colour for the amount, or nil to take the surrounding one.
    private var color: Color? {
        switch tone {
        case .ledger: surface.money(MoneyFlow(signOf: amount))
        case .flow(let flow): surface.money(flow)
        case .inherit: nil
        }
    }

    /// The amount as text. The only place the design system asks Core to format money.
    static func text(_ amount: Decimal, sign: Sign = .both, in account: Account? = nil) -> String {
        let moneySign: Money.Sign = switch sign {
        case .both: .both
        case .negative: .minus
        case .none: .none
        }
        return Money.text(amount, in: account, sign: moneySign)
    }
}
