//
// Typography.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI
import UIKit

/// One named text style. All font choices of the app live in this file, so another typeface is a change here only.
struct TypeStyle: Sendable {
    /// Which family a style uses.
    enum Face: Sendable {
        /// Fraunces upright: headlines, names and figures.
        case serif
        /// Fraunces italic: the quiet words beside a value.
        case italic
        /// The system face: running text, amounts in rows, small print.
        case text
        /// Caveat: notes written in pen.
        case hand
    }

    var size: CGFloat
    /// Weight on the 100 to 900 scale, because the serif face takes any value in between.
    var weight: CGFloat
    var face = Face.text
    /// Fraunces' "wonky" letter shapes, for display sizes only. They are too lively for small text.
    var isWonky = false
    /// Letter spacing as a share of the size, like CSS em.
    var tracking: CGFloat = 0
    var uppercase = false
    /// The system style whose Dynamic Type curve this one follows. Big styles follow a flatter curve.
    var scalesLike = UIFont.TextStyle.body

    /// The size at a Dynamic Type setting.
    func scaledSize(_ dynamicType: DynamicTypeSize) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(dynamicType))
        return UIFontMetrics(forTextStyle: scalesLike).scaledValue(for: size, compatibleWith: traits)
    }

    /// The font at a Dynamic Type setting.
    func font(_ dynamicType: DynamicTypeSize) -> Font {
        let size = scaledSize(dynamicType)
        switch face {
        case .serif: return Self.fraunces("Fraunces-Thin", size: size, weight: weight, isWonky: isWonky)
        case .italic: return Self.fraunces("Fraunces-ThinItalic", size: size, weight: weight, isWonky: true)
        case .text: return .system(size: size, weight: Self.systemWeight(weight)).monospacedDigit()
        case .hand: return Self.variable("Caveat-Regular", size: size, axes: [Axis.weight: weight])
        }
    }

    /// The same style at another size, for one-off pieces such as a huge amount.
    func sized(_ size: CGFloat) -> TypeStyle {
        var copy = self
        copy.size = size
        return copy
    }

    /// The same style at another weight.
    func weighted(_ weight: CGFloat) -> TypeStyle {
        var copy = self
        copy.weight = weight
        return copy
    }

    /// The four-letter tags of the axes the bundled fonts can move along.
    private enum Axis {
        static let weight = 0x7767_6874
        static let opticalSize = 0x6F70_737A
        static let softness = 0x534F_4654
        static let wonky = 0x574F_4E4B
    }

    /// Fraunces at a weight, always with its softest corners, and with the cut made for the size it is drawn at.
    private static func fraunces(_ name: String, size: CGFloat, weight: CGFloat, isWonky: Bool) -> Font {
        variable(name, size: size, axes: [Axis.weight: weight, Axis.opticalSize: min(max(size, 9), 144), Axis.softness: 100,
                                          Axis.wonky: isWonky ? 1 : 0])
    }

    /// One instance of a variable font from the app bundle.
    private static func variable(_ name: String, size: CGFloat, axes: [Int: CGFloat]) -> Font {
        let variation = UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String)
        let values = Dictionary(uniqueKeysWithValues: axes.map { (NSNumber(value: $0.key), NSNumber(value: Double($0.value))) })
        return Font(UIFont(descriptor: UIFontDescriptor(fontAttributes: [.name: name, variation: values]), size: size))
    }

    /// The system weight nearest to a number.
    private static func systemWeight(_ weight: CGFloat) -> Font.Weight {
        switch weight {
        case ..<450: .regular
        case ..<550: .medium
        case ..<680: .semibold
        case ..<750: .bold
        case ..<850: .heavy
        default: .black
        }
    }
}

/// The app's text styles.
enum Typography {
    /// The sentence that owns the first screen, such as "You made … this year."
    static let display = TypeStyle(size: 50, weight: 900, face: .serif, isWonky: true, tracking: -0.02, scalesLike: .largeTitle)
    /// The headline in the hero of every other screen.
    static let title = TypeStyle(size: 42, weight: 900, face: .serif, isWonky: true, tracking: -0.02, scalesLike: .largeTitle)
    /// A shorter headline, where the hero also holds a figure or the screen is a sheet.
    static let titleSmall = TypeStyle(size: 34, weight: 900, face: .serif, isWonky: true, tracking: -0.02, scalesLike: .largeTitle)
    /// The one figure a screen is about, on its highlighter swipe.
    static let figure = TypeStyle(size: 82, weight: 900, face: .serif, isWonky: true, tracking: -0.02, scalesLike: .largeTitle)
    /// A sentence that leads a part of the page.
    static let headline = TypeStyle(size: 24, weight: 800, face: .serif, isWonky: true, tracking: -0.01, scalesLike: .title2)
    /// The heading of a section or of a group of rows.
    static let cardTitle = TypeStyle(size: 21, weight: 800, face: .serif, isWonky: true, tracking: -0.01, scalesLike: .title3)
    /// A small heading inside a section, such as "3 attachments".
    static let mini = TypeStyle(size: 17, weight: 800, face: .serif, isWonky: true, tracking: -0.01, scalesLike: .headline)
    /// A word in a row of choices, such as All, Income, Expenses.
    static let choice = TypeStyle(size: 20, weight: 800, face: .serif, isWonky: true, scalesLike: .title3)
    /// The first line of a row: a contact, an account, a receipt.
    static let name = TypeStyle(size: 18, weight: 700, face: .serif, tracking: -0.01, scalesLike: .headline)
    /// A value beside its italic label, and text typed into a field.
    static let field = TypeStyle(size: 17, weight: 700, face: .serif, scalesLike: .headline)
    /// The day of the month at the front of a ledger row.
    static let day = TypeStyle(size: 26, weight: 800, face: .serif, tracking: -0.02, scalesLike: .title2)
    /// A note someone wrote, set as reading text.
    static let slip = TypeStyle(size: 16, weight: 500, face: .serif)

