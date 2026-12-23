//
// FooterBar.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The dark bar at the bottom of nearly every screen, with the logo on the right.
struct FooterBar<Leading: View>: View {
    /// What tapping the logo does. Only Home gives it an action.
    var logoAction: (() -> Void)?
    @ViewBuilder var leading: Leading

    var body: some View {
        HStack(spacing: 4) {
            leading
            Spacer(minLength: 0)
            logo
        }
        .padding(.leading, 6)
        .padding(.trailing, 4)
        .frame(height: Metrics.footerHeight)
        .background { Palette.bar.ignoresSafeArea(edges: .bottom) }
    }

    @ViewBuilder private var logo: some View {
        if let logoAction {
            Button(action: logoAction) { Image(.logoSmall) }
                .buttonStyle(TextButtonStyle())
                .accessibilityLabel("Switch account")
                .accessibilityIdentifier("footer-logo")
        } else {
            Image(.logoSmall).accessibilityHidden(true)
        }
    }
}

/// The footer of pushed screens, whose text button is the only way back.
struct BackFooter: View {
    /// Shown in capitals after the arrows, e.g. "Cancel and go Back".
    var title = "Cancel and go Back"
    var action: () -> Void

    var body: some View {
        FooterBar {
            Button(action: action) {
                Text("« \(title)".uppercased())
                    // Browsers set this line slightly wider than -0.03em does here.
                    .tracking(-0.455)
                    .ionicFont(17)
                    .offset(y: -0.34)
                    .foregroundStyle(Palette.footerText)
                    .lineLimit(1)
                    .padding(.horizontal, 5)
                    .frame(height: 32)
            }
            .buttonStyle(TextButtonStyle())
            .accessibilityLabel(title)
            .accessibilityIdentifier("back")
        }
    }
}
