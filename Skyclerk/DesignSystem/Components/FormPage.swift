//
// FormPage.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The frame shared by the pushed screens: a scrolling page over a background, with a footer that stays put.
struct FormPage<Content: View, Footer: View>: View {
    var background: PageBackground = .page
    @ViewBuilder var content: Content
    @ViewBuilder var footer: Footer

    var body: some View {
        ScrollView {
            VStack(spacing: 0) { content }
                .padding(Metrics.pagePadding)
                .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) { footer }
        .pageBackground(background)
    }
}
