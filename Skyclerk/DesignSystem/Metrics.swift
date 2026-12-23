//
// Metrics.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Measurements that repeat, taken from the running hybrid at 402 x 874 points.
enum Metrics {
    static let pagePadding: CGFloat = 16
    static let cardPadding: CGFloat = 16
    static let cardRadius: CGFloat = 10
    static let fieldRadius: CGFloat = 5
    static let fieldHeight: CGFloat = 36
    static let dateFieldHeight: CGFloat = 42
    static let footerHeight: CGFloat = 56
    static let hairline: CGFloat = 1
}

/// The hybrid's animation curves.
enum IonicMotion {
    static let page = Animation.timingCurve(0.36, 0.66, 0.04, 1, duration: 0.5)
    static let dialog = Animation.easeInOut(duration: 0.2)
    static let picker = Animation.timingCurve(0.36, 0.66, 0.04, 1, duration: 0.4)
    static let toastIn = Animation.timingCurve(0.155, 1.105, 0.295, 1.12, duration: 0.4)
    static let toastOut = Animation.timingCurve(0.36, 0.66, 0.04, 1, duration: 0.3)
}

extension View {
    /// The dark line under light text on dark bars.
    func darkTextShadow() -> some View { shadow(color: .black.opacity(0.45), radius: 0, y: 1) }

    /// The light line under dark text on light rows.
    func lightTextShadow() -> some View { shadow(color: .white.opacity(0.4), radius: 0, y: 1) }

    /// The hybrid's font sizes do not follow the system text size, and neither do its layouts.
    func ionicFont(_ size: CGFloat, _ weight: Font.Weight = .regular, tight: Bool = false) -> some View {
        font(.system(size: size, weight: weight)).tracking(tight ? -0.03 * size : 0)
    }
}
