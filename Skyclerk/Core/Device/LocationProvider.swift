//
// LocationProvider.swift
//
// Created on 2026-12-22.
// Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
//

import CoreLocation
import Foundation

/// Finds the phone's position once, for tagging entries and receipts.
@MainActor
final class LocationProvider {
    private let isEnabled: Bool

    /// Disabled under tests and sample data, where a permission prompt would get in the way.
    init(isEnabled: Bool = true) { self.isEnabled = isEnabled }

    /// Asks for permission if needed and returns the position, or nil when refused or too slow.
    /// Nothing waits for it: the hybrid saves without a position when the fix is late.
    func current() async -> Coordinate? {
        guard isEnabled else { return nil }
        // Holding the session is what makes iOS ask for permission.
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }
        do {
            for try await update in CLLocationUpdate.liveUpdates() {
                if let place = update.location?.coordinate {
                    return Coordinate(latitude: place.latitude, longitude: place.longitude)
                }
                if update.authorizationDenied || update.authorizationDeniedGlobally { return nil }
            }
        } catch {}
        return nil
    }
}
