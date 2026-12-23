//
// HomeHeader.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Home's top bar: the noise-textured strip with whatever the tab needs, then the four segments.
struct HomeHeader<Actions: View>: View {
    var selection: HomeTab
    var onSelect: (HomeTab) -> Void
    @ViewBuilder var actions: Actions

    var body: some View {
        VStack(spacing: 0) {
            actions
                .frame(maxWidth: .infinity)
                .pageBackgroundTop()
            SegmentBar(selection: selection, onSelect: onSelect)
        }
    }
}

private extension View {
    /// Tiles the header pattern from the very top of the screen, clipped to the strip.
    func pageBackgroundTop() -> some View {
        background(alignment: .top) {
            Image(.headerPattern).resizable(resizingMode: .tile).ignoresSafeArea(edges: .top)
        }
    }
}

/// The dark row of tab buttons.
struct SegmentBar: View {
    var selection: HomeTab
    var onSelect: (HomeTab) -> Void

    var body: some View {
        SpareSpaceRow(spacing: 5) {
            ForEach(HomeTab.allCases, id: \.self) { tab in
                Button { onSelect(tab) } label: {
                    Text(tab.rawValue)
                        .ionicFont(16, .semibold)
                        .foregroundStyle(tab == selection ? Palette.segmentSelectedText : Palette.segmentText)
                        .darkTextShadow()
                        .lineLimit(1)
                        .padding(.horizontal, 10)
                        .offset(y: -2 / 3)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(tab == selection ? Palette.segmentSelected : .clear, in: .rect(cornerRadius: 5, style: .circular))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(tab == selection ? .isSelected : [])
                .accessibilityIdentifier("tab-\(tab.rawValue)")
            }
        }
        .padding(9)
        .background(Palette.bar)
        .overlay(alignment: .top) { Palette.barTopBorder.frame(height: 1).offset(y: -1) }
        .padding(.top, 1)
    }
}

/// A row that gives every item its own width plus an equal share of what is left.
/// HStack would make all items equally wide instead.
struct SpareSpaceRow: Layout {
    var spacing: CGFloat

    /// Takes the full width and the tallest item's height.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let natural = sizes.map(\.width).reduce(0, +) + spacing * CGFloat(max(0, subviews.count - 1))
        return CGSize(width: proposal.width ?? natural, height: sizes.map(\.height).max() ?? 0)
    }

    /// Places the items from left to right.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let widths = subviews.map { $0.sizeThatFits(.unspecified).width }
        let used = widths.reduce(0, +) + spacing * CGFloat(max(0, subviews.count - 1))
        let share = subviews.isEmpty ? 0 : max(0, bounds.width - used) / CGFloat(subviews.count)
        var x = bounds.minX
        for (view, width) in zip(subviews, widths) {
            view.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: width + share, height: bounds.height))
            x += width + share + spacing
        }
    }
}
