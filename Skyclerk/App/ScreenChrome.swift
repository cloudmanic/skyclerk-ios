//
// ScreenChrome.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI
import UIKit

extension View {
    /// Hides the system bar and turns off swiping back; every screen draws its own bars and has a footer button instead.
    func screenChrome() -> some View {
        toolbar(.hidden, for: .navigationBar)
            .navigationBarBackButtonHidden()
            .background { SwipeBackDisabler().allowsHitTesting(false) }
    }
}

/// Reaches the navigation controller behind a NavigationStack, because SwiftUI has no switch for its swipe gestures.
private struct SwipeBackDisabler: UIViewControllerRepresentable {
    /// Creates the invisible probe.
    func makeUIViewController(context: Context) -> Probe { Probe() }

    /// Nothing to update.
    func updateUIViewController(_ controller: Probe, context: Context) {}

    /// Turns the gestures off each time its screen appears, since UIKit may have turned them on again.
    final class Probe: UIViewController {
        /// Runs once the screen is in its navigation controller.
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            navigationController?.interactivePopGestureRecognizer?.isEnabled = false
            if #available(iOS 26.0, *) {
                navigationController?.interactiveContentPopGestureRecognizer?.isEnabled = false
            }
        }
    }
}
