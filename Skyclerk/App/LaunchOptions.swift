//
// LaunchOptions.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import SwiftUI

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
    /// With sample data: the ids of the accounts that start with a star, e.g. "2" or "1,2".
    static var demoStars: [Int] { (value("SKYCLERK_DEMO_STARS") ?? "").split(separator: ",").compactMap { Int($0) } }
    /// With sample data: other books than the usual year. "empty" is an account without entries, to see a first run;
    /// "hard" is a year with a loss, a huge amount, very long names and euros, to see what a layout does under strain.
    static var demoBooks: String? { value("SKYCLERK_DEMO_BOOKS") }
    /// With sample data: a request that is answered only after ten seconds, e.g. "GET /oauth/me", to see what shows meanwhile.
    static var demoHold: String? { value("SKYCLERK_DEMO_HOLD") }
    /// Shows the component gallery instead of the app. "1" opens its first page, a page's name opens that page.
    static var gallery: String? { value("SKYCLERK_GALLERY") }
    /// Whether the gallery stands in for the app.
    static var showsGallery: Bool { gallery != nil }
    /// "light" or "dark" shows the app that way whatever the device is set to, for pictures taken by a test.
    static var look: ColorScheme? {
        switch value("SKYCLERK_LOOK") {
        case "light": .light
        case "dark": .dark
        default: nil
        }
    }
    /// Forgets the saved session before starting.
    static var resetsSession: Bool { value("SKYCLERK_RESET") == "1" }
    /// Shows the address of an outside page in an alert instead of opening it, so UI tests can check it without visiting it.
    static var showsLinks: Bool { value("SKYCLERK_SHOW_LINKS") == "1" }
    /// Signs in with these right after launch, so UI tests can skip the login screen.
    static var credentials: (email: String, password: String)? {
        guard let email = value("SKYCLERK_EMAIL"), let password = value("SKYCLERK_PASSWORD") else { return nil }
        return (email, password)
    }

    /// Opens a place, a pushed screen or a sheet right after launch, e.g. "ledger", "entry/12" or "add-income".
    /// `LaunchTarget` lists every name.
    static var screen: LaunchTarget? { value("SKYCLERK_SCREEN").flatMap(LaunchTarget.init(name:)) }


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
