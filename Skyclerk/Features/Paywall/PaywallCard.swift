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

    /// Where the lists' items start, counted from the card's top. The first has no line and less space above it.
    private static let itemTops: [CGFloat] = [63.19, 159.58, 272.97, 386.36]
    /// Where the card sits on the page. The hybrid draws every part on whole points, counted from there.
    static let top: CGFloat = 50

    var body: some View {
        ZStack(alignment: .topLeading) {
            Text("Skyclerk Upgrade")
                .ionicFont(31, .medium)
                .foregroundStyle(.white)
                // Half a point back, because the hybrid rounds the box but not the text in it.
                .offset(x: -0.5, y: 1 / 3)
                .padding(.horizontal, 15)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 63)
                .background(Palette.paywallCardHead)
                .accessibilityAddTraits(.isHeader)
            ForEach(Self.features.indices, id: \.self) { index in
                feature(index)
            }
        }
        .frame(width: 325, height: 493, alignment: .top)
        .background(Palette.paywallCard)
        // Centered it would start on half a point.
        .offset(x: 0.5)
    }

    /// One line of the list: the check mark, and the amount underlined by hand.
    private func feature(_ index: Int) -> some View {
        let feature = Self.features[index]
        let isFirst = index == 0
        return ZStack(alignment: .topLeading) {
            if !isFirst { Palette.paywallRule.frame(height: 1).padding(.leading, 15).offset(y: position(0, in: index)) }
            Image(.paywallBullet).offset(x: 15, y: position(isFirst ? 16.7 : 33.7, in: index))
            HStack(spacing: 0) {
                Text(feature.amount)
                    .ionicFont(22, .bold)
                    .overlay(alignment: .bottom) {
                        // Covers the word's width and no more, so a short word shows only the middle of the stroke.
                        Color.clear.frame(height: 5)
                            .overlay { Image(.paywallUnderline).resizable().scaledToFill() }
                            .clipped()
                            .offset(y: 4 + 2 / 3)
                    }
                Text(" \(feature.what)").ionicFont(22, .medium)
            }
            .foregroundStyle(.white)
            .frame(height: 26)
            .offset(x: 61.5, y: position(isFirst ? 32 : 49, in: index))
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }

    /// The distance from the card's top of something inside an item, on a whole point of the page.
    private func position(_ offset: CGFloat, in index: Int) -> CGFloat {
        (Self.top + Self.itemTops[index] + offset).rounded() - Self.top
    }
}
