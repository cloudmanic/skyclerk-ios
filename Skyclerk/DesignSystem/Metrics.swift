//
// Metrics.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import CoreGraphics

/// The sizes the look is built from. Use these instead of loose numbers so four people draw one app.
enum Metrics {
    /// Line weights.
    enum Border {
        static let card: CGFloat = 2
        static let key: CGFloat = 2.5
        static let chip: CGFloat = 1.5
        static let stamp: CGFloat = 1.8
        static let hairline: CGFloat = 1.5
    }

    /// Corner radii.
    enum Radius {
        static let card: CGFloat = 18
        static let group: CGFloat = 16
        static let field: CGFloat = 14
        static let small: CGFloat = 11
        static let avatar: CGFloat = 9
        static let chip: CGFloat = 6
        static let sheet: CGFloat = 26
    }

    /// Steps of the spacing rhythm.
    enum Space {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
    }

    /// The gap between a card and the screen's edge.
    static let gutter: CGFloat = 16
    /// The gap between loose text and the screen's edge, so text lines up with the inside of cards.
    static let textGutter: CGFloat = 24
    /// The smallest side of anything that can be tapped.
    static let minTap: CGFloat = 44
    /// The flat part of the bottom bar, without the home indicator's room.
    static let barHeight: CGFloat = 52
    /// How far the Add key stands above the bottom bar.
    static let addKeyRise: CGFloat = 30
    /// The sidebar on wide windows.
    static let sidebarWidth: CGFloat = 288
}
