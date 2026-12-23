//
// Router.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Observation
import SwiftUI

/// A screen pushed on top of the intro or Home.
enum Route: Hashable, Sendable {
    case login
    case register
    case ledgerDetail(id: Int)
    case ledgerEditor(EntryKind)
    case labels(EntryKind)
    case uploadReceipt
    case paywall
}

/// Which flow the app is in. Changing it replaces everything on screen.
enum RootScreen: Hashable, Sendable {
    case signedOut
    case home
    /// The paywall that cannot be left, shown when the server says payment is due.
    case paywall
}

/// Decides what is on screen.
@MainActor
@Observable
final class Router {
    private(set) var root: RootScreen
    /// Each root keeps its own stack, so the outgoing one does not visibly pop while it animates away.
    private var paths: [RootScreen: [Route]] = [:]

    /// Starts in a flow with nothing pushed.
    init(root: RootScreen) { self.root = root }

    /// The screens pushed in the current flow, last one on top.
    var path: [Route] { paths[root] ?? [] }

    /// Shows a screen on top of the current one.
    func push(_ route: Route) { paths[root, default: []].append(route) }

    /// Goes back one screen. Does nothing at the root.
    func back() { _ = paths[root]?.popLast() }

    /// Goes back to the first screen of the flow.
    func popToRoot() { paths[root] = [] }

    /// Switches flow, optionally with screens already pushed. The same flow just changes its stack.
    func show(_ newRoot: RootScreen, path: [Route] = []) {
        paths[newRoot] = path
        guard newRoot != root else { return }
        withAnimation(IonicMotion.page) { root = newRoot }
    }

    /// The stack binding for one flow's NavigationStack.
    func binding(for root: RootScreen) -> Binding<[Route]> {
        Binding { self.paths[root] ?? [] } set: { self.paths[root] = $0 }
    }
}
