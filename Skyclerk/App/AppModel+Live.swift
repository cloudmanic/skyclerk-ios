//
// AppModel+Live.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

extension AppModel {
    /// Builds the app for this launch: the real one, or one on sample data in a Debug build.
    static func forLaunch() -> AppModel {
        #if DEBUG
        if LaunchOptions.usesDemoData || LaunchOptions.isHostingUnitTests { return demo(signedIn: !LaunchOptions.startsSignedOut && LaunchOptions.screen?.isSignedOut != true) }
        #endif
        let (tokens, defaults) = sessionStorage()
        let app = AppModel(transport: URLSessionTransport(), tokens: tokens, defaults: defaults,
                           tracker: liveTracker(), location: LocationProvider())
        if LaunchOptions.resetsSession { app.logOut() }
        return app
    }

    /// Another server gets its own session storage, so its token is never sent to production or the other way round.
    private static func sessionStorage() -> (KeychainTokenStore, UserDefaults) {
        guard let server = LaunchOptions.serverURL else { return (KeychainTokenStore(), .standard) }
        let name = "server-\(server.host() ?? "")-\(server.port ?? 0)"
        return (KeychainTokenStore(service: name), UserDefaults(suiteName: name) ?? .standard)
    }

    /// Real analytics only in Release builds.
    private static func liveTracker() -> any Tracker {
        #if DEBUG
        return SilentTracker()
        #else
        return MixpanelTracker(token: AppSecrets.mixpanelToken, transport: URLSessionTransport())
        #endif
    }

    #if DEBUG
    /// An app on sample data that touches neither the network, the Keychain nor saved settings.
    static func demo(signedIn: Bool = true) -> AppModel {
        let defaults = UserDefaults(suiteName: "demo") ?? .standard
        defaults.removePersistentDomain(forName: "demo")
        let app = AppModel(transport: DemoTransport(), tokens: MemoryTokenStore(), defaults: defaults,
                           tracker: SilentTracker(), location: LocationProvider(isEnabled: false))
        if signedIn {
            app.session.start(token: "demo", userID: 1, email: "demo@example.com", accountID: 1)
            app.router.show(.home)
        }
        return app
    }
    #endif
}
