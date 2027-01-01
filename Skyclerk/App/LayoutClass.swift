//
// LayoutClass.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// How much room the window gives. Screens adapt to this and never ask which device they run on,
/// so a folded phone, an iPad in Slide Over and a split window all get a fitting layout.
enum LayoutClass: Sendable, Equatable, CaseIterable {
    /// Under 600 points: one column and the bottom bar.
    case compact
    /// 600 to 899 points: the bottom bar, with two columns or wider cards.
    case medium
    /// 900 points and up: the sidebar, and no bottom bar.
    case wide

    /// The class for a window of this width.
    init(width: CGFloat) {
        self = width < 600 ? .compact : width < 900 ? .medium : .wide
    }

    /// Whether the places sit in a sidebar instead of the bottom bar.
    var usesSidebar: Bool { self == .wide }

    /// How many columns of cards fit side by side.
    var columns: Int { self == .compact ? 1 : 2 }
}

/// Where a screen is shown, which decides the link at the top of its hero.
enum ScreenContext: Sendable, Equatable {
    /// The first screen of a place or flow. Nothing to go back to.
    case root
    /// Pushed on a stack: a Back link.
    case pushed
    /// In a sheet: a Close link.
    case sheet
    /// Beside a list on a wide window: a Close link, which gives the list the room back.
    case pane
    /// Shown inside another screen, with nothing to leave. No link.
    case embedded
}

/// What the Back or Close link of a screen does. The shell provides it.
struct LeaveAction: Sendable {
    var run: @MainActor @Sendable () -> Void

    /// Leaves the screen.
    @MainActor func callAsFunction() { run() }
}

/// What a tap on the business name of a first screen does. The shell provides it.
struct SwitchAccountAction: Sendable {
    var run: @MainActor @Sendable () -> Void

    /// Offers the user's accounts.
    @MainActor func callAsFunction() { run() }
}

/// How much room a pane beside a list takes, and the way to change that. The screen that hosts the pane provides it.
struct PaneSize: Sendable {
    /// Whether the pane covers the list.
    var isExpanded: Bool
    var toggle: @MainActor @Sendable () -> Void
}

extension EnvironmentValues {
    /// The window's layout class, set by the root view.
    @Entry var layoutClass = LayoutClass.compact
    /// Where the screen below is shown.
    @Entry var screenContext = ScreenContext.root
    /// Leaves the screen below.
    @Entry var leaveScreen = LeaveAction {}
    /// Offers the user's accounts. Nil when there is no other account to switch to.
    @Entry var switchAccount: SwitchAccountAction?
    /// The size of the pane below, when it can grow over its list.
    @Entry var paneSize: PaneSize?
    /// The account whose currency and number format amounts are written in.
    @Entry var moneyAccount: Account?
    /// Whether the bottom bar is on screen, so a root screen can keep clear of the raised Add dot.
    @Entry var showsBottomBar = false
}
