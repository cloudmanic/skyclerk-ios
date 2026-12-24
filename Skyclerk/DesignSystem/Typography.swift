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
        /// The wide, heavy grotesque of headlines and small labels.
        case wide
        /// Plain text.
        case text
        /// Money and other figures.
        case mono
    }

    var size: CGFloat
    var weight: Font.Weight
    var face = Face.text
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
        case .wide: return .system(size: size, weight: weight).width(Typography.wide)
        case .text: return .system(size: size, weight: weight)
        case .mono: return .system(size: size, weight: weight, design: .monospaced).monospacedDigit()
        }
    }

    /// The same style at another size, for one-off pieces such as a huge amount.
    func sized(_ size: CGFloat) -> TypeStyle {
        var copy = self
        copy.size = size
        return copy
    }
}

/// The app's text styles.
enum Typography {
    /// How wide the headline face is drawn. SF Pro's own "expanded" is wider than the boards' grotesque.
    static let wide = Font.Width(0.14)

    /// The word on the hanging sign.
    static let sign = TypeStyle(size: 62, weight: .black, face: .wide, tracking: 0.01, uppercase: true, scalesLike: .largeTitle)
    /// The two small lines on the sign.
    static let signLine = TypeStyle(size: 12, weight: .bold, face: .wide, tracking: 0.1, uppercase: true, scalesLike: .caption1)
    /// A question or statement that owns the screen.
    static let display = TypeStyle(size: 40, weight: .black, face: .wide, tracking: -0.025, scalesLike: .largeTitle)
    /// The big title at the top of every screen.
    static let title = TypeStyle(size: 30, weight: .black, face: .wide, tracking: -0.02, scalesLike: .title1)
    /// A sentence that leads a screen, such as a greeting.
    static let headline = TypeStyle(size: 25, weight: .heavy, tracking: -0.025, scalesLike: .title2)
    /// The name at the top of a detail card.
    static let cardTitle = TypeStyle(size: 21, weight: .heavy, tracking: -0.02, scalesLike: .title3)
    /// The business name and other short strong lines.
    static let name = TypeStyle(size: 17, weight: .heavy, tracking: -0.01, scalesLike: .headline)
    /// The header of a group of rows.
    static let groupTitle = TypeStyle(size: 14, weight: .heavy, tracking: -0.005, scalesLike: .subheadline)

    /// Running text.
    static let body = TypeStyle(size: 15, weight: .medium)
    /// The first line of a row.
    static let bodyStrong = TypeStyle(size: 15, weight: .bold, tracking: -0.01)
    /// Text in a field.
    static let field = TypeStyle(size: 16, weight: .semibold)
    /// A smaller paragraph, such as a hint under a list.
    static let small = TypeStyle(size: 13.5, weight: .medium, scalesLike: .footnote)
    /// A smaller strong line, such as a link or a trailing word.
    static let smallStrong = TypeStyle(size: 13.5, weight: .bold, scalesLike: .footnote)
    /// The second line of a row.
    static let meta = TypeStyle(size: 12.5, weight: .medium, scalesLike: .footnote)

    /// Small uppercase labels above sections.
    static let label = TypeStyle(size: 12, weight: .heavy, face: .wide, tracking: 0.09, uppercase: true, scalesLike: .caption1)
    /// The smallest uppercase labels, above figures and fields.
    static let labelSmall = TypeStyle(size: 10.5, weight: .heavy, face: .wide, tracking: 0.09, uppercase: true, scalesLike: .caption2)
    /// The word in a rubber stamp.
    static let stamp = TypeStyle(size: 10, weight: .heavy, face: .wide, tracking: 0.09, uppercase: true, scalesLike: .caption2)
    /// The word in a label chip.
    static let chip = TypeStyle(size: 11, weight: .bold, scalesLike: .caption2)
    /// A place's name in the bottom bar.
    static let tab = TypeStyle(size: 11, weight: .bold, tracking: 0.01, scalesLike: .caption2)

    /// The word on a big key.
    static let keyBig = TypeStyle(size: 17, weight: .heavy, tracking: -0.01, scalesLike: .headline)
    /// The word on a normal key.
    static let key = TypeStyle(size: 15, weight: .heavy, tracking: -0.01, scalesLike: .subheadline)
    /// The word on a small key.
    static let keySmall = TypeStyle(size: 13.5, weight: .heavy, scalesLike: .footnote)

    /// Money in a row.
    static let money = TypeStyle(size: 14.5, weight: .semibold, face: .mono, tracking: -0.03)
    /// Money in small print, such as beside a bar.
    static let moneySmall = TypeStyle(size: 13, weight: .semibold, face: .mono, tracking: -0.03, scalesLike: .footnote)
    /// The big figure on the till.
    static let moneyBig = TypeStyle(size: 36, weight: .semibold, face: .mono, tracking: -0.05, scalesLike: .largeTitle)
    /// The one figure a detail screen is about.
    static let moneyHuge = TypeStyle(size: 56, weight: .semibold, face: .mono, tracking: -0.06, scalesLike: .largeTitle)
    /// Digits in the counter.
    static let counter = TypeStyle(size: 24, weight: .semibold, face: .mono, scalesLike: .title2)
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
