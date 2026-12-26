//
// AuthLayout.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The frame of the signed-out screens: the screen's name as the headline, the form on paper and its buttons at the
/// bottom. With more room the headline stands in a column on the left.
struct AuthLayout<Content: View, Bottom: View>: View {
    var title: String
    /// The sentence the hero shows in place of the title.
    var headline: String?
    @ViewBuilder var content: Content
    @ViewBuilder var bottom: Bottom

    /// Creates a signed-out screen with its buttons.
    init(_ title: String, headline: String? = nil, @ViewBuilder content: () -> Content, @ViewBuilder bottom: () -> Bottom) {
        self.title = title
        self.headline = headline
        self.content = content()
        self.bottom = bottom()
    }

    var body: some View {
        Screen(title, headline: headline, width: .form, placement: .side) {
            HandNote("simple bookkeeping for small businesses", turn: -1.5).padding(.top, 12)
        } content: {
            content
        } bottom: {
            bottom
        }
    }
}
