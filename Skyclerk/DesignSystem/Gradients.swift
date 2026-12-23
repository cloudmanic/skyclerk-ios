//
// Gradients.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// A two-color gradient and the version shown while pressed. Colors run bottom to top, as the hybrid's CSS lists them.
struct ButtonGradient: Sendable {
    var normal: (bottom: UInt32, top: UInt32)
    var pressed: (bottom: UInt32, top: UInt32)

    /// The gradient for a button's current state. Blended in plain RGB like CSS; the default blend tints the middle.
    func fill(isPressed: Bool) -> some ShapeStyle {
        let pair = isPressed ? pressed : normal
        return .linearGradient(Gradient(colors: [Color(hex: pair.bottom), Color(hex: pair.top)]).colorSpace(.device), startPoint: .bottom, endPoint: .top)
    }

    // Large bordered buttons
    static let light = ButtonGradient(normal: (0x939393, 0xC3C3C3), pressed: (0x7C7C7C, 0xA7A7A7))
    static let success = ButtonGradient(normal: (0x5C882C, 0x75A04A), pressed: (0x486B23, 0x60853B))
    static let danger = ButtonGradient(normal: (0x7B2624, 0x96312D), pressed: (0x5A1817, 0x79211E))
    static let lightGray = ButtonGradient(normal: (0x969A9D, 0xE2E4E6), pressed: (0x75797C, 0xC1C3C5))
    /// The hybrid defines no pressed look here and falls back to Ionic's flat blue.
    static let dark = ButtonGradient(normal: (0x393939, 0x545454), pressed: (0x3171E0, 0x3171E0))
    static let yellow = ButtonGradient(normal: (0xFFD92A, 0xFDF9BE), pressed: (0xFFBD06, 0xFFF45E))
    static let gray = ButtonGradient(normal: (0x5B5B5B, 0x8F8F8F), pressed: (0x353535, 0x575757))

    // Small footer buttons
    static let footerGray = ButtonGradient(normal: (0x4B4B4B, 0x606468), pressed: (0x353535, 0x717477))
    static let footerSuccess = ButtonGradient(normal: (0x678250, 0x77965C), pressed: (0x4D6439, 0x597541))
    static let footerDanger = ButtonGradient(normal: (0xA73632, 0xBD4743), pressed: (0x80211E, 0xA0322F))

    /// The bar behind the profit and loss total. Blended in plain RGB like CSS; the default blend darkens too soon.
    static var profitBar: some ShapeStyle {
        .linearGradient(Gradient(colors: [.black, Color(hex: 0x262626)]).colorSpace(.device), startPoint: .bottom, endPoint: .top)
    }
}
