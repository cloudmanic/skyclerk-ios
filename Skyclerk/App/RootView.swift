//
// RootView.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// Shows the current flow with alerts, toasts and spinners above it, and passes app-wide events on.
struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            flow
            OverlayHost(center: app.overlays)
        }
        .environment(\.openURL, OpenURLAction(handler: open))
        .tint(Palette.primary)
        .onChange(of: scenePhase, initial: true) { _, phase in
            switch phase {
            case .active: app.becameActive()
            case .background: app.enteredBackground()
            default: break
            }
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

    /// One navigation stack per flow; the id makes SwiftUI replace it instead of reusing its state.
    @ViewBuilder private var flow: some View {
        #if DEBUG
        if LaunchOptions.showsGallery { GalleryView() } else { stack }
        #else
        stack
        #endif
    }

    private var stack: some View {
        NavigationStack(path: app.router.binding(for: app.router.root)) {
            rootScreen
                .screenChrome()
                .navigationDestination(for: Route.self) { $0.screen.screenChrome() }
        }
        .id(app.router.root)
        .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .opacity))
    }

    @ViewBuilder private var rootScreen: some View {
        switch app.router.root {
        case .signedOut: IntroView()
        case .home: HomeView()
        case .paywall: PaywallView()
        }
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

    /// Opens the screen named in the launch options, so UI tests need not find their way through Home.
    private func openLaunchScreen() {
        guard let screen = LaunchOptions.screen, app.session.isSignedIn else { return }
        if case let .ledgerEditor(kind) = screen { app.addEntry(kind) } else { app.router.push(screen) }
    }
}

private extension Route {
    /// The screen for a route.
    @MainActor @ViewBuilder var screen: some View {
        switch self {
        case .login: LoginView()
        case .register: RegisterView()
        case let .ledgerDetail(id): LedgerDetailView(entryID: id)
        case let .ledgerEditor(kind): LedgerEditorView(kind: kind)
        case let .labels(kind): LabelsView(kind: kind)
        case .uploadReceipt: UploadReceiptView()
        case .paywall: PaywallView()
        }
    }
}
