//
// IconButtons.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The gray square button with a picture: pickers next to fields, and the search button.
struct GrayIconButton: View {
    var image: ImageResource
    var width: CGFloat = 50
    var height: CGFloat = 42
    /// Moves the picture off the center, where the hybrid draws it.
    var imageOffset = CGSize(width: 0, height: 2)
    var label: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(image).offset(imageOffset)
        }
        .buttonStyle(GrayIconStyle(width: width, height: height))
        .accessibilityLabel(label)
    }
}

/// The look of GrayIconButton.
private struct GrayIconStyle: ButtonStyle {
    var width: CGFloat
    var height: CGFloat

    /// Draws the button around its picture.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: width, height: height)
            .background {
                RoundedRectangle(cornerRadius: 5, style: .circular)
                    .fill(ButtonGradient.gray.fill(isPressed: configuration.isPressed))
                    .overlay { InsetEdge(radius: 5, offset: 2).fill(.white.opacity(0.32)) }
                    .shadow(color: .white.opacity(0.28), radius: 8)
            }
            .contentShape(Rectangle())
    }
}

/// A 70-point tile with a caption and a blue count, for Note, Labels and Picture.
struct TileButton: View {
    var image: ImageResource
    var caption: String
    /// The count in the badge. Zero hides it.
    var count = 0
    /// How far the badge's left edge sits outside the tile. The hybrid uses 2, 13 and 19 from left to right.
    var badgeInset: CGFloat = 2
    /// How far the caption sits from the tile's center. The hybrid's outer captions lean outwards by 2.
    var captionOffset: CGFloat = 0
    var action: () -> Void

    var body: some View {
        VStack(spacing: 5) {
            Button(action: action) { Image(image) }
                .buttonStyle(TileStyle())
                .overlay(alignment: .topLeading) {
                    if count > 0 { CountBadge(count: count).offset(x: -badgeInset, y: -9) }
                }
            Text(caption).ionicFont(14, .semibold).foregroundStyle(Palette.tileCaption).offset(x: captionOffset, y: 0.67)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(caption)
        .accessibilityValue(count > 0 ? "\(count)" : "")
        .accessibilityIdentifier("tile-\(caption)")
    }
}

/// The look of TileButton.
private struct TileStyle: ButtonStyle {
    /// Draws the tile around its picture.
    func makeBody(configuration: Configuration) -> some View {
        let box = RoundedRectangle(cornerRadius: 10, style: .circular)
        configuration.label
            .frame(width: 70, height: 70)
            .background {
                box.fill(.white.opacity(0.22)).offset(y: -2)
                    .mask { Rectangle().padding(.top, -2).overlay { box.blendMode(.destinationOut) }.compositingGroup() }
                box.fill(configuration.isPressed ? Palette.tilePressed : Palette.tile)
                    .overlay { InsetEdge(radius: 10, offset: -2).fill(.black.opacity(0.67)) }
            }
            .contentShape(Rectangle())
    }
}

/// Ionic's blue count bubble.
struct CountBadge: View {
    var count: Int

    var body: some View {
        Text("\(count)")
            .ionicFont(13, .bold)
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .frame(minWidth: 10)
            .frame(height: 19)
            .background(Palette.primary, in: .rect(cornerRadius: 10, style: .circular))
    }
}

/// The outlined "Load More..." button at the end of a list.
struct LoadMoreButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Load More...")
                .ionicFont(13, .medium, tight: true)
                .foregroundStyle(Palette.medium)
                .frame(maxWidth: .infinity)
                .frame(height: 27)
                .overlay { RoundedRectangle(cornerRadius: 6, style: .circular).strokeBorder(Palette.medium, lineWidth: 1) }
        }
        .buttonStyle(TextButtonStyle())
    }
}
