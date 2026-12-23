//
// InsetEffects.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The strip along one edge of a rounded box that CSS draws for `inset 0 2px 0 0`.
struct InsetEdge: Shape {
    var radius: CGFloat
    /// Positive for a strip at the top, negative for one at the bottom.
    var offset: CGFloat

    /// Subtracts the shifted box from the box itself, which keeps the strip's ends following the corners.
    func path(in rect: CGRect) -> Path {
        let box = Path(roundedRect: rect, cornerRadius: radius, style: .circular)
        return box.subtracting(box.offsetBy(dx: 0, dy: offset))
    }
}

extension View {
    /// A soft shadow falling inwards from the top edge, for pressed-in fields.
    func insetShadow(radius: CGFloat, opacity: Double = 0.33, blur: CGFloat, y: CGFloat) -> some View {
        overlay {
            let box = RoundedRectangle(cornerRadius: radius, style: .circular)
            box.stroke(.black.opacity(opacity), lineWidth: blur)
                .blur(radius: blur / 2)
                .offset(y: y)
                .padding(-blur / 2)
                .clipShape(box)
                .allowsHitTesting(false)
        }
    }
}
