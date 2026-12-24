//
// LaunchOptions.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Settings read from the launch environment. Release builds ignore the environment completely,
/// so a shipped app always talks to production.
enum LaunchOptions {
    /// Another server, e.g. http://127.0.0.1:9090.
    static var serverURL: URL? { value("SKYCLERK_SERVER_URL").flatMap(URL.init(string:)) }
    /// The OAuth client id that server knows.
    static var clientID: String? { value("SKYCLERK_CLIENT_ID") }
    /// A fixed security-check token that skips the web widget on the register screen.
    static var turnstileToken: String? { value("SKYCLERK_TURNSTILE_TOKEN") }
    /// Runs on built-in sample data without any network.
    static var usesDemoData: Bool { value("SKYCLERK_DEMO") == "1" }
    /// With sample data: starts on the intro instead of Home.
    static var startsSignedOut: Bool { value("SKYCLERK_SIGNED_OUT") == "1" }
    /// With sample data: the subscription's status and processor, e.g. "Expired/None".
    static var demoBilling: String? { value("SKYCLERK_DEMO_BILLING") }
    /// With sample data: how many of the two accounts the user has, e.g. 1 to see the app without an account switcher.
    static var demoAccounts: Int? { value("SKYCLERK_DEMO_ACCOUNTS").flatMap(Int.init) }
    /// With sample data: a request that is answered only after ten seconds, e.g. "GET /oauth/me", to see what shows meanwhile.
    static var demoHold: String? { value("SKYCLERK_DEMO_HOLD") }
    /// Shows the component gallery instead of the app.
    static var showsGallery: Bool { value("SKYCLERK_GALLERY") == "1" }
    /// Forgets the saved session before starting.
    static var resetsSession: Bool { value("SKYCLERK_RESET") == "1" }
    /// Makes Home act as if another screen had just finished, for its UI tests. See HomeTestEvent.
    static var homeEvent: String? { value("SKYCLERK_HOME_EVENT") }
    /// Shows the address of an outside page in an alert instead of opening it, so UI tests can check it without visiting it.
    static var showsLinks: Bool { value("SKYCLERK_SHOW_LINKS") == "1" }
    /// Signs in with these right after launch, so UI tests can skip the login screen.
    static var credentials: (email: String, password: String)? {
        guard let email = value("SKYCLERK_EMAIL"), let password = value("SKYCLERK_PASSWORD") else { return nil }
        return (email, password)
    }

    /// Opens a screen right after launch: "add-income", "add-expense", "labels", "upload-receipt" or "ledger/<id>".
    static var screen: Route? {
        guard let name = value("SKYCLERK_SCREEN") else { return nil }
        switch name {
        case "add-income": return .ledgerEditor(.income)
        case "add-expense": return .ledgerEditor(.expense)
        case "labels": return .labels(.income)
        case "upload-receipt": return .uploadReceipt
        default: return Int(name.dropFirst("ledger/".count)).map { .ledgerDetail(id: $0) }
        }
    }

    /// True while the unit tests are using the app as their host, when it must stay idle.
    static var isHostingUnitTests: Bool { value("XCTestConfigurationFilePath") != nil }

    /// Reads one variable, treating an empty one as absent.
    private static func value(_ name: String) -> String? {
        #if DEBUG
        let text = ProcessInfo.processInfo.environment[name]
        return text?.isEmpty == false ? text : nil
        #else
        return nil
        #endif
    }
}
