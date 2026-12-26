//
// BottomBar.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The bar on compact and medium windows: two places, the raised Add dot, two more places.
struct BottomBar: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            tab(.dashboard)
            tab(.ledger)
            addDot
            tab(.snapClerk)
            tab(.more)
        }
        // On a wide phone the places stay within a thumb's reach of the Add dot.
        .frame(maxWidth: 520)
        .padding(.horizontal, 6)
        .padding(.top, 6)
        .frame(maxWidth: .infinity)
        .frame(height: Metrics.barHeight, alignment: .top)
        .background(alignment: .top) {
            Theme.nav
                .overlay(alignment: .top) { Theme.navEdge.frame(height: 1) }
                .ignoresSafeArea(edges: [.bottom, .horizontal])
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("bottom-bar")
    }

    /// One place in the bar. The open one is white and underlined twice in yellow pen.
    private func tab(_ place: Place) -> some View {
        let isOn = app.router.place == place
        return Button { app.router.open(place) } label: {
            VStack(spacing: 4) {
                PlaceGlyph(place: place).frame(width: 24, height: 24)
                Text(place.shortTitle).type(Typography.tab).lineLimit(1).minimumScaleFactor(0.8)
                PenUnderline(color: Theme.sun).frame(width: 36).opacity(isOn ? 1 : 0).padding(.top, -3)
            }
            .foregroundStyle(isOn ? Theme.navInk : Theme.navDim)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTap, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .motion(Motion.quick, value: isOn)
        .accessibilityLabel(place.title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("tab-\(place.rawValue)")
    }

    /// The yellow dot that stands above the bar and opens the Add chooser.
    private var addDot: some View {
        Button { app.openAddChooser() } label: {
            AddDot(size: 60, ring: Theme.nav)
        }
        .buttonStyle(AddDotStyle())
        .frame(width: 78)
        .offset(y: -Metrics.addKeyRise - 6)
        .accessibilityLabel("Add")
        .accessibilityIdentifier("tab-add")
    }
}

/// Presses the Add dot down a little.
private struct AddDotStyle: ButtonStyle {
    /// Draws the dot, smaller while pressed.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .motion(Motion.press, value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .medium), trigger: configuration.isPressed) { _, pressed in pressed }
    }
}

/// A place's picture, drawn as a solid shape so it sits with the flat colour fields.
struct PlaceGlyph: View {
    var place: Place

    var body: some View {
        switch place {
        case .dashboard: BarsGlyph().fill(style: FillStyle())
        case .ledger: PageGlyph().fill(style: FillStyle(eoFill: true))
        case .snapClerk: Image(systemName: "camera.fill").font(.system(size: 19, weight: .semibold))
        case .more: DotsGlyph().fill(style: FillStyle())
        }
    }
}

/// Three bars of a chart, for the Dashboard.
private struct BarsGlyph: Shape {
    /// Draws the bars in a 24-point box scaled to the frame.
    func path(in rect: CGRect) -> Path {
        let u = rect.width / 24
        var path = Path()
        path.addRect(CGRect(x: rect.minX + 3 * u, y: rect.minY + 11 * u, width: 4 * u, height: 10 * u))
        path.addRect(CGRect(x: rect.minX + 10 * u, y: rect.minY + 3 * u, width: 4 * u, height: 18 * u))
        path.addRect(CGRect(x: rect.minX + 17 * u, y: rect.minY + 14 * u, width: 4 * u, height: 7 * u))
        return path
    }
}

/// A page with three lines cut out of it, for the Ledger.
private struct PageGlyph: Shape {
    /// Draws the page in a 24-point box scaled to the frame.
    func path(in rect: CGRect) -> Path {
        let u = rect.width / 24
        var path = Path(roundedRect: CGRect(x: rect.minX + 3 * u, y: rect.minY + 2 * u, width: 18 * u, height: 20 * u), cornerRadius: 2 * u)
        path.addRect(CGRect(x: rect.minX + 7 * u, y: rect.minY + 7 * u, width: 10 * u, height: 2 * u))
        path.addRect(CGRect(x: rect.minX + 7 * u, y: rect.minY + 11 * u, width: 10 * u, height: 2 * u))
        path.addRect(CGRect(x: rect.minX + 7 * u, y: rect.minY + 15 * u, width: 6 * u, height: 2 * u))
        return path
    }
}

/// Three dots, for More.
private struct DotsGlyph: Shape {
    /// Draws the dots in a 24-point box scaled to the frame.
    func path(in rect: CGRect) -> Path {
        let u = rect.width / 24
        var path = Path()
        for x in [5.0, 12.0, 19.0] {
            path.addEllipse(in: CGRect(x: rect.minX + (x - 2.3) * u, y: rect.minY + 9.7 * u, width: 4.6 * u, height: 4.6 * u))
        }
        return path
    }
}
