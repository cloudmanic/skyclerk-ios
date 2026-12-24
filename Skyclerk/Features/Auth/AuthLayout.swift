//
// AuthLayout.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The frame of the signed-out screens. On a narrow window it is a plain `Screen` with its keys at the bottom.
/// With more room the shop front stands on the left, lights down and the sign lit, and the form with its keys
/// sits in the middle of the space beside it.
struct AuthLayout<Content: View, Bottom: View>: View {
    var title: String
    @ViewBuilder var content: Content
    @ViewBuilder var bottom: Bottom

    @Environment(\.layoutClass) private var layout
    @Environment(\.screenContext) private var context
    @Environment(\.leaveScreen) private var leave

    /// Creates a signed-out screen with its keys.
    init(_ title: String, @ViewBuilder content: () -> Content, @ViewBuilder bottom: () -> Bottom) {
        self.title = title
        self.content = content()
        self.bottom = bottom()
    }

    var body: some View {
        if layout == .compact {
            Screen(title, width: .form) { content } bottom: { bottom }
        } else {
            HStack(spacing: 0) {
                ShopFront().frame(maxWidth: layout == .wide ? 500 : 330)
                GeometryReader { space in
                    ScrollView {
                        form.frame(minHeight: space.size.height)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .scrollDismissesKeyboard(.interactively)
                }
            }
            .background(Theme.paper.ignoresSafeArea())
            .accessibilityAction(.escape) { if context == .pushed { leave() } }
        }
    }

    /// The title, the fields and the keys as one block. With this much room the keys belong to the form,
    /// not to the far bottom edge.
    private var form: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .type(Typography.title)
                .foregroundStyle(Theme.ink)
                .textInset()
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("screen-title")
            content
            HStack(spacing: 10) {
                if context == .pushed { LeaveKey(isAlone: false) }
                bottom
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, Metrics.textGutter)
        .padding(.vertical, 24)
        .frame(maxWidth: 516)
        .frame(maxWidth: .infinity)
    }
}

/// The dark panel beside a signed-out form: the sign, and what the app is in one line.
struct ShopFront: View {
    @Environment(\.layoutClass) private var layout

    var body: some View {
        VStack(spacing: 30) {
            WelcomeSign(width: layout == .wide ? 340 : 250)
            VStack(spacing: 8) {
                Text("Know where your money goes.")
                    .type(Typography.headline)
                    .foregroundStyle(.white)
                Text("Simple bookkeeping for small businesses.")
                    .type(Typography.body)
                    .foregroundStyle(Theme.sky)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 22)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.colorScheme, .dark)
        .environment(\.surface, .till)
        .inkBox(Theme.well, radius: Metrics.Radius.sheet, line: Theme.tillEdge)
        .padding([.leading, .vertical], Metrics.gutter)
    }
}

/// The sign with the app's name on it.
struct WelcomeSign: View {
    var width: CGFloat = 304

    var body: some View {
        HangingSign(top: "Welcome to", big: "Skyclerk", bottom: "Simple bookkeeping", width: width)
    }
}
