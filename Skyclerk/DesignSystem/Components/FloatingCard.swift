//
// FloatingCard.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The paper that sheets, pickers and the date picker sit on. On a narrow window it rises from the bottom edge;
/// on a wider one it is a card in the middle, standing on a hard shadow.
struct FloatingCard<Content: View>: View {
    /// How much of the screen a card takes.
    enum Height: Sendable {
        /// As high as its content.
        case fitted
        /// As high as the window allows, for forms and long lists.
        case tall
    }

    var height: Height
    @ViewBuilder var content: Content

    @Environment(\.layoutClass) private var layout

    /// Creates the card.
    init(height: Height = .fitted, @ViewBuilder content: () -> Content) {
        self.height = height
        self.content = content()
    }

    var body: some View {
        if layout == .compact { docked } else { centred }
    }

    /// The card fixed to the bottom edge. Its paper runs on below the screen, so no bottom border shows.
    private var docked: some View {
        let shape = UnevenRoundedRectangle(topLeadingRadius: Metrics.Radius.sheet, topTrailingRadius: Metrics.Radius.sheet)
        return VStack(spacing: 0) {
            Spacer(minLength: 12)
            content
                .frame(maxWidth: .infinity, maxHeight: height == .tall ? .infinity : nil)
                .clipShape(shape)
                .background {
                    shape.fill(Theme.paper)
                        .overlay { shape.strokeBorder(Theme.line, lineWidth: Metrics.Border.key) }
                        .padding(.bottom, -80)
                        .padding(.horizontal, -Metrics.Border.key)
                        .ignoresSafeArea(edges: [.bottom, .horizontal])
                }
        }
        .transition(.move(edge: .bottom))
    }

    /// The card in the middle of a wider window.
    private var centred: some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.Radius.sheet)
        return content
            .frame(maxWidth: 560, maxHeight: height == .tall ? 780 : nil)
            .background(Theme.paper)
            .clipShape(shape)
            .overlay { shape.strokeBorder(Theme.line, lineWidth: Metrics.Border.key) }
            .background { shape.fill(Theme.keyLine).offset(y: 8) }
            .padding(28)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.scale(scale: 0.94).combined(with: .opacity))
    }
}

/// The veil behind a sheet or dialog. A tap on it runs the action.
struct Scrim: View {
    var onTap: () -> Void

    /// Creates the veil.
    init(onTap: @escaping () -> Void = {}) { self.onTap = onTap }

    var body: some View {
        Theme.scrim
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
            .transition(.opacity)
            .accessibilityHidden(true)
    }
}
