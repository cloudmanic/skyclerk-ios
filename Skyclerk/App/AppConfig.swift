//
// AppConfig.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import Foundation

/// Fixed values that describe this build and the outside pages it links to.
enum AppConfig {
    static let productionURL = URL(string: "https://app.skyclerk.com")!
    /// Production, unless a Debug build was launched with SKYCLERK_SERVER_URL.
    static let serverURL = LaunchOptions.serverURL ?? productionURL
    /// The production client, unless a Debug build was launched with SKYCLERK_CLIENT_ID.
    static let clientID = LaunchOptions.clientID ?? AppSecrets.clientID
    static let logSubsystem = "com.cloudmanic.skyclerk"

    /// The version shown in Settings and sent with analytics.
    static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

    /// Pages the app opens in the browser.
    enum Links {
        static let helpCenter = URL(string: "https://skyclerk.com/support")!
        static let contactSupport = URL(string: "https://skyclerk.com/contact-us")!
        static let privacyPolicy = URL(string: "https://skyclerk.com/privacy-policy")!
        static let termsOfService = URL(string: "https://skyclerk.com/terms-of-service")!
        static let webBilling = URL(string: "https://app.skyclerk.com/settings/billing")!
        static let appleSubscriptions = URL(string: "itms-apps://apps.apple.com/account/subscriptions")!
    }
}
