//
// SkyclerkApp.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

/// The app's entry point.
@main
struct SkyclerkApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var app = AppModel.forLaunch()

    var body: some Scene {
        WindowGroup {
            if LaunchOptions.isHostingUnitTests {
                Theme.paper.ignoresSafeArea()
            } else {
                RootView().environment(app)
            }
        }
    }
}
