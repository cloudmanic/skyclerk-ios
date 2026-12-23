//
// AlertLayouts.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Gives its content the width it would like, kept within a range. Alerts grow from 250 to 270 points with their text.
struct ClampedWidth: Layout {
    var range: ClosedRange<CGFloat>

    /// Measures without wrapping to find the wanted width, then again at the clamped one.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let view = subviews.first else { return .zero }
        let width = min(max(view.sizeThatFits(.unspecified).width, range.lowerBound), range.upperBound)
        return CGSize(width: width, height: view.sizeThatFits(ProposedViewSize(width: width, height: nil)).height)
    }

    /// Fills the clamped box.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

/// Lays out alert buttons like CSS flex-wrap with a minimum of half the width each:
/// two share a row when both fit, otherwise each gets its own.
struct AlertButtonRow: Layout {
    /// Reports 44 points per row. Asks for no width of its own, since buttons never widen an alert.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        return CGSize(width: width, height: CGFloat(rows(width: width, subviews).count) * 44)
    }

    /// Places each row, sharing spare width equally.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(width: bounds.width, subviews) {
            let widths = row.map { max(bounds.width / 2, subviews[$0].sizeThatFits(.unspecified).width) }
            let spare = (bounds.width - widths.reduce(0, +)) / CGFloat(row.count)
            var x = bounds.minX
            for (index, width) in zip(row, widths) {
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(width: width + spare, height: 44))
                x += width + spare
            }
            y += 44
        }
    }

    /// Groups button positions into rows.
    private func rows(width: CGFloat, _ subviews: Subviews) -> [[Int]] {
        guard subviews.count > 1, width > 0 else { return subviews.indices.map { [$0] } }
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        return subviews.count == 2 && widest <= width / 2 + 0.6 ? [[0, 1]] : subviews.indices.map { [$0] }
    }
}

/// As tall as its content up to a limit, and scrolling beyond that.
struct CappedScroll<Content: View>: View {
    var maxHeight: CGFloat
    @ViewBuilder var content: Content
    @State private var height: CGFloat = 0

    var body: some View {
        ScrollView {
            content.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: min(height, maxHeight))
    }
}
