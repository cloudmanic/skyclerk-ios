//
// SnapClerkOnboarding.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Explains Snap!Clerk while there are no receipts. Its parts are sized by the height of the screen, as in the hybrid.
struct SnapClerkOnboarding: View {
    var isVisible: Bool
    var action: () -> Void

    var body: some View {
        let screen = Self.screenHeight
        VStack(spacing: 0) {
            Image(.onboarding)
                .resizable()
                .scaledToFit()
                .padding(.horizontal, 20)
                .fixedSize(horizontal: false, vertical: true)
                .frame(height: max(0, screen * 0.8 - 300))
                .accessibilityLabel("You upload your receipts. We analyze and organize them for you. You live your life.")
            Button(action: action) {
                Text("GET STARTED NOW!").tracking(1.13).padding(.horizontal, 25.75)
            }
            .buttonStyle(GradientButtonStyle(gradient: .yellow, height: 45, weight: .semibold, ink: Palette.yellowInk,
                                             border: Palette.yellowInk, glows: false, fillsWidth: false))
            .offset(x: -1 / 3, y: -1 / 3)
            .frame(height: screen * 0.2)
            .accessibilityIdentifier("get-started")
        }
        .padding(12)
        .opacity(isVisible ? 1 : 0)
        .listRow(isAlternate: false)
    }

    /// The full height of the screen, which is what the hybrid's viewport units mean.
    private static var screenHeight: CGFloat {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return scene?.screen.bounds.height ?? 874
    }
}
