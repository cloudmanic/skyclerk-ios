//
// Backgrounds.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The backgrounds pages use. Each reaches under the status bar.
enum PageBackground {
    case page
    case popup
    case dark
    case settings
    /// The dark noise behind the home header.
    case headerPattern
    /// Upload Receipt. The hybrid's stylesheet names a gray pattern, but the rule is invalid and browsers show white.
    case white
}

/// Paints one of the page backgrounds edge to edge.
struct PageBackgroundView: View {
    var kind: PageBackground

    var body: some View {
        Group {
            switch kind {
            case .page: Palette.page
            case .popup: Palette.popupPage
            case .dark: Palette.darkPage
            case .settings: Palette.settingsPage
            case .headerPattern: Image(.headerPattern).resizable(resizingMode: .tile)
            case .white: Color.white
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

extension View {
    /// Puts a page background behind the view, and keeps the clock readable on it.
    func pageBackground(_ kind: PageBackground) -> some View {
        background { PageBackgroundView(kind: kind) }
            .modifier(StatusBarText(isDark: kind == .white))
    }
}

/// Turns the status bar's text dark while a white page is open. All other pages are dark at the top.
private struct StatusBarText: ViewModifier {
    var isDark: Bool

    /// Follows the page as it comes and goes.
    func body(content: Content) -> some View {
        content
            .onAppear { if isDark { set(.darkContent) } }
            .onDisappear { if isDark { set(.lightContent) } }
    }

    /// Set by key, because SwiftUI only offers this through a dark color scheme, which would also darken the keyboard.
    private func set(_ style: UIStatusBarStyle) {
        UIApplication.shared.setValue(style.rawValue, forKey: "statusBarStyle")
    }
}
