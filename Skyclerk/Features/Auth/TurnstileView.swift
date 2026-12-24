//
// TurnstileView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The security check on a sheet with a thin edge. Embed it above the submit button and read `challenge.token` when submitting.
struct TurnstileView: View {
    var challenge: TurnstileChallenge
    @Environment(AppModel.self) private var app

    /// The height of Cloudflare's widget.
    private static let height: CGFloat = 65

    var body: some View {
        Group {
            if case let .failed(message) = challenge.phase {
                ErrorState(message) { Task { await challenge.load(using: app.api) } }
            } else if let siteKey = challenge.siteKey {
                TurnstileWebView(siteKey: siteKey, baseURL: AppConfig.serverURL) { challenge.receive($0) }
                    .id(challenge.attempt)
                    .frame(height: Self.height)
                    .sheetBox()
            } else if challenge.phase == .loading {
                ButtonSpinner().frame(maxWidth: .infinity).frame(height: Self.height).sheetBox()
            }
        }
        .accessibilityIdentifier("security-check")
        .task { await challenge.load(using: app.api) }
    }
}
