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

    @Environment(\.dynamicTypeSize) private var dynamicType
    @Environment(\.surface) private var surface

    /// Creates a figure.
    init(_ text: String, style: TypeStyle = Typography.figure, isMarked: Bool = true) {
        self.text = text
        self.style = style
        self.isMarked = isMarked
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
        .foregroundStyle(isMarked ? Theme.onSun : surface.ink)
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
