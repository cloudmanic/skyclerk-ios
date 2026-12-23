//
// PaywallCard.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The dark box that lists what a subscription includes.
struct PaywallCard: View {
    private static let features: [(amount: String, what: String)] = [
        ("Unlimited", "Transactions"), ("Unlimited", "Contacts"), ("Unlimited", "Storage"), ("100", "Snap!Clerks / Month"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Skyclerk Upgrade")
                .ionicFont(31, .medium)
                .foregroundStyle(.white)
                .padding(.horizontal, 15)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 63.19)
                .background(Palette.paywallCardHead)
                .accessibilityAddTraits(.isHeader)
            ForEach(Self.features.indices, id: \.self) { index in
                feature(index)
            }
        }
        .frame(width: 325, height: 492.75, alignment: .top)
        .background(Palette.paywallCard)
    }

    /// One line of the list: the check mark, and the amount underlined by hand.
    private func feature(_ index: Int) -> some View {
        let feature = Self.features[index]
        return ZStack(alignment: .topLeading) {
            if index > 0 { Palette.paywallRule.frame(height: 1).padding(.leading, 15) }
            Image(.paywallBullet).offset(x: 15, y: index == 0 ? 16.7 : 33.7)
            HStack(spacing: 0) {
                Text(feature.amount)
                    .ionicFont(22, .bold)
                    .overlay(alignment: .bottom) {
                        // Covers the word's width and no more, so a short word shows only the middle of the stroke.
                        Color.clear.frame(height: 5)
                            .overlay { Image(.paywallUnderline).resizable().scaledToFill() }
                            .clipped()
                            .offset(y: 5)
                    }
                Text(" \(feature.what)").ionicFont(22, .medium)
            }
            .foregroundStyle(.white)
            .frame(height: 26)
            .offset(x: 62, y: index == 0 ? 32 : 49)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        // The first item has no line and less space above it.
        .frame(height: index == 0 ? 96.39 : 113.39, alignment: .top)
        .accessibilityElement(children: .combine)
    }
}
