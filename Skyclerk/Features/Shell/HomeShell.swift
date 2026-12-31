//
// HomeShell.swift
//
// Created on 2026-12-23.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The signed-in app: the four places, each with its own stack, under the bottom bar or beside the sidebar.
struct HomeShell: View {
    @Environment(AppModel.self) private var app
    @Environment(\.layoutClass) private var layout
    /// Places are built when first opened, so their loading starts then and not at launch.
    @State private var visited: Set<Place> = []

    /// The bar belongs to the first screen of a place. Pushed screens have their own buttons there.
    private var showsBar: Bool { !layout.usesSidebar && app.router.path(for: app.router.place).isEmpty }

    var body: some View {
        HStack(spacing: 0) {
            if layout.usesSidebar { Sidebar() }
            places
                .environment(\.showsBottomBar, showsBar)
        }
        .overlay(alignment: .bottom) {
            if showsBar {
                BottomBar().transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        // The bar stays put when the keyboard comes up, and so ends up behind it.
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .motion(Motion.quick, value: showsBar)
        .background(Theme.paper.ignoresSafeArea())
        .onChange(of: app.router.place, initial: true) { _, place in visited.insert(place) }
    }

    /// Every visited place stays alive, so coming back finds its scroll position and state.
    private var places: some View {
        ZStack {
            ForEach(Place.allCases) { place in
                if visited.contains(place) || place == app.router.place {
                    let isCurrent = place == app.router.place
                    PlaceStack(place: place)
                        .opacity(isCurrent ? 1 : 0)
                        .allowsHitTesting(isCurrent)
                        .accessibilityHidden(!isCurrent)
                }
            }
        }
        // The keyboard is ignored above for the bar's sake; the screens themselves must still make room for it.
        .ignoresSafeArea(.keyboard, edges: [])
    }
}

/// One place: its first screen and whatever is pushed on it.
struct PlaceStack: View {
    var place: Place
    @Environment(AppModel.self) private var app
    @Environment(\.showsBottomBar) private var showsBottomBar

    var body: some View {
        NavigationStack(path: app.router.binding(for: place)) {
            place.screen
                // Room for the bar has to be made in here, because a NavigationStack does not pass outer padding on.
                .safeAreaPadding(.bottom, showsBottomBar ? Metrics.barHeight : 0)
                .environment(\.screenContext, .root)
                .environment(\.switchAccount, switchAccount)
                .shellChrome()
                .navigationDestination(for: Route.self) { route in
                    route.screen.pushed(back: app.router.back)
                }
        }
    }

    /// What a tap on the business name does. Nothing with a single account.
    private var switchAccount: SwitchAccountAction? {
        guard app.hasSeveralAccounts else { return nil }
        return SwitchAccountAction { [app] in Task { await app.pickAccount() } }
    }
}

/// The intro with the login, register and password screens pushed on it.
struct SignedOutFlow: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        NavigationStack(path: app.router.signedOutBinding) {
            IntroScreen()
                .environment(\.screenContext, .root)
                .shellChrome()
                .navigationDestination(for: Route.self) { route in
                    route.screen.pushed(back: app.router.back)
                }
        }
    }
}

/// Shows the router's sheet over the app, on the look's own paper instead of a system sheet,
/// so dialogs and toasts can still appear above it.
struct SheetHost: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        ZStack {
            if let sheet = app.router.sheet {
                // Only the chooser closes on a tap outside; a form would lose what was typed.
                Scrim { if sheet == .addChooser { app.router.dismissSheet() } }
                FloatingCard(height: sheet == .addChooser ? .fitted : .tall) {
                    sheet.screen
                }
                .environment(\.screenContext, .sheet)
                .environment(\.leaveScreen, LeaveAction { [router = app.router] in router.dismissSheet() })
                .id(sheet)
                .accessibilityAddTraits(.isModal)
            }
        }
    }
}

extension View {
    /// Hides the system navigation bar, since every screen draws its own headline and buttons.
    func shellChrome() -> some View {
        toolbar(.hidden, for: .navigationBar).background { SwipeBackEnabler().allowsHitTesting(false) }
    }

    /// Shows a screen as a step inside a sheet or another screen: it gets a Back link that runs `back`.
    /// The entry editor opens the contact editor this way, because only one sheet is open at a time.
    @MainActor func step(back: @escaping @MainActor @Sendable () -> Void) -> some View {
        environment(\.screenContext, .pushed).environment(\.leaveScreen, LeaveAction(run: back))
    }

    /// Marks a screen as pushed and tells its Back link what to do.
    @MainActor func pushed(back: @escaping @MainActor @Sendable () -> Void) -> some View {
        environment(\.screenContext, .pushed)
            .environment(\.leaveScreen, LeaveAction(run: back))
            .shellChrome()
    }
}

/// Keeps the system's swipe back working. UIKit turns it off once the navigation bar is hidden.
private struct SwipeBackEnabler: UIViewControllerRepresentable {
    /// Creates the invisible probe.
    func makeUIViewController(context: Context) -> Probe { Probe() }

    /// Nothing to update.
    func updateUIViewController(_ controller: Probe, context: Context) {}

    /// Reaches the navigation controller behind a NavigationStack, because SwiftUI has no switch for its gestures.
    final class Probe: UIViewController {
        /// Runs once the screen is in its navigation controller.
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard let swipe = navigationController?.interactivePopGestureRecognizer else { return }
            swipe.delegate = SwipeBackGate.shared
            swipe.isEnabled = true
        }
    }
}

/// Lets the swipe begin only when there is a screen to go back to. Without this check a swipe on a first screen
/// would leave the stack unable to push.
private final class SwipeBackGate: NSObject, UIGestureRecognizerDelegate {
    static let shared = SwipeBackGate()

    /// Allows the swipe on pushed screens only.
    func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
        var responder = gesture.view?.next
        while let current = responder {
            if let stack = current as? UINavigationController { return stack.viewControllers.count > 1 }
            responder = current.next
        }
        return false
    }
}