    /// The business name at the top of a first screen.
    static let business = TypeStyle(size: 18, weight: 600, face: .italic, tracking: -0.005, scalesLike: .headline)
    /// The quiet words beside a value: "Category", "came in".
    static let label = TypeStyle(size: 15, weight: 500, face: .italic, scalesLike: .subheadline)
    /// The smallest italic words, such as table headings.
    static let labelSmall = TypeStyle(size: 13, weight: 500, face: .italic, scalesLike: .footnote)
    /// The verb under a name: "paid you", "got paid".
    static let verb = TypeStyle(size: 19, weight: 500, face: .italic, scalesLike: .title3)

    /// Running text.
    static let body = TypeStyle(size: 15, weight: 500)
    /// Running text that carries a name or a value.
    static let bodyStrong = TypeStyle(size: 15, weight: 600)
    /// A smaller paragraph, such as a hint under a list.
    static let small = TypeStyle(size: 13.5, weight: 500, scalesLike: .footnote)
    /// A smaller strong line, such as a link or a trailing word.
    static let smallStrong = TypeStyle(size: 13.5, weight: 600, scalesLike: .footnote)
    /// The second line of a row.
    static let meta = TypeStyle(size: 13, weight: 500, scalesLike: .footnote)
    /// The weekday under the day of the month.
    static let weekday = TypeStyle(size: 11, weight: 600, tracking: 0.06, uppercase: true, scalesLike: .caption2)
    /// The word in a label tag.
    static let chip = TypeStyle(size: 12, weight: 600, scalesLike: .caption1)
    /// A place's name in the bottom bar.
    static let tab = TypeStyle(size: 10.5, weight: 600, scalesLike: .caption2)

    /// The word on the main button at the bottom of a screen.
    static let buttonBig = TypeStyle(size: 22, weight: 800, face: .serif, isWonky: true, tracking: -0.005, scalesLike: .title3)
    /// The word on a main button beside others.
    static let buttonMain = TypeStyle(size: 19, weight: 800, face: .serif, isWonky: true, tracking: -0.005, scalesLike: .headline)
    /// The word on a plain button.
    static let button = TypeStyle(size: 15.5, weight: 650, scalesLike: .subheadline)
    /// The word on a small button.
    static let buttonSmall = TypeStyle(size: 14.5, weight: 650, scalesLike: .footnote)

    /// Money in a row.
    static let money = TypeStyle(size: 16.5, weight: 650)
    /// Money in small print, such as beside a bar.
    static let moneySmall = TypeStyle(size: 14, weight: 650, scalesLike: .footnote)
    /// A total beside the headline, such as what came in.
    static let moneyBig = TypeStyle(size: 21, weight: 700, face: .serif, tracking: -0.01, scalesLike: .title3)
    /// The figure of a detail screen, a step smaller than the first screen's.
    static let moneyHuge = TypeStyle(size: 74, weight: 900, face: .serif, isWonky: true, tracking: -0.02, scalesLike: .largeTitle)

    /// A note in pen.
    static let hand = TypeStyle(size: 21, weight: 700, face: .hand, scalesLike: .title3)
    /// A short note squeezed beside something, such as "today".
    static let handSmall = TypeStyle(size: 18, weight: 700, face: .hand, scalesLike: .headline)
}

extension View {
    /// Sets the font, letter spacing and case of a text style, scaled for Dynamic Type.
    func type(_ style: TypeStyle) -> some View { modifier(TypeStyleModifier(style: style)) }
}

/// Applies a text style and follows the Dynamic Type setting.
private struct TypeStyleModifier: ViewModifier {
    var style: TypeStyle
    @Environment(\.dynamicTypeSize) private var dynamicType

    /// Styles the text below.
    func body(content: Content) -> some View {
        content
            .font(style.font(dynamicType))
            .tracking(style.scaledSize(dynamicType) * style.tracking)
            .textCase(style.uppercase ? .uppercase : nil)
    }
}
