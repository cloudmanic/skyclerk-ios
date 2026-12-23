//
// Secrets.example.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

/// Values that must stay out of version control.
/// Copy Secrets.example.swift to Skyclerk/App/Secrets.swift and fill in real values; that copy is gitignored.
enum AppSecrets {
    /// OAuth client ID that identifies this app to the Skyclerk API.
    static let clientID = "YOUR_CLIENT_ID"

    /// Mixpanel project token. Only Release builds send events.
    static let mixpanelToken = "YOUR_MIXPANEL_TOKEN"
}
