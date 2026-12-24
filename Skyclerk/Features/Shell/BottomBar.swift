//
// BottomBar.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The bar on compact and medium windows: two places, the raised Add key, two more places.
struct BottomBar: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        HStack(alignment: .bottom, spacing: 0) {
            tab(.dashboard)
            tab(.ledger)
            addKey
            tab(.snapClerk)
            tab(.more)
        }
        // On a wide phone the places stay within a thumb's reach of the Add key.
        .frame(maxWidth: 520)
        .padding(.horizontal, 8)
        .padding(.bottom, 7)
        .frame(maxWidth: .infinity)
        .frame(height: Metrics.barHeight, alignment: .bottom)
        .background(alignment: .top) {
            Theme.card
                .overlay(alignment: .top) { Theme.line.frame(height: Metrics.Border.card) }
                .ignoresSafeArea(edges: [.bottom, .horizontal])
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("bottom-bar")
    }

    /// One place in the bar. The open one is drawn in ink and heavier.
    private func tab(_ place: Place) -> some View {
        let isOn = app.router.place == place
        return Button { app.router.open(place) } label: {
            VStack(spacing: 3) {
                Image(systemName: place.icon)
                    .font(.system(size: 19, weight: isOn ? .bold : .semibold))
                    .frame(height: 22)
                Text(place.title)
                    .type(Typography.tab)
                    .fontWeight(isOn ? .heavy : .bold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isOn ? Theme.ink : Theme.mute)
            .frame(maxWidth: .infinity, minHeight: Metrics.minTap, alignment: .bottom)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("tab-\(place.rawValue)")
    }

    /// The sun key that stands above the bar and opens the Add chooser.
    private var addKey: some View {
        Button("Add") { app.openAddChooser() }
            .buttonStyle(AddKeyStyle())
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("tab-add")
    }
}

/// The raised key: a plus on a sun cap that sinks when pressed, with the button's title under it.
private struct AddKeyStyle: ButtonStyle {
    private let depth: CGFloat = 4

    /// Draws the cap above the title.
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 17)
        VStack(spacing: 2.5) {
            Image(systemName: "plus")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(Theme.onSun)
                .frame(width: 58, height: 54)
                .background(Theme.sun, in: shape)
                .overlay { shape.strokeBorder(Theme.keyLine, lineWidth: Metrics.Border.key) }
                .offset(y: configuration.isPressed ? depth : 0)
                .background { shape.fill(Theme.keyLine).offset(y: depth) }
                .padding(.bottom, depth)
                .accessibilityHidden(true)
            configuration.label
                .type(Typography.tab)
                .fontWeight(.heavy)
                .foregroundStyle(Theme.ink)
        }
        .contentShape(Rectangle())
        .motion(Motion.press, value: configuration.isPressed)
        .sensoryFeedback(.impact(weight: .medium), trigger: configuration.isPressed) { _, pressed in pressed }
    }
}
