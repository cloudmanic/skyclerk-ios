//
// Figure.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The one figure a screen is about: heavy serif digits on a highlighter swipe, with the cents raised.
/// It takes money that is already written out, such as "$2,176.12", and shrinks to fit the width it gets.
struct Figure: View {
    var text: String
    var style: TypeStyle
    /// Whether the figure stands on the highlighter. Without it the figure takes the colour of the surface.
    var isMarked: Bool
    /// The way the money went, which colours the digits. Nil for a figure that is no such amount, such as a price.
    var flow: MoneyFlow?

    @Environment(\.dynamicTypeSize) private var dynamicType
    @Environment(\.surface) private var surface

    /// Creates a figure.
    init(_ text: String, style: TypeStyle = Typography.figure, isMarked: Bool = true, flow: MoneyFlow? = nil) {
        self.text = text
        self.style = style
        self.isMarked = isMarked
        self.flow = flow
    }

    var body: some View {
        let size = style.scaledSize(dynamicType)
        let parts = Self.split(text)
        ViewThatFits(in: .horizontal) {
            ForEach([1, 0.86, 0.74, 0.62, 0.5, 0.4], id: \.self) { scale in
                line(parts, size: size * scale)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    /// The whole figure at one size, on its swipe.
    private func line(_ parts: (whole: String, cents: String, symbol: String), size: CGFloat) -> some View {
        HStack(alignment: .top, spacing: 0) {
            cells(parts.whole, size: size)
            cells(parts.cents, size: size * 0.39).padding(.top, size * 0.16).padding(.leading, size * 0.01)
            if !parts.symbol.isEmpty { cells(parts.symbol, size: size) }
        }
        .foregroundStyle((isMarked ? Surface.sun : surface).money(flow))
        .frame(height: size * 1.06)
        .background {
            if isMarked {
                Swipe().fill(Theme.sun).padding(.horizontal, -size * 0.16).padding(.vertical, size * 0.02).rotationEffect(.degrees(-1.2))
            }
        }
        .padding(.trailing, isMarked ? size * 0.16 : 0)
    }

    /// The characters side by side, every digit in a cell of the same width, because the face has no even-width digits.
    private func cells(_ text: String, size: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { _, character in
                Text(String(character))
                    .font(style.sized(size).font(.large))
                    // A zero is a little wider than its cell, and would lose its edge if it had to fit in it.
                    .fixedSize()
                    .frame(width: character.isNumber ? size * 0.62 : nil)
            }
        }
        .lineLimit(1)
        .fixedSize()
    }

    /// Parts the cents from the rest: "$2,176.12" gives "$2,176" and ".12". Money without cents stays whole.
    /// A currency symbol after the digits is kept apart, so "2.176,12 €" does not read as if the cents followed the euro.
    static func split(_ text: String) -> (whole: String, cents: String, symbol: String) {
        guard let mark = text.lastIndex(where: { $0 == "." || $0 == "," }) else { return (text, "", "") }
        let tail = text[text.index(after: mark)...]
        let digits = tail.prefix { $0.isNumber }
        guard digits.count == 2 else { return (text, "", "") }
        return (String(text[..<mark]), String(text[mark]) + digits, String(tail.dropFirst(2)))
    }
}

/// The amount of an entry being typed, as big as the figure it becomes: the currency sign and heavy serif digits on the hero.
struct FigureField: View {
    var label: String
    @Binding var text: String
    var problem: String?
    /// The way the money goes, which colours the digits.
    var flow: MoneyFlow?

    /// The digits' size while they fit.
    private static let style = Typography.moneyHuge.sized(60)

    @FocusState private var isFocused: Bool
    @State private var width: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var dynamicType
    @Environment(\.moneyAccount) private var account
    @Environment(\.surface) private var surface

    /// Creates the field. The label is also its accessibility label and identifier.
    init(_ label: String = "Amount", text: Binding<String>, problem: String? = nil, flow: MoneyFlow? = nil) {
        self.label = label
        _text = text
        self.problem = problem
        self.flow = flow
    }

    var body: some View {
        let symbol = Money.symbol(in: account)
        let font = Self.style.sized(size(symbol: symbol)).font(.large)
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(symbol).accessibilityHidden(true)
                TextField("", text: $text, prompt: Text("0.00").foregroundStyle(surface.ink2.opacity(0.55)))
                    .keyboardType(.decimalPad)
                    .tint(surface.pen)
                    .focused($isFocused)
                    .accessibilityLabel(label)
                    .accessibilityIdentifier(label)
            }
            .font(font)
            .foregroundStyle(surface.money(flow))
            // The line keeps its height when a long amount makes the digits smaller, so the page below stays put.
            .frame(maxWidth: .infinity, minHeight: Self.style.scaledSize(dynamicType) * 1.3, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { isFocused = true }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            (problem != nil ? surface.moneyOut : isFocused ? surface.pen : surface.rule).frame(height: 2).accessibilityHidden(true)
            if let problem {
                Text(problem).type(Typography.meta).foregroundStyle(surface.moneyOut)
            }
        }
        .motion(Motion.quick, value: isFocused)
    }

    /// The size at which everything typed is in view. A text field cannot shrink its own text, so this counts characters.
    private func size(symbol: String) -> CGFloat {
        let full = Self.style.scaledSize(dynamicType)
        guard width > 0 else { return full }
        let count = CGFloat(symbol.count + max(text.count, 4))
        return max(24, min(full, width / (count * 0.66)))
    }
}
