//
// Metrics.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import CoreGraphics

/// The sizes the look is built from. Use these instead of loose numbers so every screen is drawn alike.
enum Metrics {
    /// Line weights.
    enum Border {
        /// The thin rule between rows.
        static let rule: CGFloat = 1
        /// The firm rule that opens a list.
        static let rule2: CGFloat = 1.5
        /// The outline of a plain button and of a dashed chip.
        static let button: CGFloat = 1.5
    }

    /// Corner radii. The look is square: only avatars and the paper of sheets are rounded.
    enum Radius {
        static let avatar: CGFloat = 9
        static let sheet: CGFloat = 22
    }

    /// Steps of the spacing rhythm.
    enum Space {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
    }

    /// The gap between content and the screen's edge.
    static let gutter: CGFloat = 24
    /// The gap between two sections of a page.
    static let sectionGap: CGFloat = 26
    /// The smallest side of anything that can be tapped.
    static let minTap: CGFloat = 44
    /// The flat part of the bottom bar, without the home indicator's room.
    static let barHeight: CGFloat = 56
    /// How far the Add dot stands above the bottom bar.
    static let addKeyRise: CGFloat = 18
    /// The sidebar on wide windows.
    static let sidebarWidth: CGFloat = 232
    /// The width of the italic label in front of a value.
    static let labelWidth: CGFloat = 96
}
