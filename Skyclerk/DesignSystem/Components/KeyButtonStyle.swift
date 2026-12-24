//
// KeyButtonStyle.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The look's button: a bordered key that stands on a hard shadow and sinks onto it when pressed.
struct KeyButtonStyle: ButtonStyle {
    /// What a key is for, which decides its colours.
    enum Variant: Sendable {
        /// The one main action on a screen.
        case sun
        /// Everything else.
        case plain
        /// A strong second action that must not compete with sun.
        case ink
        /// Deleting and other things that cannot be taken back.
        case danger
    }

    /// How big a key is.
    enum Size: Sendable {
        /// The action at the bottom of a screen.
        case big
        /// Keys inside the page.
        case regular
        /// Keys inside a row.
        case small

        var height: CGFloat { self == .big ? 58 : self == .regular ? 48 : 38 }
        var radius: CGFloat { self == .big ? 18 : self == .regular ? 14 : 12 }
        var border: CGFloat { self == .big ? Metrics.Border.key : Metrics.Border.card }
        /// How far the key stands above its shadow.
        var depth: CGFloat { self == .big ? 4 : 3 }
        var padding: CGFloat { self == .big ? 20 : self == .regular ? 16 : 12 }
        var gap: CGFloat { self == .big ? 9 : 7 }
        var type: TypeStyle { self == .big ? Typography.keyBig : self == .regular ? Typography.key : Typography.keySmall }
        var icon: CGFloat { self == .big ? 20 : self == .regular ? 17 : 15 }
    }

    var variant = Variant.plain
    var size = Size.regular
    /// Whether the key takes all the width it is offered. Big keys do unless told otherwise.
    var fills: Bool?

    /// Draws the key around a button's label.
    func makeBody(configuration: Configuration) -> some View {
        KeyFace(variant: variant, size: size, fills: fills ?? (size == .big), isPressed: configuration.isPressed) {
            configuration.label
        }
    }
}

extension ButtonStyle where Self == KeyButtonStyle {
    /// A key, e.g. `.buttonStyle(.key(.sun, size: .big))`.
    static func key(_ variant: KeyButtonStyle.Variant = .plain, size: KeyButtonStyle.Size = .regular, fills: Bool? = nil) -> KeyButtonStyle {
        KeyButtonStyle(variant: variant, size: size, fills: fills)
    }
}

/// The drawn key. Separate from the style because it reads the environment.
struct KeyFace<Label: View>: View {
    var variant: KeyButtonStyle.Variant
    var size: KeyButtonStyle.Size
    var fills: Bool
    var isPressed: Bool
    /// A square key that holds only an icon.
    var isSquare = false
    @ViewBuilder var label: Label

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size.radius)
        label
            .labelStyle(KeyLabelStyle(gap: size.gap, icon: size.icon))
            .type(size.type)
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .foregroundStyle(text)
            .padding(.horizontal, isSquare ? 0 : size.padding)
            .frame(minWidth: isSquare ? size.height : nil, maxWidth: fills ? .infinity : nil, minHeight: size.height)
            .background(face, in: shape)
            .overlay { shape.strokeBorder(line, lineWidth: size.border) }
            .offset(y: isPressed && isEnabled ? size.depth : 0)
            .background { shape.fill(line).offset(y: size.depth) }
            .padding(.bottom, size.depth)
            // A small key is lower than a finger needs, so its frame grows upward to 44 points.
            .padding(.top, max(0, Metrics.minTap - size.height - size.depth))
            .contentShape(Rectangle())
            .opacity(isEnabled ? 1 : 0.45)
            .motion(Motion.press, value: isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: isPressed) { _, pressed in pressed }
    }

    /// The key's top surface.
    private var face: Color {
        switch variant {
        case .sun: Theme.sun
        case .plain: Theme.keyFace
        case .ink: Theme.inkFace
        case .danger: Theme.danger
        }
    }

    /// The label's colour.
    private var text: Color {
        switch variant {
        case .sun: Theme.onSun
        case .plain: Theme.ink
        case .ink: Theme.onInk
        case .danger: .white
        }
    }

    /// Border and shadow. An ink key needs a darker edge than its own face.
    private var line: Color { variant == .ink ? Color(hex: 0x0D1113) : Theme.keyLine }
}

/// Icon and title side by side, the icon drawn as heavy as the text.
private struct KeyLabelStyle: LabelStyle {
    var gap: CGFloat
    var icon: CGFloat

    /// Lays out a `Label` inside a key.
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: gap) {
            configuration.icon.font(.system(size: icon, weight: .bold)).accessibilityHidden(true)
            configuration.title
        }
    }
}

/// A square key with only an icon. The label is what VoiceOver reads.
struct IconKey: View {
    var systemName: String
    var label: String
    var variant = KeyButtonStyle.Variant.plain
    var size = KeyButtonStyle.Size.regular
    var action: () -> Void

    /// Creates an icon key.
    init(_ systemName: String, label: String, variant: KeyButtonStyle.Variant = .plain, size: KeyButtonStyle.Size = .regular,
         action: @escaping () -> Void) {
        self.systemName = systemName
        self.label = label
        self.variant = variant
        self.size = size
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName).font(.system(size: size.icon + 2, weight: .bold))
        }
        .buttonStyle(IconKeyStyle(variant: variant, size: size))
        .accessibilityLabel(label)
    }
}

/// The square form of the key.
private struct IconKeyStyle: ButtonStyle {
    var variant: KeyButtonStyle.Variant
    var size: KeyButtonStyle.Size

    /// Draws the square key.
    func makeBody(configuration: Configuration) -> some View {
        KeyFace(variant: variant, size: size, fills: false, isPressed: configuration.isPressed, isSquare: true) {
            configuration.label
        }
    }
}

/// A text link: blue and underlined on paper, sun yellow on the till. Its tap area is 44 points high.
struct LinkButtonStyle: ButtonStyle {
    @Environment(\.surface) private var surface

    /// Draws the link.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(LinkLabelStyle())
            .type(Typography.smallStrong)
            .underline(surface == .paper)
            .foregroundStyle(surface == .till ? Theme.sun : Theme.blue)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .frame(minHeight: Metrics.minTap)
            .contentShape(Rectangle())
    }
}

extension ButtonStyle where Self == LinkButtonStyle {
    /// A text link, e.g. `Button("Reports") { … }.buttonStyle(.link)`.
    static var link: LinkButtonStyle { LinkButtonStyle() }
}

/// A link's title followed by its icon, as in "Reports →".
private struct LinkLabelStyle: LabelStyle {
    /// Puts the icon after the title.
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.title
            configuration.icon.font(.system(size: 12, weight: .heavy)).accessibilityHidden(true)
        }
    }
}
