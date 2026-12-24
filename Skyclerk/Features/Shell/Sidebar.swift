//
// Sidebar.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The left column on wide windows: the business, the places and the three Add keys low down.
/// The gap between the places and the keys is where later places go.
struct Sidebar: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            business
            VStack(spacing: 6) {
                ForEach(Place.allCases) { place in row(place) }
            }
            .padding(.top, 22)
            Spacer(minLength: 16)
            addKeys
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
        .padding(.bottom, 14)
        .frame(width: Metrics.sidebarWidth, alignment: .leading)
        .frame(maxHeight: .infinity)
        .background(Theme.card.ignoresSafeArea())
        .overlay(alignment: .trailing) { Theme.line.frame(width: Metrics.Border.card).ignoresSafeArea() }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sidebar")
    }

    /// The business name. With several accounts it is a key that opens the switcher.
    @ViewBuilder private var business: some View {
        let name = app.activeAccount?.name ?? "Skyclerk"
        VStack(alignment: .leading, spacing: 8) {
            Text("Skyclerk").type(Typography.labelSmall).foregroundStyle(Theme.mute).padding(.leading, 4)
            if app.hasSeveralAccounts {
                Button { Task { await app.pickAccount() } } label: {
                    HStack(spacing: 8) {
                        Text(name).lineLimit(1)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 13, weight: .bold))
                    }
                }
                .buttonStyle(.key(.plain, fills: true))
                .accessibilityLabel("Account: \(name)")
                .accessibilityHint("Switches account")
                .accessibilityIdentifier("account-switcher")
            } else {
                Text(name)
                    .type(Typography.name)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                    .padding(.leading, 4)
                    .accessibilityIdentifier("account-name")
            }
        }
    }

    /// One place. The open one is a sun key that stays down.
    private func row(_ place: Place) -> some View {
        let isOn = app.router.place == place
        let shape = RoundedRectangle(cornerRadius: Metrics.Radius.field)
        return Button { app.router.open(place) } label: {
            HStack(spacing: 12) {
                Image(systemName: place.icon).font(.system(size: 17, weight: .bold)).frame(width: 24)
                Text(place.title).type(Typography.bodyStrong).fontWeight(isOn ? .heavy : .bold)
                Spacer(minLength: 0)
            }
            .foregroundStyle(isOn ? Theme.onSun : Theme.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .background(isOn ? Theme.sun : .clear, in: shape)
            .overlay { shape.strokeBorder(isOn ? Theme.keyLine : .clear, lineWidth: Metrics.Border.card) }
            .background { shape.fill(isOn ? Theme.keyLine : .clear).offset(y: 3) }
            .padding(.bottom, 3)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("tab-\(place.rawValue)")
    }

    /// The keys that the Add chooser holds on smaller windows.
    private var addKeys: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel("Add").padding(.leading, 4)
            Button { app.addEntry(.income) } label: { Label("Add income", systemImage: "plus") }
                .buttonStyle(.key(.plain, fills: true))
                .accessibilityIdentifier("add-income")
            Button { app.addEntry(.expense) } label: { Label("Add expense", systemImage: "minus") }
                .buttonStyle(.key(.plain, fills: true))
                .accessibilityIdentifier("add-expense")
            Button { app.snapReceipt() } label: { Label("Snap a receipt", systemImage: "camera") }
                .buttonStyle(.key(.sun, fills: true))
                .accessibilityIdentifier("snap-receipt")
        }
    }
}
