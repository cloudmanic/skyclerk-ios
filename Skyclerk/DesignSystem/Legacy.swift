//
// Legacy.swift
//
// Created on 2026-12-24.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

// Names that screens still use while they are redrawn. Nothing new may use them, and this file goes when the last one does.

/// A plain container where a card used to be.
struct PaperCard<Content: View>: View {
    @ViewBuilder var content: Content

    /// Creates the container. The padding is ignored.
    init(padding: CGFloat = 0, @ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View { content.frame(maxWidth: .infinity, alignment: .leading) }
}

/// A dark block where the till used to be.
struct TillCard<Content: View>: View {
    @ViewBuilder var content: Content

    /// Creates the block. The padding is ignored.
    init(padding: CGFloat = 0, @ViewBuilder content: () -> Content) { self.content = content() }

    var body: some View {
        content.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Theme.hero).environment(\.surface, .hero)
    }
}

extension View {
    /// A square sheet where a rounded box used to be.
    func inkBox(_ fill: Color = Theme.sheet, radius: CGFloat = 0, line: Color = Theme.rule, width: CGFloat = 1) -> some View {
        sheetBox(fill, line: line, width: width)
    }
}

extension View {
    /// A square sheet where a rounded field box used to be.
    func fieldBox(isFocused: Bool = false, hasError: Bool = false) -> some View {
        sheetBox(Theme.sheet, line: hasError ? Theme.red : isFocused ? Theme.pen : Theme.rule)
    }
}

extension Metrics.Border {
    static let card: CGFloat = 1
    static let key: CGFloat = 1.5
    static let chip: CGFloat = 1
    static let stamp: CGFloat = 1.5
    static let hairline: CGFloat = 1
}

extension Metrics.Radius {
    static let card: CGFloat = 0
    static let group: CGFloat = 0
    static let field: CGFloat = 0
    static let small: CGFloat = 0
    static let chip: CGFloat = 0
}

extension Metrics {
    static let textGutter: CGFloat = 24
}
