//
// Buttons.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The look's button: a pill. The main one is filled and speaks in the headline face; the others are outlines.
struct PillButtonStyle: ButtonStyle {
    /// What a button is for, which decides its colours.
    enum Variant: Sendable {
        /// The one main action on a screen.
        case main
        /// Everything else.
        case plain
        /// Deleting and other things that cannot be taken back.
        case danger
    }

    /// How big a button is.
    enum Size: Sendable {
        /// The action at the bottom of a screen.
        case big
        /// Buttons beside each other, and buttons inside the page.
        case regular
        /// Buttons inside a row.
        case small

        var height: CGFloat { self == .big ? 60 : self == .regular ? 50 : 38 }
        var padding: CGFloat { self == .big ? 26 : self == .regular ? 20 : 16 }
        var gap: CGFloat { self == .big ? 10 : 8 }
        var icon: CGFloat { self == .big ? 20 : self == .regular ? 16 : 14 }

        /// The main button speaks in the headline face, the others in the text face.
        func type(_ variant: Variant) -> TypeStyle {
            switch self {
            case .big: variant == .main ? Typography.buttonBig : Typography.button.sized(17)
            case .regular: variant == .main ? Typography.buttonMain : Typography.button
            case .small: Typography.buttonSmall
            }
        }
    }

    var variant = Variant.plain
    var size = Size.regular
    /// Whether the button takes all the width it is offered. Big buttons do unless told otherwise.
    var fills: Bool?

    /// Draws the pill around a button's label.
    func makeBody(configuration: Configuration) -> some View {
        PillFace(variant: variant, size: size, fills: fills ?? (size == .big), isPressed: configuration.isPressed) {
            configuration.label
        }
    }
}

extension ButtonStyle where Self == PillButtonStyle {
    /// A pill, e.g. `.buttonStyle(.pill(.main, size: .big))`.
    static func pill(_ variant: PillButtonStyle.Variant = .plain, size: PillButtonStyle.Size = .regular, fills: Bool? = nil) -> PillButtonStyle {
        PillButtonStyle(variant: variant, size: size, fills: fills)
    }
}

/// The drawn pill. Separate from the style because it reads the environment.
struct PillFace<Label: View>: View {
    var variant: PillButtonStyle.Variant
    var size: PillButtonStyle.Size
    var fills: Bool
    var isPressed: Bool
    /// A round button that holds only an icon.
    var isRound = false
    @ViewBuilder var label: Label

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.surface) private var surface

    var body: some View {
        label
            .labelStyle(PillLabelStyle(gap: size.gap, icon: size.icon, tint: variant == .main ? iconTint : nil))
            .type(size.type(variant))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .foregroundStyle(text)
            .padding(.horizontal, isRound ? 0 : size.padding)
            .frame(minWidth: isRound ? size.height : nil, maxWidth: fills ? .infinity : nil, minHeight: size.height)
            .background(face, in: Capsule())
            .overlay { if variant != .main { Capsule().strokeBorder(text, lineWidth: Metrics.Border.button) } }
            .opacity(isEnabled ? (isPressed ? 0.85 : 1) : 0.45)
            // A dimmed button keeps a solid back, so rows that scroll under it do not show through.
            .background { if !isEnabled { Capsule().fill(surface.heroFill) } }
            // A small button is lower than a finger needs, so its frame grows to 44 points.
            .padding(.vertical, max(0, (Metrics.minTap - size.height) / 2))
            .contentShape(Rectangle())
            .scaleEffect(isPressed && isEnabled ? 0.97 : 1)
            .motion(Motion.press, value: isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: isPressed) { _, pressed in pressed }
    }

    /// The fill. The main button changes it on a dark or yellow field so it still stands out. An outline button on
    /// the page is filled with paper, so rows that scroll under the bottom buttons do not show through it.
    private var face: Color {
        guard variant == .main else { return surface == .paper ? Theme.paper : .clear }
        return surface == .paper ? Theme.button : surface == .hero ? Theme.sun : Theme.onSun
    }

    /// The colour of the words, and of the outline of a button that has no fill.
    private var text: Color {
        switch variant {
        case .main: surface == .paper ? Theme.onButton : surface == .hero ? Theme.onSun : .white
        case .plain: surface.ink
        case .danger: surface.moneyOut
        }
    }

    /// On the page, the main button's icon is highlighter yellow against the dark pill.
    private var iconTint: Color? { surface == .paper ? Theme.sun : nil }
}

/// Icon and title side by side.
private struct PillLabelStyle: LabelStyle {
    var gap: CGFloat
    var icon: CGFloat
    var tint: Color?
    @Environment(\.colorScheme) private var scheme

    /// Lays out a `Label` inside a pill.
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: gap) {
            // The yellow icon would vanish on the pale pill of dark mode, so it is tinted in light mode only.
            if let tint, scheme == .light {
                configuration.icon.font(.system(size: icon, weight: .bold)).foregroundStyle(tint).accessibilityHidden(true)
            } else {
                configuration.icon.font(.system(size: icon, weight: .bold)).accessibilityHidden(true)
            }
            configuration.title
        }
    }
}

/// A round button with only an icon. The label is what VoiceOver reads.
struct IconButton: View {
    var systemName: String
    var label: String
    var variant = PillButtonStyle.Variant.plain
    var size = PillButtonStyle.Size.regular
    var action: () -> Void

    /// Creates an icon button.
    init(_ systemName: String, label: String, variant: PillButtonStyle.Variant = .plain, size: PillButtonStyle.Size = .regular,
         action: @escaping () -> Void) {
        self.systemName = systemName
        self.label = label
        self.variant = variant
        self.size = size
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName).font(.system(size: size.icon + 1, weight: .bold))
        }
        .buttonStyle(IconButtonStyle(variant: variant, size: size))
        .accessibilityLabel(label)
    }
}

/// The round form of the pill, for a control that is not a plain `Button`, such as a `ShareLink`.
struct IconButtonStyle: ButtonStyle {
    var variant: PillButtonStyle.Variant
    var size: PillButtonStyle.Size

    /// Draws the round button.
    func makeBody(configuration: Configuration) -> some View {
        PillFace(variant: variant, size: size, fills: false, isPressed: configuration.isPressed, isRound: true) {
            configuration.label
        }
    }
}

/// A text link in pen colour, followed by a pen arrow when its label has an icon. Its tap area is 44 points high.
struct LinkButtonStyle: ButtonStyle {
    @Environment(\.surface) private var surface

    /// Draws the link.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(LinkLabelStyle())
            .type(Typography.smallStrong.sized(14))
            .foregroundStyle(surface.pen)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .frame(minHeight: Metrics.minTap)
            .contentShape(Rectangle())
    }
}

extension ButtonStyle where Self == LinkButtonStyle {
    /// A text link, e.g. `Button("Reports") { … }.buttonStyle(.link)`.
    static var link: LinkButtonStyle { LinkButtonStyle() }
}

/// A link's title followed by a hand-drawn arrow, as in "All reports →". Whatever icon the label names, the pen draws it.
private struct LinkLabelStyle: LabelStyle {
    /// Puts the arrow after the title.
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            PenArrow(from: UnitPoint(x: 0.07, y: 0.56), bend: UnitPoint(x: 0.43, y: 0.31), to: UnitPoint(x: 0.86, y: 0.5), weight: 0.85)
                .frame(width: 28, height: 16)
        }
    }
}

/// Dims a control while it is pressed. For rows of words and icons that have no shape of their own.
struct PressDimStyle: ButtonStyle {
    /// Draws the label a little paler while pressed.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.55 : 1)
    }
}
