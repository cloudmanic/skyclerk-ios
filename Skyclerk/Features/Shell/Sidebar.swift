//
// Sidebar.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The dark column on wide windows: the business, the places and the three ways to add low down.
/// The gap between the places and the Add buttons is where later places go.
struct Sidebar: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            business
            VStack(spacing: 0) {
                ForEach(Place.allCases) { place in row(place) }
            }
            .padding(.top, 28)
            Spacer(minLength: 16)
            adders
            if let user = app.user {
                Text("\(user.firstName) \(user.lastName)").type(Typography.meta).foregroundStyle(Theme.navDim).lineLimit(1)
                    .padding(.leading, 8)
                    .padding(.top, 18)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 26)
        .padding(.bottom, 22)
        .frame(width: Metrics.sidebarWidth, alignment: .leading)
        .frame(maxHeight: .infinity)
        .background(Theme.nav.ignoresSafeArea())
        .overlay(alignment: .trailing) { Theme.navEdge.frame(width: 1).ignoresSafeArea() }
        .environment(\.surface, .hero)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("sidebar")
    }

    /// The business name. With several accounts it is a button that opens the switcher.
    @ViewBuilder private var business: some View {
        let name = app.activeAccount?.name ?? "Skyclerk"
        if app.hasSeveralAccounts {
            Button { Task { await app.pickAccount() } } label: {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 8) {
                        Text(name).type(Typography.business).foregroundStyle(Theme.navInk).lineLimit(2).multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.navInk)
                    }
                    Text("Switch account").type(Typography.meta.sized(12.5)).foregroundStyle(Theme.navDim)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.white.opacity(0.32), lineWidth: 1.5) }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressDimStyle())
            .accessibilityLabel("Account: \(name)")
            .accessibilityHint("Switches account")
            .accessibilityIdentifier("account-switcher")
        } else {
            Text(name)
                .type(Typography.business.sized(21))
                .foregroundStyle(Theme.navInk)
                .lineLimit(2)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .accessibilityIdentifier("account-name")
        }
    }

    /// One place. The open one lies under a swipe of the highlighter.
    private func row(_ place: Place) -> some View {
        let isOn = app.router.place == place
        return Button { app.router.open(place) } label: {
            HStack(spacing: 13) {
                PlaceGlyph(place: place).frame(width: 24, height: 24)
                Text(place.title).type(Typography.bodyStrong.sized(16))
                Spacer(minLength: 0)
            }
            .foregroundStyle(isOn ? Theme.onSun : Theme.navDim)
            .padding(.horizontal, 10)
            .frame(height: 50)
            .background(alignment: .leading) {
                if isOn {
                    Swipe().fill(Theme.sun).frame(width: 164, height: 34).offset(x: -2).rotationEffect(.degrees(-1.2))
                        .transition(.scale(scale: 0.4, anchor: .leading).combined(with: .opacity))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .motion(Motion.quick, value: isOn)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .accessibilityIdentifier("tab-\(place.rawValue)")
    }

    /// What the Add chooser holds on smaller windows, each one tap away here.
    private var adders: some View {
        VStack(alignment: .leading, spacing: 2) {
            adder("Add income", icon: "plus", identifier: "add-income") { app.addEntry(.income) }
            adder("Add expense", icon: "minus", identifier: "add-expense") { app.addEntry(.expense) }
            adder("Snap a receipt", icon: "camera.fill", identifier: "snap-receipt") { app.snapReceipt() }
        }
    }

    /// One way to add: a small yellow dot with its sign, and the words beside it.
    private func adder(_ title: String, icon: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Blob().fill(Theme.sun).frame(width: 36, height: 36)
                    .overlay { Image(systemName: icon).font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.onSun) }
                Text(title).type(Typography.buttonMain.sized(17)).foregroundStyle(Theme.navInk).lineLimit(1).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
            .frame(height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDimStyle())
        .accessibilityIdentifier(identifier)
    }
}
