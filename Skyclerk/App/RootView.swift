//
// RootView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Shows the current flow with sheets, dialogs and toasts above it, measures the window for the layout class,
/// and passes app-wide events on.
struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(SceneDelegate.self) private var scene: SceneDelegate?
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        GeometryReader { window in
            ZStack {
                flow
                SheetHost()
                OverlayHost(center: app.overlays)
            }
            .environment(\.layoutClass, LayoutClass(width: window.size.width + window.safeAreaInsets.leading + window.safeAreaInsets.trailing))
        }
        .background(Theme.paper.ignoresSafeArea())
        .environment(\.moneyAccount, app.activeAccount)
        .environment(\.openURL, OpenURLAction(handler: open))
        .tint(Theme.ink)
        // Layouts hold up to here; beyond it, rows of buttons would no longer fit a phone.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .preferredColorScheme(LaunchOptions.look)
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active: app.becameActive()
            case .background: app.enteredBackground()
            default: break
            }
        }
        .onChange(of: scene?.quickAction, initial: true) {
            if let action = scene?.takeQuickAction() { app.perform(action) }
        }
        .task {
            await signInFromLaunchOptions()
            openLaunchScreen()
        }
    }

    /// Opens outside pages in the browser, or only names them when the launch options say so.
    private func open(_ url: URL) -> OpenURLAction.Result {
        guard LaunchOptions.showsLinks else { return .systemAction }
        Task { await app.overlays.message("Link", url.absoluteString) }
        return .handled
    }

    /// The gallery when a Debug build was asked for it, otherwise the app.
    @ViewBuilder private var flow: some View {
        #if DEBUG
        if LaunchOptions.showsGallery { GalleryView() } else { currentFlow }
        #else
        currentFlow
        #endif
    }

    /// The flow on screen. The id makes SwiftUI replace it instead of reusing its state.
    private var currentFlow: some View {
        Group {
            switch app.router.flow {
            case .signedOut: SignedOutFlow()
            case .home: HomeShell()
            case .paywall: PaywallScreen().environment(\.screenContext, .root)
            }
        }
        .id(app.router.flow)
        .transition(.opacity)
    }

    /// Signs in with the credentials a UI test passed in.
    private func signInFromLaunchOptions() async {
        guard let credentials = LaunchOptions.credentials, !app.session.isSignedIn else { return }
        do {
            try await app.logIn(email: credentials.email, password: credentials.password)
        } catch {
            await app.overlays.message("Oops! Login Error", error.userMessage)
        }
    }

    /// Opens what the launch options name, so tests and pictures need not find their way there.
    private func openLaunchScreen() {
        guard let target = LaunchOptions.screen, app.session.isSignedIn != target.isSignedOut else { return }
        if case let .sheet(.entryEditor(.add(kind))) = target { app.addEntry(kind) } else { app.router.open(target) }
    }
}
