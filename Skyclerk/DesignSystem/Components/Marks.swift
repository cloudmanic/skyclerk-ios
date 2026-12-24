//
// Marks.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The small wide uppercase line above a section, e.g. "WHERE IT WENT".
struct SectionLabel: View {
    var text: String
    @Environment(\.surface) private var surface

    /// Creates a label.
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(Typography.label)
            .foregroundStyle(surface == .till ? Theme.sky : Theme.ink)
            .accessibilityAddTraits(.isHeader)
    }
}

/// A rubber stamp: a word in a thin border, turned a little.
struct Stamp: View {
    /// The ink of a stamp.
    enum Tone: Sendable {
        case red
        case green
        case blue

        var color: Color { self == .red ? Theme.red : self == .green ? Theme.green : Theme.blue }
    }

    var text: String
    var tone: Tone
    /// Makes the stamp land when it appears, for a status that just changed.
    var lands: Bool

    @State private var hasLanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Creates a stamp.
    init(_ text: String, _ tone: Tone, lands: Bool = false) {
        self.text = text
        self.tone = tone
        self.lands = lands
    }

    var body: some View {
        let isDown = hasLanded || !lands || reduceMotion
        Text(text)
            .type(Typography.stamp)
            .lineLimit(1)
            .padding(.horizontal, 6)
            .padding(.top, 4)
            .padding(.bottom, 3)
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(lineWidth: Metrics.Border.stamp) }
            .foregroundStyle(tone.color)
            .rotationEffect(.degrees(-3))
            .scaleEffect(isDown ? 1 : 1.9)
            .opacity(isDown ? 1 : 0)
            .onAppear {
                guard lands, !reduceMotion else { return }
                withAnimation(Motion.stamp.delay(0.15)) { hasLanded = true }
            }
    }
}

/// A label on an entry: a small white pill with a thin border.
struct LabelChip: View {
    var text: String

    /// Creates a chip.
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(Typography.chip)
            .lineLimit(1)
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .inkBox(radius: Metrics.Radius.chip, width: Metrics.Border.chip)
    }
}

/// A solid dark tag with a sun word, for one short status in a header strip.
struct Tag: View {
    var text: String

    /// Creates a tag.
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .type(Typography.labelSmall)
            .lineLimit(1)
            .foregroundStyle(Theme.sun)
            .padding(.horizontal, 7)
            .padding(.top, 4)
            .padding(.bottom, 3)
            .background(Theme.till, in: RoundedRectangle(cornerRadius: Metrics.Radius.chip))
    }
}

/// A contact's picture as a rounded square. Shows the initials on a colour picked from the name
/// while the picture loads or when there is none.
struct Avatar: View {
    /// The sizes an avatar comes in.
    enum Size: Sendable {
        case small
        case row
        case large

        var side: CGFloat { self == .small ? 28 : self == .row ? 38 : 52 }
        var radius: CGFloat { self == .small ? 7 : self == .row ? Metrics.Radius.avatar : 12 }
        var font: CGFloat { self == .small ? 11 : self == .row ? 14 : 19 }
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
        .accessibilityHidden(true)
    }

    /// The fallback: initials on the name's colour.
    private var initials: some View {
        let colors = Theme.avatarColors[Self.colorIndex(for: name)]
        return colors.face.overlay {
            Text(Self.initials(of: name))
                .font(.system(size: size.font, weight: .bold))
                .tracking(size.font * 0.02)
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

/// An amount of money: monospaced, with a plus on income and a true minus sign on expenses.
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
        /// Green for gains, ink for the rest.
        case ledger
        /// Green for gains, red for losses, as in profit and loss.
        case result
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

    var body: some View {
        let text = Text(Self.text(amount, sign: sign, in: account)).type(style).lineLimit(1)
        // An inherited colour must not be set at all, or it would stop the surrounding one from reaching the text.
        if let color { text.foregroundStyle(color) } else { text }
    }

    /// The colour for the amount, or nil to take the surrounding one.
    private var color: Color? {
        switch tone {
        case .ledger: amount > 0 ? Theme.green : Theme.ink
        case .result: amount > 0 ? Theme.green : amount < 0 ? Theme.red : Theme.ink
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
