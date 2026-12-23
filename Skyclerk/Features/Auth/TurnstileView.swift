//
// TurnstileView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The security check as a form row. Embed it above the submit button and read `challenge.token` when submitting.
struct TurnstileView: View {
    var challenge: TurnstileChallenge
    @Environment(AppModel.self) private var app

    /// The height of Cloudflare's widget.
    private static let height: CGFloat = 65

    var body: some View {
        Group {
            if case let .failed(message) = challenge.phase {
                Button { Task { await challenge.load(using: app.api) } } label: {
                    Text("\(message)\nTap to try again.")
                        .ionicFont(14)
                        .foregroundStyle(Palette.formLabel)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: Self.height)
                }
                .buttonStyle(TextButtonStyle())
            } else if let siteKey = challenge.siteKey {
                TurnstileWebView(siteKey: siteKey, baseURL: AppConfig.serverURL) { challenge.receive($0) }
                    .id(challenge.attempt)
                    .frame(height: Self.height)
            } else if challenge.phase == .loading {
                BubbleSpinner().frame(maxWidth: .infinity).frame(height: Self.height)
            }
        }
        // Only while there is something to show: with a fixed token the row must take no space at all.
        .padding(.top, 16)
        .accessibilityIdentifier("security-check")
        .task { await challenge.load(using: app.api) }
    }
}
