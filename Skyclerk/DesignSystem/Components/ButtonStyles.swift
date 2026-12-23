//
// ButtonStyles.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The large bordered buttons with a gradient, a light top edge and an optional glow.
struct GradientButtonStyle: ButtonStyle {
    var gradient: ButtonGradient
    var height: CGFloat = 54
    var fontSize: CGFloat = 16
    var weight: Font.Weight = .regular
    var ink: Color = .white
    var border: Color = Palette.buttonBorder
    /// The white glow around it. The home header and the entry form turn it off.
    var glows = true
    /// Fills the width it is given; otherwise it hugs its label.
    var fillsWidth = true

    /// Draws the button around its label.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .ionicFont(fontSize, weight, tight: true)
            .foregroundStyle(ink)
            .lineLimit(1)
            .padding(.horizontal, 16)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .frame(height: height)
            .background {
                RoundedRectangle(cornerRadius: 6, style: .circular)
                    .fill(border)
                    .shadow(color: .white.opacity(glows ? 0.28 : 0), radius: 8)
                RoundedRectangle(cornerRadius: 4, style: .circular)
                    .fill(gradient.fill(isPressed: configuration.isPressed))
                    .overlay { InsetEdge(radius: 4, offset: 2).fill(.white.opacity(0.32)) }
                    .padding(2)
            }
            .contentShape(Rectangle())
    }
}

/// The small footer buttons, also used full width for Delete Entry and Logout.
struct SmallButtonStyle: ButtonStyle {
    var gradient: ButtonGradient
    var weight: Font.Weight = .regular
    var fillsWidth = false

    /// Draws the button around its label.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .ionicFont(14, weight, tight: true)
            .foregroundStyle(.white)
            .darkTextShadow()
            .lineLimit(1)
            .padding(.horizontal, 14)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .frame(height: 32)
            .background(gradient.fill(isPressed: configuration.isPressed), in: .rect(cornerRadius: 4, style: .circular))
            .contentShape(Rectangle())
    }
}

/// A text-only button that fades while pressed.
struct TextButtonStyle: ButtonStyle {
    /// Draws the button around its label.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .opacity(configuration.isPressed ? 0.4 : 1)
    }
}
